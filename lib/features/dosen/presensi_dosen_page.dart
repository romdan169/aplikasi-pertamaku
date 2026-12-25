import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/dosen_models.dart';
import '../../models/user_profile.dart';
import '../../services/dosen_service.dart';
import 'presensi_detail_page.dart';
import 'widgets/presensi_pertemuan_sheet.dart';

class PresensiDosenPage extends StatefulWidget {
  const PresensiDosenPage({
    super.key,
    required this.profile,
    this.initialKelasId,
  });

  final UserProfile profile;
  final String? initialKelasId;

  @override
  State<PresensiDosenPage> createState() => _PresensiDosenPageState();
}

class _PresensiDosenPageState extends State<PresensiDosenPage> {
  final _service = DosenService();
  bool _loadingKelas = true;
  bool _loadingPertemuan = false;
  String? _error;
  List<KelasMengajarItem> _kelasList = [];
  KelasMengajarItem? _selectedKelas;
  List<PertemuanItem> _pertemuanList = [];

  @override
  void initState() {
    super.initState();
    _loadKelas();
  }

  Future<void> _loadKelas() async {
    setState(() {
      _loadingKelas = true;
      _error = null;
    });
    try {
      final list = await _service.fetchKelasMengajar(widget.profile.id);
      if (!mounted) return;
      KelasMengajarItem? sel;
      if (list.isNotEmpty) {
        if (widget.initialKelasId != null) {
          sel = list.firstWhere(
            (k) => k.id == widget.initialKelasId,
            orElse: () => list.first,
          );
        } else {
          sel = list.first;
        }
      }
      setState(() {
        _kelasList = list;
        _selectedKelas = sel;
        _loadingKelas = false;
      });
      if (sel != null) await _loadPertemuan(sel.id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar kelas yang diampu. Coba lagi.';
        _loadingKelas = false;
      });
    }
  }

  Future<void> _loadPertemuan(String kelasId) async {
    setState(() => _loadingPertemuan = true);
    try {
      final list = await _service.fetchPertemuanByKelas(kelasId);
      if (!mounted) return;
      setState(() {
        _pertemuanList = list;
        _loadingPertemuan = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPertemuan = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat sesi pertemuan kelas.'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openForm([PertemuanItem? existing]) async {
    final kelas = _selectedKelas;
    if (kelas == null) return;
    final maxKe = _pertemuanList.isEmpty
        ? 0
        : _pertemuanList
            .map((p) => p.pertemuanKe)
            .reduce((a, b) => a > b ? a : b);
    final savedId = await showPresensiPertemuanSheet(
      context,
      kelasId: kelas.id,
      dosenId: widget.profile.id,
      nextPertemuanKe: maxKe + 1,
      existing: existing,
    );
    if (savedId == null || !mounted) return;
    await _loadPertemuan(kelas.id);
    if (!mounted || existing != null) return;
    final created = _pertemuanList.where((p) => p.id == savedId);
    if (created.isNotEmpty) {
      await _openDetail(created.first);
    }
  }

  Future<void> _openDetail(PertemuanItem p) async {
    final kelas = _selectedKelas;
    if (kelas == null) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PresensiDetailPage(kelas: kelas, pertemuan: p),
      ),
    );
    if (changed == true && mounted) await _loadPertemuan(kelas.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Input Presensi')),
      floatingActionButton: _selectedKelas == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppColors.tealPrimary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Pertemuan Baru'),
            ),
      body: _loadingKelas
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _loadKelas)
              : _kelasList.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.class_outlined,
                      title: 'Belum Ada Kelas Diampu',
                      message:
                          'Admin Akademik belum menugaskan kelas jadwal ke akun dosen ini.',
                    )
                  : RefreshIndicator(
                      onRefresh: () => _loadPertemuan(_selectedKelas!.id),
                      color: AppColors.tealPrimary,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
                        children: [
                          DropdownButtonFormField<String>(
                            value: _selectedKelas?.id,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Kelas Perkuliahan',
                            ),
                            items: _kelasList
                                .map(
                                  (k) => DropdownMenuItem(
                                    value: k.id,
                                    child: Text(
                                      '${k.namaMk} (${k.namaKelas}) — ${k.jadwalText}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (id) {
                              if (id == null) return;
                              final picked = _kelasList.firstWhere(
                                (k) => k.id == id,
                              );
                              setState(() => _selectedKelas = picked);
                              _loadPertemuan(id);
                            },
                          ),
                          const SizedBox(height: 12),
                          if (_selectedKelas != null)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.softBlueBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.groups_rounded,
                                    color: AppColors.softBlueIcon,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${_selectedKelas!.jumlahPeserta} peserta KRS disetujui • '
                                      '${_pertemuanList.length} sesi tercatat',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.softBlueIcon,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 12),
                          if (_loadingPertemuan)
                            const Padding(
                              padding: EdgeInsets.all(36),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_pertemuanList.isEmpty)
                            const EmptyStateView(
                              icon: Icons.event_available_outlined,
                              title: 'Belum Ada Pertemuan',
                              message:
                                  'Tekan tombol Pertemuan Baru untuk membuka sesi dan mulai mengabsen.',
                            )
                          else
                            for (final p in _pertemuanList) ...[
                              _PertemuanCard(
                                item: p,
                                onTap: () => _openDetail(p),
                                onEdit: () => _openForm(p),
                              ),
                              const SizedBox(height: 10),
                            ],
                        ],
                      ),
                    ),
    );
  }
}

class _PertemuanCard extends StatelessWidget {
  const _PertemuanCard({
    required this.item,
    required this.onTap,
    required this.onEdit,
  });

  final PertemuanItem item;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x121D243B),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.indigoDark,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'P${item.pertemuanKe}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatTanggalIndo(item.tanggal),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if ((item.materi ?? '').isNotEmpty)
                        Text(
                          item.materi!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 19,
                    color: AppColors.indigoLight,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (item.totalTercatat == 0)
              const Text(
                'Belum ada absensi tercatat — ketuk untuk mulai mengisi.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.softAmberIcon,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  StatusBadge(
                    label: 'H: ${item.jumlahHadir}',
                    bgColor: AppColors.softTealBg,
                    fgColor: AppColors.softTealIcon,
                  ),
                  StatusBadge(
                    label: 'I: ${item.jumlahIzin}',
                    bgColor: AppColors.softBlueBg,
                    fgColor: AppColors.softBlueIcon,
                  ),
                  StatusBadge(
                    label: 'S: ${item.jumlahSakit}',
                    bgColor: AppColors.softAmberBg,
                    fgColor: AppColors.softAmberIcon,
                  ),
                  StatusBadge(
                    label: 'A: ${item.jumlahAlpha}',
                    bgColor: AppColors.softRoseBg,
                    fgColor: AppColors.softRoseIcon,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
