import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/pengumuman_models.dart';

enum PengumumanDetailAction { edit, delete }

Future<PengumumanDetailAction?> showPengumumanDetailSheet(
  BuildContext context, {
  required PengumumanItem item,
  required bool canManage,
}) {
  return showModalBottomSheet<PengumumanDetailAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PengumumanDetailSheet(item: item, canManage: canManage),
  );
}

StatusBadge buildPengumumanKategoriBadge(String kategori) {
  switch (kategori) {
    case 'penting':
      return const StatusBadge(
        label: 'Penting',
        bgColor: AppColors.softRoseBg,
        fgColor: AppColors.softRoseIcon,
      );
    case 'akademik':
      return const StatusBadge(
        label: 'Akademik',
        bgColor: AppColors.softBlueBg,
        fgColor: AppColors.softBlueIcon,
      );
    case 'keuangan':
      return const StatusBadge(
        label: 'Keuangan',
        bgColor: AppColors.softTealBg,
        fgColor: AppColors.softTealIcon,
      );
    case 'kemahasiswaan':
      return const StatusBadge(
        label: 'Kemahasiswaan',
        bgColor: AppColors.softVioletBg,
        fgColor: AppColors.softVioletIcon,
      );
    default:
      return const StatusBadge(
        label: 'Umum',
        bgColor: Color(0xFFEEF0F6),
        fgColor: AppColors.textSecondary,
      );
  }
}

class _PengumumanDetailSheet extends StatelessWidget {
  const _PengumumanDetailSheet({
    required this.item,
    required this.canManage,
  });

  final PengumumanItem item;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.88;
    final url = (item.lampiranUrl ?? '').trim();
    final author = (item.namaPembuat ?? '').isNotEmpty
        ? item.namaPembuat!
        : 'Pengelola Kampus';
    final targetText = item.targetRoles.isEmpty
        ? 'Semua Peran'
        : item.targetRoles.map(PengumumanItem.roleLabel).join(', ');

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: SingleChildScrollView(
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
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    buildPengumumanKategoriBadge(item.kategori),
                    if (item.isPinned)
                      const StatusBadge(
                        label: 'Disematkan',
                        bgColor: AppColors.softAmberBg,
                        fgColor: AppColors.softAmberIcon,
                      ),
                    if (!item.isPublished)
                      const StatusBadge(
                        label: 'Draft',
                        bgColor: Color(0xFFEEF0F6),
                        fgColor: AppColors.textSecondary,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.judul,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatTanggalIndo(item.tanggalTampil)} • $author',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: SelectableText(
                    item.isi,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (url.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                    decoration: BoxDecoration(
                      color: AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          size: 18,
                          color: AppColors.softBlueIcon,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            url,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.softBlueIcon,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: url));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Tautan lampiran disalin.'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: const Text('Salin'),
                        ),
                      ],
                    ),
                  ),
                ],
                if (canManage) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Target Peran: $targetText',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.indigoLight,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context)
                              .pop(PengumumanDetailAction.delete),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            side: const BorderSide(
                              color: AppColors.softRoseIcon,
                            ),
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.softRoseIcon,
                          ),
                          label: const Text(
                            'Hapus',
                            style: TextStyle(color: AppColors.softRoseIcon),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.of(context)
                              .pop(PengumumanDetailAction.edit),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
