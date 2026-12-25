import 'package:flutter/material.dart';
import '../../core/constants/app_roles.dart';
import '../../core/theme/app_colors.dart';

class RoleMenuItem {
  const RoleMenuItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
}

List<RoleMenuItem> menuItemsForRole(AppRole role) {
  switch (role) {
    case AppRole.mahasantri:
      return const [
        RoleMenuItem(id: 'jadwal', title: 'Jadwal Kuliah', subtitle: 'Jadwal & ruang', icon: Icons.schedule_rounded, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
        RoleMenuItem(id: 'krs', title: 'KRS Online', subtitle: 'Rencana studi', icon: Icons.assignment_outlined, iconBg: AppColors.softTealBg, iconColor: AppColors.softTealIcon),
        RoleMenuItem(id: 'presensi', title: 'Presensi', subtitle: 'Rekap kehadiran', icon: Icons.fact_check_outlined, iconBg: AppColors.softVioletBg, iconColor: AppColors.softVioletIcon),
        RoleMenuItem(id: 'khs', title: 'KHS & Nilai', subtitle: 'Nilai semester', icon: Icons.grade_outlined, iconBg: AppColors.softAmberBg, iconColor: AppColors.softAmberIcon),
        RoleMenuItem(id: 'transkrip', title: 'Transkrip & IPK', subtitle: 'Capaian studi', icon: Icons.workspace_premium_outlined, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
        RoleMenuItem(id: 'keuangan', title: 'Keuangan / SPP', subtitle: 'Tagihan & bayar', icon: Icons.account_balance_wallet_outlined, iconBg: AppColors.softRoseBg, iconColor: AppColors.softRoseIcon),
        RoleMenuItem(id: 'surat', title: 'Pengajuan Surat', subtitle: 'Aktif & izin', icon: Icons.description_outlined, iconBg: AppColors.softTealBg, iconColor: AppColors.softTealIcon),
        RoleMenuItem(id: 'kalender', title: 'Kalender', subtitle: 'Agenda akademik', icon: Icons.calendar_month_outlined, iconBg: AppColors.softVioletBg, iconColor: AppColors.softVioletIcon),
      ];
    case AppRole.dosen:
      return const [
        RoleMenuItem(id: 'jadwal_mengajar', title: 'Jadwal Mengajar', subtitle: 'Kelas diampu', icon: Icons.schedule_rounded, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
        RoleMenuItem(id: 'presensi_dosen', title: 'Input Presensi', subtitle: 'Catat pertemuan', icon: Icons.how_to_reg_outlined, iconBg: AppColors.softTealBg, iconColor: AppColors.softTealIcon),
        RoleMenuItem(id: 'nilai_dosen', title: 'Input Nilai', subtitle: 'Kelola & terbit', icon: Icons.edit_note_rounded, iconBg: AppColors.softAmberBg, iconColor: AppColors.softAmberIcon),
        RoleMenuItem(id: 'validasi_krs', title: 'Validasi KRS', subtitle: 'Bimbingan wali', icon: Icons.approval_outlined, iconBg: AppColors.softVioletBg, iconColor: AppColors.softVioletIcon),
        RoleMenuItem(id: 'pengumuman', title: 'Pengumuman', subtitle: 'Info kampus', icon: Icons.campaign_outlined, iconBg: AppColors.softRoseBg, iconColor: AppColors.softRoseIcon),
        RoleMenuItem(id: 'kalender', title: 'Kalender', subtitle: 'Agenda akademik', icon: Icons.calendar_month_outlined, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
      ];
    case AppRole.bendahara:
      return const [
        RoleMenuItem(id: 'verifikasi_bayar', title: 'Verifikasi Bayar', subtitle: 'Cek bukti transfer', icon: Icons.verified_outlined, iconBg: AppColors.softAmberBg, iconColor: AppColors.softAmberIcon),
        RoleMenuItem(id: 'tagihan', title: 'Tagihan', subtitle: 'Kelola SPP/Syariah', icon: Icons.receipt_long_outlined, iconBg: AppColors.softRoseBg, iconColor: AppColors.softRoseIcon),
        RoleMenuItem(id: 'jenis_tagihan', title: 'Jenis Tagihan', subtitle: 'Tarif & kategori', icon: Icons.payments_outlined, iconBg: AppColors.softTealBg, iconColor: AppColors.softTealIcon),
        RoleMenuItem(id: 'laporan_keuangan', title: 'Laporan', subtitle: 'Rekap penerimaan', icon: Icons.bar_chart_rounded, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
        RoleMenuItem(id: 'pengumuman', title: 'Pengumuman', subtitle: 'Info kampus', icon: Icons.campaign_outlined, iconBg: AppColors.softVioletBg, iconColor: AppColors.softVioletIcon),
        RoleMenuItem(id: 'kalender', title: 'Kalender', subtitle: 'Agenda akademik', icon: Icons.calendar_month_outlined, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
      ];
    case AppRole.admin:
      return const [
        RoleMenuItem(id: 'pengguna', title: 'Data Pengguna', subtitle: 'Akun & 5 peran', icon: Icons.people_outline_rounded, iconBg: AppColors.softVioletBg, iconColor: AppColors.softVioletIcon),
        RoleMenuItem(id: 'mata_kuliah', title: 'Mata Kuliah', subtitle: 'Kurikulum Tafsir', icon: Icons.menu_book_outlined, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
        RoleMenuItem(id: 'jadwal_kelas', title: 'Jadwal & Kelas', subtitle: 'Dosen & ruang', icon: Icons.event_note_outlined, iconBg: AppColors.softTealBg, iconColor: AppColors.softTealIcon),
        RoleMenuItem(
          id: 'tahun_akademik',
          title: 'Tahun Akademik',
          subtitle: 'Semester & KRS',
          icon: Icons.date_range_outlined,
          iconBg: AppColors.softAmberBg,
          iconColor: AppColors.softAmberIcon,
        ),
        RoleMenuItem(id: 'kelola_krs', title: 'Kelola KRS', subtitle: 'Rencana studi', icon: Icons.assignment_turned_in_outlined, iconBg: AppColors.softAmberBg, iconColor: AppColors.softAmberIcon),
        RoleMenuItem(id: 'keuangan', title: 'Keuangan / SPP', subtitle: 'Tagihan & bayar', icon: Icons.account_balance_wallet_outlined, iconBg: AppColors.softRoseBg, iconColor: AppColors.softRoseIcon),
        RoleMenuItem(id: 'kelola_surat', title: 'Layanan Surat', subtitle: 'Nomor & arsip', icon: Icons.description_outlined, iconBg: AppColors.softTealBg, iconColor: AppColors.softTealIcon),
        RoleMenuItem(id: 'pengumuman', title: 'Pengumuman', subtitle: 'Info kampus', icon: Icons.campaign_outlined, iconBg: AppColors.softVioletBg, iconColor: AppColors.softVioletIcon),
        RoleMenuItem(id: 'kalender', title: 'Kalender', subtitle: 'Agenda akademik', icon: Icons.calendar_month_outlined, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
      ];
    case AppRole.mudir:
      return const [
        RoleMenuItem(id: 'monitoring_akademik', title: 'Akademik', subtitle: 'Kelas & jadwal', icon: Icons.school_outlined, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
        RoleMenuItem(id: 'persetujuan_surat', title: 'Otorisasi Surat', subtitle: 'Persetujuan resmi', icon: Icons.task_alt_rounded, iconBg: AppColors.softTealBg, iconColor: AppColors.softTealIcon),
        RoleMenuItem(id: 'laporan_nilai', title: 'Rekap Nilai', subtitle: 'Pantau KHS & IPK', icon: Icons.analytics_outlined, iconBg: AppColors.softVioletBg, iconColor: AppColors.softVioletIcon),
        RoleMenuItem(id: 'laporan_keuangan', title: 'Keuangan', subtitle: 'Laporan Syariah', icon: Icons.account_balance_outlined, iconBg: AppColors.softAmberBg, iconColor: AppColors.softAmberIcon),
        RoleMenuItem(id: 'pengumuman', title: 'Pengumuman', subtitle: 'Arahan & info', icon: Icons.campaign_outlined, iconBg: AppColors.softRoseBg, iconColor: AppColors.softRoseIcon),
        RoleMenuItem(id: 'kalender', title: 'Kalender', subtitle: 'Agenda akademik', icon: Icons.calendar_month_outlined, iconBg: AppColors.softBlueBg, iconColor: AppColors.softBlueIcon),
      ];
  }
}
