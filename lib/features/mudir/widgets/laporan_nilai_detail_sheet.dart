import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/mudir_admin_models.dart';

Future<void> showLaporanNilaiDetailSheet(
  BuildContext context, {
  required KelasLaporanNilai kelas,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LaporanNilaiDetailSheet(kelas: kelas),
  );
}

class _LaporanNilaiDetailSheet extends StatelessWidget {
  const _LaporanNilaiDetailSheet({required this.kelas});
  final KelasLaporanNilai kelas;

  String _fmt(double? v) {
    if (v == null) return '-';
    return v == v.truncateToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.86;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${kelas.namaMk} (${kelas.namaKelas})',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${kelas.kodeMk} • ${kelas.sks} SKS • ${kelas.dosenNama}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              if (kelas.peserta.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'Belum ada peserta Daftar Kuliah aktif pada kelas ini.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: kelas.peserta.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final p = kelas.peserta[idx];
                      final badge = !p.sudahDinilai
                          ? const StatusBadge(
                              label: 'Belum',
                              bgColor: Color(0xFFEEF0F6),
                              fgColor: AppColors.textSecondary,
                            )
                          : p.isPublished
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
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.namaLengkap,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'NIM: ${p.nim}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                badge,
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'H: ${_fmt(p.nilaiKehadiran)}  '
                                    'T: ${_fmt(p.nilaiTugas)}  '
                                    'UTS: ${_fmt(p.nilaiUts)}  '
                                    'UAS: ${_fmt(p.nilaiUas)}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                Text(
                                  p.sudahDinilai
                                      ? '${_fmt(p.nilaiAkhir)} (${p.nilaiHuruf ?? '-'})'
                                      : '-',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.indigoDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
