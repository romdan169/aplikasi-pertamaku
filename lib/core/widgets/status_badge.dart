import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  factory StatusBadge.krsStatus(String? status) {
    switch (status) {
      case 'draft':
        return const StatusBadge(
          label: 'Draft',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
      case 'diajukan':
        return const StatusBadge(
          label: 'Menunggu Validasi',
          bgColor: AppColors.softBlueBg,
          fgColor: AppColors.softBlueIcon,
        );
      case 'disetujui':
        return const StatusBadge(
          label: 'Disetujui',
          bgColor: AppColors.softTealBg,
          fgColor: AppColors.softTealIcon,
        );
      case 'ditolak':
        return const StatusBadge(
          label: 'Ditolak',
          bgColor: AppColors.softRoseBg,
          fgColor: AppColors.softRoseIcon,
        );
      default:
        return const StatusBadge(
          label: 'Belum Diisi',
          bgColor: Color(0xFFEDF2F7),
          fgColor: AppColors.textSecondary,
        );
    }
  }

  factory StatusBadge.presensi(String? status) {
    switch (status) {
      case 'hadir':
        return const StatusBadge(
          label: 'Hadir',
          bgColor: AppColors.softTealBg,
          fgColor: AppColors.softTealIcon,
        );
      case 'izin':
        return const StatusBadge(
          label: 'Izin',
          bgColor: AppColors.softBlueBg,
          fgColor: AppColors.softBlueIcon,
        );
      case 'sakit':
        return const StatusBadge(
          label: 'Sakit',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
      case 'alpha':
        return const StatusBadge(
          label: 'Alpha',
          bgColor: AppColors.softRoseBg,
          fgColor: AppColors.softRoseIcon,
        );
      default:
        return const StatusBadge(
          label: 'Belum Dicatat',
          bgColor: Color(0xFFEDF2F7),
          fgColor: AppColors.textSecondary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fgColor,
        ),
      ),
    );
  }
}
