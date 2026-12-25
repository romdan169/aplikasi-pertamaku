import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'status_badge.dart';

class SuratBadge {
  SuratBadge._();

  static StatusBadge status(String? status) {
    switch (status) {
      case 'diproses':
        return const StatusBadge(
          label: 'Diproses',
          bgColor: AppColors.softBlueBg,
          fgColor: AppColors.softBlueIcon,
        );
      case 'disetujui':
        return const StatusBadge(
          label: 'Disetujui Mudir',
          bgColor: AppColors.softVioletBg,
          fgColor: AppColors.softVioletIcon,
        );
      case 'selesai':
        return const StatusBadge(
          label: 'Selesai',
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
          label: 'Diajukan',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
    }
  }

  static String jenisLabel(String? jenis) {
    switch (jenis) {
      case 'aktif_kuliah':
        return 'Keterangan Aktif Kuliah';
      case 'izin':
        return 'Surat Izin';
      case 'cuti':
        return 'Permohonan Cuti';
      case 'rekomendasi':
        return 'Surat Rekomendasi';
      case 'keterangan_lulus':
        return 'Keterangan Lulus';
      case 'lainnya':
        return 'Surat Lainnya';
      default:
        return (jenis == null || jenis.isEmpty) ? 'Surat' : jenis;
    }
  }

  static StatusBadge kategoriKalender(String? kategori) {
    switch (kategori) {
      case 'perkuliahan':
        return const StatusBadge(label: 'Perkuliahan', bgColor: AppColors.softTealBg, fgColor: AppColors.softTealIcon);
      case 'ujian':
        return const StatusBadge(label: 'Ujian', bgColor: AppColors.softRoseBg, fgColor: AppColors.softRoseIcon);
      case 'libur':
        return const StatusBadge(label: 'Libur', bgColor: AppColors.softAmberBg, fgColor: AppColors.softAmberIcon);
      case 'kegiatan':
        return const StatusBadge(label: 'Kegiatan', bgColor: AppColors.softVioletBg, fgColor: AppColors.softVioletIcon);
      default:
        return const StatusBadge(label: 'Akademik', bgColor: AppColors.softBlueBg, fgColor: AppColors.softBlueIcon);
    }
  }

  static Color kategoriColor(String? kategori) {
    switch (kategori) {
      case 'perkuliahan':
        return AppColors.softTealIcon;
      case 'ujian':
        return AppColors.softRoseIcon;
      case 'libur':
        return AppColors.softAmberIcon;
      case 'kegiatan':
        return AppColors.softVioletIcon;
      default:
        return AppColors.softBlueIcon;
    }
  }
}
