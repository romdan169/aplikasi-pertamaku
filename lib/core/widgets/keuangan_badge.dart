import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'status_badge.dart';

class KeuanganBadge {
  KeuanganBadge._();

  static StatusBadge tagihan(String? status) {
    switch (status) {
      case 'lunas':
        return const StatusBadge(
          label: 'Lunas',
          bgColor: AppColors.softTealBg,
          fgColor: AppColors.softTealIcon,
        );
      case 'sebagian':
        return const StatusBadge(
          label: 'Sebagian',
          bgColor: AppColors.softBlueBg,
          fgColor: AppColors.softBlueIcon,
        );
      case 'menunggu_verifikasi':
        return const StatusBadge(
          label: 'Menunggu Cek',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
      case 'dispensasi':
        return const StatusBadge(
          label: 'Dispensasi',
          bgColor: AppColors.softVioletBg,
          fgColor: AppColors.softVioletIcon,
        );
      default:
        return const StatusBadge(
          label: 'Belum Bayar',
          bgColor: AppColors.softRoseBg,
          fgColor: AppColors.softRoseIcon,
        );
    }
  }

  static StatusBadge pembayaran(String? status) {
    switch (status) {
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
          label: 'Menunggu Cek',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
    }
  }

  static String metodeLabel(String? m) {
    switch (m) {
      case 'transfer':
        return 'Transfer Bank';
      case 'qris':
        return 'QRIS';
      case 'tunai':
        return 'Tunai';
      default:
        return (m == null || m.isEmpty) ? 'Transfer Bank' : m;
    }
  }

  static String periodeLabel(String? p) {
    switch (p) {
      case 'semester':
        return 'Semester';
      case 'bulanan':
        return 'Bulanan';
      case 'tahunan':
        return 'Tahunan';
      case 'sekali':
        return 'Sekali Bayar';
      default:
        return (p == null || p.isEmpty) ? 'Semester' : p;
    }
  }
}
