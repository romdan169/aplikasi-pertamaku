import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/pengumuman_item.dart';
import '../../../services/fcm_service.dart';
import '../dashboard_widgets.dart';

void showNotifikasiSheet(
  BuildContext context, {
  required List<PengumumanItem> pengumuman,
  required VoidCallback onOpenAllPengumuman,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.88,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 14, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Notifikasi & Info',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onOpenAllPengumuman();
                    },
                    child: const Text('Semua Info'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ValueListenableBuilder<NotificationPermissionStatus>(
                valueListenable: FcmService.instance.permissionStatus,
                builder: (_, status, __) {
                  final ok = !status.known || status.isFullyEnabled;
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: ok ? AppColors.softTealBg : AppColors.goldSoftBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          ok
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_off_rounded,
                          size: 20,
                          color: ok
                              ? AppColors.softTealIcon
                              : AppColors.goldSoftText,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                status.title,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: ok
                                      ? AppColors.softTealIcon
                                      : AppColors.goldSoftText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                status.description,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  color: ok
                                      ? AppColors.softTealIcon
                                      : AppColors.goldSoftText,
                                ),
                              ),
                              if (!ok) ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 34,
                                  child: ElevatedButton(
                                    onPressed: () => FcmService.instance
                                        .openNotificationSettings(
                                      channelOnly: status.appEnabled &&
                                          !status.channelEnabled,
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.oceanPrimary,
                                      minimumSize: const Size(0, 34),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      textStyle: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    child: const Text('Buka Pengaturan'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'PENGUMUMAN TERBARU',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: pengumuman.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada pengumuman terbaru.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                      itemCount: pengumuman.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final item = pengumuman[idx];
                        return InkWell(
                          onTap: () {
                            Navigator.of(ctx).pop();
                            showPengumumanDetailSheet(context, item);
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.iceBlueBg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    item.isPinned
                                        ? Icons.push_pin_rounded
                                        : Icons.campaign_rounded,
                                    size: 18,
                                    color: item.isPinned
                                        ? AppColors.goldDark
                                        : AppColors.oceanPrimary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.judul,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.formattedDate,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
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
