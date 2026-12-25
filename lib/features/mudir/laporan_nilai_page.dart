import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_models.dart';
import '../../models/mudir_admin_models.dart';
import '../../services/admin_service.dart';
import '../../services/mudir_admin_service.dart';
import 'widgets/laporan_nilai_detail_sheet.dart';

class LaporanNilaiPage extends StatefulWidget {
  const LaporanNilaiPage({super.key});

  @override
  State<LaporanNilaiPage> createState() => _LaporanNilaiPageState();
}

class _LaporanNilaiPageState extends State<LaporanNilaiPage> {
  final _adminService = AdminService();
  final _service = MudirAdminService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  bool _initialized = false;
  String? _error;
  String _selectedTaId = 'semua';
  List<TahunAkademikItem> _taList = [];
  LaporanNilaiData? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
      final data = await _service.fetchLaporanNilai(taId: selTa);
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
        _error = 'Gagal memuat laporan nilai: $e';
        _loading = false;
      });
    }
  }

  List<String> _orderedGrades(Map<String, int> dist) {
    const standard = ['A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'D', 'E'];
    final out = <String>[];
    for (final g in standard) {
      final always = const {'A', 'B+', 'B', 'C+', 'C', 'D', 'E'}.contains(g);
      if (always || (dist[g] ?? 0) > 0) out.add(g);
    }
    for (final k in dist.keys) {
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final q = _searchCtrl.text.trim().toLowerCase();
    final filteredKelas = d == null
        ? const <KelasLaporanNilai>[]
        : d.kelasList.where((k) {
            if (q.isEmpty) return true;
            return k.namaMk.toLowerCase().contains(q) ||
                k.kodeMk.toLowerCase().contains(q) ||
                k.dosenNama.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Laporan Nilai')),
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
                              AppColors.tealPrimary,
                              AppColors.tealDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'REKAP CAPAIAN NILAI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              d.rataRataSemua == null
                                  ? 'Belum Ada Nilai'
                                  : 'Rata-rata: ${d.rataRataSemua!.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Dinilai: ${d.totalDinilai}/${d.totalPeserta}  •  '
                              'Publik: ${d.totalPublik}  •  Draft: ${d.totalDraft}',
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
                      if (d.distribusiHuruf.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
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
                              const Text(
                                'Distribusi Nilai Huruf',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              for (final g in _orderedGrades(d.distribusiHuruf))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 30,
                                        child: Text(
                                          g,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.indigoDark,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            minHeight: 8,
                                            backgroundColor:
                                                const Color(0xFFEEF0F6),
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                    Color>(
                                              AppColors.indigoLight,
                                            ),
                                            value: d.totalDinilai == 0
                                                ? 0
                                                : ((d.distribusiHuruf[g] ?? 0) /
                                                        d.totalDinilai)
                                                    .clamp(0.0, 1.0),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 28,
                                        child: Text(
                                          '${d.distribusiHuruf[g] ?? 0}',
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari mata kuliah atau dosen...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (filteredKelas.isEmpty)
                        const EmptyStateView(
                          icon: Icons.grading_outlined,
                          title: 'Belum Ada Laporan Nilai',
                          message:
                              'Belum ada kelas atau nilai tercatat pada filter ini.',
                        )
                      else
                        for (final k in filteredKelas) ...[
                          InkWell(
                            onTap: () => showLaporanNilaiDetailSheet(
                              context,
                              kelas: k,
                            ),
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
                                        label: k.rataRataAkhir == null
                                            ? 'Kosong'
                                            : 'Avg ${k.rataRataAkhir!.toStringAsFixed(1)}',
                                        bgColor: k.rataRataAkhir == null
                                            ? const Color(0xFFEEF0F6)
                                            : AppColors.softBlueBg,
                                        fgColor: k.rataRataAkhir == null
                                            ? AppColors.textSecondary
                                            : AppColors.softBlueIcon,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${k.kodeMk} • ${k.sks} SKS • ${k.dosenNama}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Dinilai: ${k.jumlahDinilai}/${k.totalPeserta}  •  '
                                    'Publik: ${k.jumlahPublik}  •  Draft: ${k.jumlahDraft}  •  '
                                    'Ketuk untuk detail',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.indigoLight,
                                    ),
                                  ),
                                ],
                              ),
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
