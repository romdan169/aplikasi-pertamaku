import 'package:flutter/material.dart';
import '../../models/user_profile.dart';
import '../admin/data_pengguna_page.dart';
import '../admin/kelas_jadwal_page.dart';
import '../admin/kelola_krs_page.dart';
import '../admin/mata_kuliah_page.dart';
import '../admin/tahun_akademik_page.dart';
import '../akademik/jadwal_page.dart';
import '../akademik/khs_page.dart';
import '../akademik/krs_page.dart';
import '../akademik/presensi_page.dart';
import '../akademik/transkrip_page.dart';
import '../dosen/jadwal_mengajar_page.dart';
import '../dosen/nilai_dosen_page.dart';
import '../dosen/presensi_dosen_page.dart';
import '../dosen/validasi_krs_page.dart';
import '../kalender/kalender_page.dart';
import '../keuangan/jenis_tagihan_page.dart';
import '../keuangan/kelola_tagihan_page.dart';
import '../keuangan/keuangan_admin_hub_page.dart';
import '../keuangan/keuangan_mahasantri_page.dart';
import '../keuangan/laporan_keuangan_page.dart';
import '../keuangan/verifikasi_bayar_page.dart';
import '../mudir/laporan_nilai_page.dart';
import '../mudir/monitoring_akademik_page.dart';
import '../pengumuman/pengumuman_page.dart';
import '../surat/surat_admin_page.dart';
import '../surat/surat_mahasantri_page.dart';
import '../surat/surat_mudir_page.dart';
import 'role_menu_config.dart';

bool handleAkademikNavigation(
  BuildContext context,
  UserProfile profile,
  RoleMenuItem item, {
  VoidCallback? onReturn,
}) {
  Widget? page;
  switch (item.id) {
    case 'jadwal':
      page = JadwalPage(profile: profile);
    case 'krs':
      page = KrsPage(profile: profile);
    case 'presensi':
      page = PresensiPage(profile: profile);
    case 'khs':
      page = KhsPage(profile: profile);
    case 'transkrip':
      page = TranskripPage(profile: profile);
    case 'keuangan':
      page = profile.role.dbValue == 'mahasantri'
          ? KeuanganMahasantriPage(profile: profile)
          : KeuanganAdminHubPage(profile: profile);
    case 'verifikasi_bayar':
      page = VerifikasiBayarPage(profile: profile);
    case 'tagihan':
      page = KelolaTagihanPage(profile: profile);
    case 'jenis_tagihan':
      page = const JenisTagihanPage();
    case 'laporan_keuangan':
      page = LaporanKeuanganPage(profile: profile);
    case 'surat':
      page = SuratMahasantriPage(profile: profile);
    case 'kelola_surat':
      page = SuratAdminPage(profile: profile);
    case 'persetujuan_surat':
      page = SuratMudirPage(profile: profile);
    case 'kalender':
      page = KalenderPage(profile: profile);
    case 'jadwal_mengajar':
      page = JadwalMengajarPage(profile: profile);
    case 'presensi_dosen':
      page = PresensiDosenPage(profile: profile);
    case 'nilai_dosen':
      page = NilaiDosenPage(profile: profile);
    case 'validasi_krs':
      page = ValidasiKrsPage(profile: profile);
    case 'pengguna':
      page = const DataPenggunaPage();
    case 'mata_kuliah':
      page = const MataKuliahPage();
    case 'jadwal_kelas':
      page = const KelasJadwalPage();
    case 'tahun_akademik':
      page = const TahunAkademikPage();
    case 'kelola_krs':
      page = KelolaKrsPage(profile: profile);
    case 'pengumuman':
      page = PengumumanPage(profile: profile);
    case 'monitoring_akademik':
      page = const MonitoringAkademikPage();
    case 'laporan_nilai':
      page = const LaporanNilaiPage();
    default:
      return false;
  }

  Navigator.of(context)
      .push<void>(MaterialPageRoute<void>(builder: (_) => page!))
      .then((_) {
    if (context.mounted) onReturn?.call();
  });
  return true;
}

bool handleNotificationNavigation(
  BuildContext context,
  UserProfile profile,
  Map<String, dynamic> data, {
  VoidCallback? onReturn,
}) {
  final type = (data['type'] ?? '').toString().trim().toLowerCase();
  final role = profile.role.dbValue;
  Widget? page;

  switch (type) {
    case 'pengumuman':
      page = PengumumanPage(profile: profile);
    case 'tagihan':
      if (role == 'mahasantri') {
        page = KeuanganMahasantriPage(profile: profile);
      } else if (role == 'admin' || role == 'bendahara') {
        page = KelolaTagihanPage(profile: profile);
      } else if (role == 'mudir') {
        page = LaporanKeuanganPage(profile: profile);
      }
    case 'pembayaran':
      if (role == 'mahasantri') {
        page = KeuanganMahasantriPage(profile: profile);
      } else if (role == 'admin' || role == 'bendahara') {
        page = VerifikasiBayarPage(profile: profile);
      } else if (role == 'mudir') {
        page = LaporanKeuanganPage(profile: profile);
      }
    case 'krs':
      if (role == 'mahasantri') {
        page = KrsPage(profile: profile);
      } else if (role == 'dosen') {
        page = ValidasiKrsPage(profile: profile);
      } else if (role == 'admin') {
        page = KelolaKrsPage(profile: profile);
      } else if (role == 'mudir') {
        page = const MonitoringAkademikPage();
      }
    case 'surat':
      if (role == 'mahasantri') {
        page = SuratMahasantriPage(profile: profile);
      } else if (role == 'admin') {
        page = SuratAdminPage(profile: profile);
      } else if (role == 'mudir') {
        page = SuratMudirPage(profile: profile);
      }
    default:
      return false;
  }

  if (page == null) return false;

  final navigator = Navigator.of(context);
  navigator.popUntil((route) => route.isFirst);
  navigator
      .push<void>(MaterialPageRoute<void>(builder: (_) => page!))
      .then((_) {
    if (context.mounted) onReturn?.call();
  });
  return true;
}
