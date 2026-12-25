import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/dosen_models.dart';
import '../../models/user_profile.dart';
import '../../services/dosen_service.dart';
import 'nilai_dosen_page.dart';
import 'presensi_dosen_page.dart';

class JadwalMengajarPage extends StatefulWidget {
  const JadwalMengajarPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<JadwalMengajarPage> createState() => _JadwalMengajarPageState();
}

class _JadwalMengajarPageState extends State<JadwalMengajarPage> {
  final _service = DosenService();
  bool _loading = true;
  String? _error;
  String? _activeTaId;
  bool _hanyaAktif = true;
  List<KelasMengajarItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _service.fetchActiveTaId(),
        _service.fetchKelasMengajar(widget.profile.id),
      ]);
      if (!mounted) return;
      final activeId = results[0] as String?;
      final list = results[1] as List<KelasMengajarItem>;
      final hasActiveKelas =
          activeId != null && list.any((k) => k.tahunAkademikId == activeId);
      setState(() {
        _activeTaId = activeId;
        _items = list;
        _hanyaAktif = hasActiveKelas;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat jadwal mengajar. Coba lagi.';
        _loading = false;
      });
    }
  }

  List<KelasMengajarItem> get _filtered {
    if (!_hanyaAktif || _activeTaId == null) return _items;
    return _items.where((k) => k.tahunAkademikId == _activeTaId).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final totalSks = list.fold<int>(0, (s, k) => s + k.sks);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Jadwal Mengajar')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.tealPrimary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.indigoDark,
                              AppColors.indigoLight,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'BEBAN MENGAJAR',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.7,
                                      color: Color(0xD9FFFFFF),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${list.length} Kelas • $totalSks SKS',
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.menu_book_rounded,
                              size: 40,
                              color: Color(0xB3FFFFFF),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_activeTaId != null && _items.isNotEmpty)
                        Row(
                          children: [
                            ChoiceChip(
                              label: const Text('TA Aktif'),
                              selected: _hanyaAktif,
                              onSelected: (_) =>
                                  setState(() => _hanyaAktif = true),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Semua TA'),
                              selected: !_hanyaAktif,
                              onSelected: (_) =>
                                  setState(() => _hanyaAktif = false),
                            ),
                          ],
                        ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        const EmptyStateView(
                          icon: Icons.event_busy_outlined,
                          title: 'Belum Ada Jadwal',
                          message:
                              'Belum ada kelas jadwal yang ditugaskan kepada Anda pada periode ini.',
                        )
                      else
                        for (final k in list) ...[
                          _KelasCard(
                            item: k,
                            onPresensi: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => PresensiDosenPage(
                                  profile: widget.profile,
                                  initialKelasId: k.id,
                                ),
                              ),
                            ).then((_) {
                              if (mounted) _load();
                            }),
                            onNilai: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => NilaiDosenPage(
                                  profile: widget.profile,
                                  initialKelasId: k.id,
                                ),
                              ),
                            ).then((_) {
                              if (mounted) _load();
                            }),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _KelasCard extends StatelessWidget {
  const _KelasCard({
    required this.item,
    required this.onPresensi,
    required this.onNilai,
  });

  final KelasMengajarItem item;
  final VoidCallback onPresensi;
  final VoidCallback onNilai;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x121D243B),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                label: '${item.kodeMk} • ${item.sks} SKS',
                bgColor: AppColors.softBlueBg,
                fgColor: AppColors.softBlueIcon,
              ),
              const SizedBox(width: 6),
              StatusBadge(
                label: 'Kelas ${item.namaKelas}',
                bgColor: AppColors.softVioletBg,
                fgColor: AppColors.softVioletIcon,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.namaMk,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.jadwalText} • ${(item.ruangan ?? '').isEmpty ? 'Ruangan menyusul' : item.ruangan}',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.tahunAkademikNama} • ${item.jumlahPeserta}/${item.kuota} peserta • ${item.jumlahPertemuan} pertemuan',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.indigoLight,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPresensi,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  icon: const Icon(Icons.fact_check_outlined, size: 17),
                  label: const Text('Presensi', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onNilai,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                  ),
                  icon: const Icon(Icons.grading_rounded, size: 17),
                  label: const Text('Input Nilai', style: TextStyle(fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
