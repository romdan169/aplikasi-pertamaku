import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/dosen_models.dart';
import '../../models/user_profile.dart';
import '../../services/dosen_service.dart';
import 'widgets/nilai_input_sheet.dart';

class NilaiDosenPage extends StatefulWidget {
  const NilaiDosenPage({
    super.key,
    required this.profile,
    this.initialKelasId,
  });

  final UserProfile profile;
  final String? initialKelasId;

  @override
  State<NilaiDosenPage> createState() => _NilaiDosenPageState();
}

class _NilaiDosenPageState extends State<NilaiDosenPage> {
  final _service = DosenService();
  bool _loadingKelas = true;
  bool _loadingNilai = false;
  bool _busyBatch = false;
  String? _error;
  List<KelasMengajarItem> _kelasList = [];
  KelasMengajarItem? _selectedKelas;
  List<NilaiPesertaItem> _items = [];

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
        sel = widget.initialKelasId != null
            ? list.firstWhere(
                (k) => k.id == widget.initialKelasId,
                orElse: () => list.first,
              )
            : list.first;
      }
      setState(() {
        _kelasList = list;
        _selectedKelas = sel;
        _loadingKelas = false;
      });
      if (sel != null) await _loadNilai(sel.id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar kelas yang diampu. Coba lagi.';
        _loadingKelas = false;
      });
    }
  }

  Future<void> _loadNilai(String kelasId) async {
    setState(() => _loadingNilai = true);
    try {
      final list = await _service.fetchNilaiByKelas(kelasId);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loadingNilai = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingNilai = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memuat daftar nilai peserta kelas.'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openInput(NilaiPesertaItem item) async {
    final ok = await showNilaiInputSheet(
      context,
      item: item,
      dosenId: widget.profile.id,
    );
    if (ok == true && mounted && _selectedKelas != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nilai ${item.namaLengkap} berhasil disimpan.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _loadNilai(_selectedKelas!.id);
    }
  }

  Future<void> _tarikKehadiran() async {
    final kelas = _selectedKelas;
    if (kelas == null || _busyBatch) return;
    final targets = _items.where((e) => e.persenKehadiran != null).toList();
    if (targets.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tarik Kehadiran Otomatis?'),
        content: Text(
          'Nilai kehadiran untuk ${targets.length} mahasantri akan diisi berdasarkan persentase rekap presensi kelas ini. Nilai Tugas, UTS, dan UAS tidak diubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _busyBatch = true);
    try {
      for (final item in targets) {
        await _service.saveNilai(
          krsDetailId: item.krsDetailId,
          dosenId: widget.profile.id,
          kehadiran: item.persenKehadiran!.clamp(0, 100).toDouble(),
          tugas: item.nilaiTugas,
          uts: item.nilaiUts,
          uas: item.nilaiUas,
          isPublished: item.isPublished,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kehadiran ${targets.length} peserta berhasil diperbarui.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _loadNilai(kelas.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menarik kehadiran: $e'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyBatch = false);
    }
  }

  Future<void> _publishAll() async {
    final kelas = _selectedKelas;
    if (kelas == null || _busyBatch) return;
    final targets = _items
        .where((e) => e.nilaiId != null && !e.isPublished)
        .map((e) => e.krsDetailId)
        .toList();
    if (targets.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publikasikan Semua Draft?'),
        content: Text(
          '${targets.length} nilai berstatus Draft akan langsung terlihat oleh mahasantri di menu KHS & Transkrip.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 40)),
            child: const Text('Publikasikan'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _busyBatch = true);
    try {
      await _service.publishAllNilai(targets);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${targets.length} nilai berhasil dipublikasikan.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _loadNilai(kelas.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mempublikasikan nilai: $e'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyBatch = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sudahDinilai = _items.where((e) => e.nilaiId != null).length;
    final publik = _items.where((e) => e.isPublished).length;
    final draftCount =
        _items.where((e) => e.nilaiId != null && !e.isPublished).length;
    final hasPresensi = _items.any((e) => e.persenKehadiran != null);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Input Nilai')),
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
                      onRefresh: () => _loadNilai(_selectedKelas!.id),
                      color: AppColors.tealPrimary,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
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
                              _loadNilai(id);
                            },
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.indigoDark,
                                  AppColors.indigoLight,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'REKAP PENILAIAN',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                    color: Color(0xD9FFFFFF),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$sudahDinilai / ${_items.length} Peserta Dinilai',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Publik: $publik  •  Draft: $draftCount  •  Belum: ${_items.length - sudahDinilai}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xEBFFFFFF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_items.isNotEmpty && (hasPresensi || draftCount > 0)) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                if (hasPresensi)
                                  OutlinedButton.icon(
                                    onPressed:
                                        _busyBatch ? null : _tarikKehadiran,
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 40),
                                    ),
                                    icon: const Icon(
                                      Icons.sync_rounded,
                                      size: 17,
                                    ),
                                    label: const Text(
                                      'Tarik Kehadiran',
                                      style: TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                if (draftCount > 0)
                                  ElevatedButton.icon(
                                    onPressed: _busyBatch ? null : _publishAll,
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(0, 40),
                                      backgroundColor: AppColors.tealPrimary,
                                    ),
                                    icon: const Icon(
                                      Icons.publish_rounded,
                                      size: 17,
                                    ),
                                    label: Text(
                                      'Publikasikan ($draftCount)',
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),
                          if (_loadingNilai || _busyBatch)
                            const Padding(
                              padding: EdgeInsets.all(36),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_items.isEmpty)
                            const EmptyStateView(
                              icon: Icons.groups_outlined,
                              title: 'Belum Ada Peserta',
                              message:
                                  'Belum ada mahasantri dengan KRS disetujui pada kelas ini.',
                            )
                          else
                            for (final item in _items) ...[
                              _NilaiPesertaCard(
                                item: item,
                                onTap: () => _openInput(item),
                              ),
                              const SizedBox(height: 10),
                            ],
                        ],
                      ),
                    ),
    );
  }
}

class _NilaiPesertaCard extends StatelessWidget {
  const _NilaiPesertaCard({required this.item, required this.onTap});
  final NilaiPesertaItem item;
  final VoidCallback onTap;

  String _fmt(double? v) {
    if (v == null) return '-';
    return v == v.truncateToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final badge = item.nilaiId == null
        ? const StatusBadge(
            label: 'Belum Dinilai',
            bgColor: Color(0xFFEEF0F6),
            fgColor: AppColors.textSecondary,
          )
        : item.isPublished
            ? const StatusBadge(
                label: 'Publik',
                bgColor: AppColors.softTealBg,
                fgColor: AppColors.softTealIcon,
              )
            : const StatusBadge(
                label: 'Draft',
                bgColor: AppColors.softAmberBg,
                fgColor: AppColors.softAmberIcon,
              );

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.namaLengkap,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'NIM: ${item.nim}'
                        '${item.persenKehadiran != null ? ' • Presensi ${_fmt(item.persenKehadiran)}%' : ''}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                badge,
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'H: ${_fmt(item.nilaiKehadiran)}   '
                    'T: ${_fmt(item.nilaiTugas)}   '
                    'UTS: ${_fmt(item.nilaiUts)}   '
                    'UAS: ${_fmt(item.nilaiUas)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: item.sudahDinilai
                        ? AppColors.softBlueBg
                        : const Color(0xFFEEF0F6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.sudahDinilai
                        ? '${_fmt(item.nilaiAkhir)} (${item.nilaiHuruf ?? '-'})'
                        : 'Isi Nilai',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: item.sudahDinilai
                          ? AppColors.indigoDark
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
