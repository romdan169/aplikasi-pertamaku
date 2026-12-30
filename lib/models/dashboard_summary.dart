import 'pengumuman_item.dart';

class DosenJadwalPreviewItem {
  const DosenJadwalPreviewItem({
    required this.id,
    required this.kodeMk,
    required this.namaMk,
    required this.namaKelas,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    this.ruangan,
  });

  final String id;
  final String kodeMk;
  final String namaMk;
  final String namaKelas;
  final String hari;
  final String jamMulai;
  final String jamSelesai;
  final String? ruangan;

  String get jamRentang => '$jamMulai - $jamSelesai';

  String get hariLabel {
    const labels = {
      'senin': 'Senin',
      'selasa': 'Selasa',
      'rabu': 'Rabu',
      'kamis': 'Kamis',
      'jumat': 'Jumat',
      'sabtu': 'Sabtu',
      'ahad': 'Ahad',
    };
    return labels[hari] ?? hari;
  }

  int get hariOrder {
    const order = {
      'senin': 1,
      'selasa': 2,
      'rabu': 3,
      'kamis': 4,
      'jumat': 5,
      'sabtu': 6,
      'ahad': 7,
    };
    return order[hari] ?? 9;
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.tahunAkademikNama,
    required this.highlightLabel,
    required this.highlightValue,
    required this.highlightSubtitle,
    required this.pengumuman,
    this.ipk = 0,
    this.sksLulus = 0,
    this.krsStatus,
    this.krsJumlahMk = 0,
    this.krsTotalSks = 0,
    this.totalTagihan = 0,
    this.sudahDibayar = 0,
    this.sisaTagihan = 0,
    this.jumlahTagihanBelumLunas = 0,
    this.pembayaranMenunggu = 0,
    this.nominalMenunggu = 0,
    this.suratMenunggu = 0,
    this.totalMahasantriAktif = 0,
    this.totalKelasAktif = 0,
    this.dosenJadwal = const [],
    this.isDosenJadwalHariIni = false,
    this.dosenTotalKelas = 0,
  });

  final String tahunAkademikNama;
  final String highlightLabel;
  final String highlightValue;
  final String highlightSubtitle;
  final List<PengumumanItem> pengumuman;

  // Mahasantri
  final double ipk;
  final int sksLulus;
  final String? krsStatus;
  final int krsJumlahMk;
  final int krsTotalSks;

  // Keuangan (Mahasantri, Bendahara, Admin, Mudir)
  final double totalTagihan;
  final double sudahDibayar;
  final double sisaTagihan;
  final int jumlahTagihanBelumLunas;

  // Bendahara, Admin, Mudir
  final int pembayaranMenunggu;
  final double nominalMenunggu;
  final int suratMenunggu;
  final int totalMahasantriAktif;
  final int totalKelasAktif;

  // Dosen
  final List<DosenJadwalPreviewItem> dosenJadwal;
  final bool isDosenJadwalHariIni;
  final int dosenTotalKelas;
}
