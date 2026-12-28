import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_models.dart';
import '../../models/mudir_admin_models.dart';
import '../../services/admin_service.dart';
import '../../services/mudir_admin_service.dart';

class MonitoringAkademikPage extends StatefulWidget {
  const MonitoringAkademikPage({super.key});

  @override
  State<MonitoringAkademikPage> createState() => _MonitoringAkademikPageState();
}

class _MonitoringAkademikPageState extends State<MonitoringAkademikPage> {
  final _adminService = AdminService();
  final _service = MudirAdminService();
  bool _loading = true;
  bool _initialized = false;
  String? _error;
  String _selectedTaId = 'semua';
  List<TahunAkademikItem> _taList = [];
  MonitoringAkademikData? _data;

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
      final taList = await _adminService.fetchTahunAkademik();
      var selTa = _selectedTaId;
      if (!_initialized) {
        final active = taList.where((t) => t.isAktif).toList();
        selTa = active.isNotEmpty ? active.first.id : 'semua';
        _initialized = true;
      } else if (selTa != 'semua' && !taList.any((t) => t.id == selTa)) {
        selTa = 'semua';
      }
      final data = await _service.fetchMonitoringAkademik(taId: selTa);
      if (!mounted) return;
      setState(() {
        _taList = taList;
        _selectedTaId = selTa;
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat monitoring akademik: $e';
        _loading = false;
      });
    }
  }

  Widget _statBox(String label, String value, Color bg, Color fg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Monitoring Akademik')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || d == null
              ? ErrorRetryView(
                  message: _error ?? 'Data tidak tersedia.',
                  onRetry: _load,
                )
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
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'IKHTISAR KAMPUS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${d.mhsAktif} Mahasantri Aktif',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total: ${d.totalMahasantri}  •  Cuti: ${d.mhsCuti}  •  '
                              'Nonaktif: ${d.mhsNonaktif}  •  Lulus: ${d.mhsLulus}  •  Keluar: ${d.mhsKeluar}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xEBFFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedTaId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Periode Tahun Akademik',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'semua',
                            child: Text('Semua Tahun Akademik'),
                          ),
                          for (final t in _taList)
                            DropdownMenuItem(
                              value: t.id,
                              child: Text(
                                t.isAktif ? '${t.nama} (Aktif)' : t.nama,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null && v != _selectedTaId) {
                            setState(() => _selectedTaId = v);
                            _load();
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _statBox(
                            'Dosen Aktif',
                            '${d.totalDosen}',
                            AppColors.softTealBg,
                            AppColors.softTealIcon,
                          ),
                          const SizedBox(width: 8),
                          _statBox(
                            'Mata Kuliah',
                            '${d.totalMataKuliah}',
                            AppColors.softBlueBg,
                            AppColors.softBlueIcon,
                          ),
                          const SizedBox(width: 8),
                          _statBox(
                            'Kelas',
                            '${d.kelasList.length}',
                            AppColors.softVioletBg,
                            AppColors.softVioletIcon,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        title: 'Rekap Daftar Kuliah',
                        trailing: '${d.totalKrs} Terdaftar',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                minHeight: 8,
                                backgroundColor: const Color(0xFFEEF0F6),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.tealPrimary,
                                ),
                                value: d.totalKrs == 0
                                    ? 0
                                    : d.krsDisetujui / d.totalKrs,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusBadge(
                                  label: 'Aktif: ${d.krsDisetujui}',
                                  bgColor: AppColors.softTealBg,
                                  fgColor: AppColors.softTealIcon,
                                ),
                                StatusBadge(
                                  label: 'Diajukan: ${d.krsDiajukan}',
                                  bgColor: AppColors.softAmberBg,
                                  fgColor: AppColors.softAmberIcon,
                                ),
                                StatusBadge(
                                  label: 'Draft: ${d.krsDraft}',
                                  bgColor: const Color(0xFFEEF0F6),
                                  fgColor: AppColors.textSecondary,
                                ),
                                StatusBadge(
                                  label: 'Ditolak: ${d.krsDitolak}',
                                  bgColor: AppColors.softRoseBg,
                                  fgColor: AppColors.softRoseIcon,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SectionCard(
                        title: 'Rekap Presensi Perkuliahan',
                        trailing: d.persenHadir == null
                            ? '-'
                            : '${d.persenHadir!.toStringAsFixed(1)}% Hadir',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${d.totalPertemuan} pertemuan tercatat • ${d.totalPresensi} entri kehadiran',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                minHeight: 8,
                                backgroundColor: const Color(0xFFEEF0F6),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.indigoLight,
                                ),
                                value: d.persenHadir == null
                                    ? 0
                                    : (d.persenHadir! / 100.0).clamp(0.0, 1.0),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                StatusBadge(
                                  label: 'Hadir: ${d.hadirCount}',
                                  bgColor: AppColors.softTealBg,
                                  fgColor: AppColors.softTealIcon,
                                ),
                                StatusBadge(
                                  label: 'Izin: ${d.izinCount}',
                                  bgColor: AppColors.softBlueBg,
                                  fgColor: AppColors.softBlueIcon,
                                ),
                                StatusBadge(
                                  label: 'Sakit: ${d.sakitCount}',
                                  bgColor: AppColors.softAmberBg,
                                  fgColor: AppColors.softAmberIcon,
                                ),
                                StatusBadge(
                                  label: 'Alpha: ${d.alphaCount}',
                                  bgColor: AppColors.softRoseBg,
                                  fgColor: AppColors.softRoseIcon,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Progres Kelas Perkuliahan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (d.kelasList.isEmpty)
                        const EmptyStateView(
                          icon: Icons.class_outlined,
                          title: 'Belum Ada Kelas',
                          message:
                              'Belum ada kelas jadwal pada periode Tahun Akademik ini.',
                        )
                      else
                        for (final k in d.kelasList) ...[
                          Container(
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
                                      child: Text(
                                        '${k.namaMk} (${k.namaKelas})',
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    StatusBadge(
                                      label: k.persenHadir == null
                                          ? 'Belum Absen'
                                          : '${k.persenHadir!.toStringAsFixed(0)}% Hadir',
                                      bgColor: k.persenHadir == null
                                          ? const Color(0xFFEEF0F6)
                                          : AppColors.softTealBg,
                                      fgColor: k.persenHadir == null
                                          ? AppColors.textSecondary
                                          : AppColors.softTealIcon,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${k.dosenNama ?? 'Dosen belum diatur'} • ${k.jadwalText}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${k.kodeMk} • ${k.sks} SKS • Peserta: ${k.jumlahPeserta}/${k.kuota} • ${k.jumlahPertemuan} pertemuan',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.indigoLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.trailing,
    required this.child,
  });

  final String title;
  final String trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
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
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                trailing,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.indigoLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
