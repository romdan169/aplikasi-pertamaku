import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/fcm_service.dart';

class NotificationStatusCard extends StatefulWidget {
  const NotificationStatusCard({super.key});

  @override
  State<NotificationStatusCard> createState() => _NotificationStatusCardState();
}

class _NotificationStatusCardState extends State<NotificationStatusCard> {
  @override
  void initState() {
    super.initState();
    FcmService.instance.refreshNotificationState();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<NotificationPermissionStatus>(
      valueListenable: FcmService.instance.permissionStatus,
      builder: (context, status, _) {
        final Color bgColor;
        final Color accentColor;
        final IconData icon;

        if (!status.known) {
          bgColor = AppColors.background;
          accentColor = AppColors.indigoDark;
          icon = Icons.notifications_outlined;
        } else if (status.isFullyEnabled) {
          bgColor = AppColors.softTealBg;
          accentColor = AppColors.softTealIcon;
          icon = Icons.notifications_active_rounded;
        } else {
          bgColor = AppColors.softRoseBg;
          accentColor = AppColors.softRoseIcon;
          icon = Icons.notifications_off_rounded;
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: accentColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status.title,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: status.known
                                ? accentColor
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          status.description,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          FcmService.instance.openNotificationSettings(
                        channelOnly: status.known &&
                            status.appEnabled &&
                            !status.channelEnabled,
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: AppColors.surface,
                        side: BorderSide(color: accentColor),
                      ),
                      icon: Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: accentColor,
                      ),
                      label: Text(
                        status.isFullyEnabled
                            ? 'Pengaturan Notif'
                            : 'Aktifkan Notif',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          FcmService.instance.openAppDetailsSettings(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                      ),
                      icon: const Icon(
                        Icons.settings_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      label: const Text(
                        'Info Aplikasi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
