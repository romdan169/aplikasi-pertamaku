String formatHariLabel(String? hari) {
  switch ((hari ?? '').toLowerCase()) {
    case 'senin':
      return 'Senin';
    case 'selasa':
      return 'Selasa';
    case 'rabu':
      return 'Rabu';
    case 'kamis':
      return 'Kamis';
    case 'jumat':
      return 'Jumat';
    case 'sabtu':
      return 'Sabtu';
    case 'ahad':
      return 'Ahad';
    default:
      return (hari == null || hari.isEmpty) ? '-' : hari;
  }
}

int hariOrder(String? hari) {
  const order = {
    'senin': 1,
    'selasa': 2,
    'rabu': 3,
    'kamis': 4,
    'jumat': 5,
    'sabtu': 6,
    'ahad': 7,
  };
  return order[(hari ?? '').toLowerCase()] ?? 9;
}

String formatJamSingkat(String? jam) {
  if (jam == null || jam.isEmpty) return '-';
  final parts = jam.split(':');
  return parts.length >= 2 ? '${parts[0]}:${parts[1]}' : jam;
}

double? toNullableDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

class KelasMengajarItem {
  const KelasMengajarItem({
    required this.id,
    required this.tahunAkademikId,
    required this.tahunAkademikNama,
    required this.mataKuliahId,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.semesterPaket,
    required this.namaKelas,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.kuota,
    this.ruangan,
    this.jumlahPeserta = 0,
    this.jumlahPertemuan = 0,
  });

  final String id;
  final String tahunAkademikId;
  final String tahunAkademikNama;
  final String mataKuliahId;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final int semesterPaket;
  final String namaKelas;
  final String hari;
  final String jamMulai;
  final String jamSelesai;
  final String? ruangan;
  final int kuota;
  final int jumlahPeserta;
  final int jumlahPertemuan;

  String get jadwalText =>
      '${formatHariLabel(hari)}, ${formatJamSingkat(jamMulai)}–${formatJamSingkat(jamSelesai)}';

  String get labelRingkas => '$namaMk (Kelas $namaKelas)';

  factory KelasMengajarItem.fromMap(
    Map<String, dynamic> m, {
    int jumlahPeserta = 0,
    int jumlahPertemuan = 0,
  }) {
    final mk = m['mata_kuliah'] is Map<String, dynamic>
        ? m['mata_kuliah'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final ta = m['tahun_akademik'] is Map<String, dynamic>
        ? m['tahun_akademik'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return KelasMengajarItem(
      id: m['id']?.toString() ?? '',
      tahunAkademikId: m['tahun_akademik_id']?.toString() ?? '',
      tahunAkademikNama: ta['nama']?.toString() ?? '-',
      mataKuliahId: m['mata_kuliah_id']?.toString() ?? '',
      kodeMk: mk['kode_mk']?.toString() ?? '-',
      namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
      sks: (mk['sks'] as num?)?.toInt() ?? 0,
      semesterPaket: (mk['semester_paket'] as num?)?.toInt() ?? 0,
      namaKelas: m['nama_kelas']?.toString() ?? 'A',
      hari: m['hari']?.toString() ?? '',
      jamMulai: m['jam_mulai']?.toString() ?? '',
      jamSelesai: m['jam_selesai']?.toString() ?? '',
      ruangan: m['ruangan']?.toString(),
      kuota: (m['kuota'] as num?)?.toInt() ?? 40,
      jumlahPeserta: jumlahPeserta,
      jumlahPertemuan: jumlahPertemuan,
    );
  }
}

class PesertaKelasItem {
  const PesertaKelasItem({
    required this.krsDetailId,
    required this.mahasantriId,
    required this.namaLengkap,
    required this.nim,
    required this.semesterAktif,
  });

  final String krsDetailId;
  final String mahasantriId;
  final String namaLengkap;
  final String nim;
  final int semesterAktif;
}

class PertemuanItem {
  const PertemuanItem({
    required this.id,
    required this.kelasId,
    required this.pertemuanKe,
    required this.tanggal,
    this.materi,
    this.catatanDosen,
    this.jumlahHadir = 0,
    this.jumlahIzin = 0,
    this.jumlahSakit = 0,
    this.jumlahAlpha = 0,
  });

  final String id;
  final String kelasId;
  final int pertemuanKe;
  final String tanggal;
  final String? materi;
  final String? catatanDosen;
  final int jumlahHadir;
  final int jumlahIzin;
  final int jumlahSakit;
  final int jumlahAlpha;

  int get totalTercatat =>
      jumlahHadir + jumlahIzin + jumlahSakit + jumlahAlpha;

  factory PertemuanItem.fromMap(
    Map<String, dynamic> m, {
    int hadir = 0,
    int izin = 0,
    int sakit = 0,
    int alpha = 0,
  }) {
    return PertemuanItem(
      id: m['id']?.toString() ?? '',
      kelasId: m['kelas_id']?.toString() ?? '',
      pertemuanKe: (m['pertemuan_ke'] as num?)?.toInt() ?? 1,
      tanggal: m['tanggal']?.toString() ?? '',
      materi: m['materi']?.toString(),
      catatanDosen: m['catatan_dosen']?.toString(),
      jumlahHadir: hadir,
      jumlahIzin: izin,
      jumlahSakit: sakit,
      jumlahAlpha: alpha,
    );
  }
}

class PresensiInputRow {
  PresensiInputRow({
    required this.mahasantriId,
    required this.namaLengkap,
    required this.nim,
    this.status = 'hadir',
    this.keterangan = '',
  });

  final String mahasantriId;
  final String namaLengkap;
  final String nim;
  String status;
  String keterangan;
}

class NilaiPesertaItem {
  const NilaiPesertaItem({
    required this.krsDetailId,
    required this.mahasantriId,
    required this.namaLengkap,
    required this.nim,
    this.nilaiId,
    this.nilaiKehadiran,
    this.nilaiTugas,
    this.nilaiUts,
    this.nilaiUas,
    this.nilaiAkhir,
    this.nilaiHuruf,
    this.bobot,
    this.isPublished = false,
    this.persenKehadiran,
  });

  final String krsDetailId;
  final String mahasantriId;
  final String namaLengkap;
  final String nim;
  final String? nilaiId;
  final double? nilaiKehadiran;
  final double? nilaiTugas;
  final double? nilaiUts;
  final double? nilaiUas;
  final double? nilaiAkhir;
  final String? nilaiHuruf;
  final double? bobot;
  final bool isPublished;
  final double? persenKehadiran;

  bool get sudahDinilai => nilaiAkhir != null || nilaiHuruf != null;

  static double hitungNilaiAkhir(double h, double t, double uts, double uas) {
    return (h * 0.10) + (t * 0.20) + (uts * 0.30) + (uas * 0.40);
  }

  static String konversiHuruf(double n) {
    if (n >= 85) return 'A';
    if (n >= 80) return 'A-';
    if (n >= 75) return 'B+';
    if (n >= 70) return 'B';
    if (n >= 65) return 'B-';
    if (n >= 60) return 'C+';
    if (n >= 55) return 'C';
    if (n >= 40) return 'D';
    return 'E';
  }

  static double konversiBobot(double n) {
    if (n >= 85) return 4.00;
    if (n >= 80) return 3.70;
    if (n >= 75) return 3.30;
    if (n >= 70) return 3.00;
    if (n >= 65) return 2.70;
    if (n >= 60) return 2.30;
    if (n >= 55) return 2.00;
    if (n >= 40) return 1.00;
    return 0.00;
  }
}

class KrsValidasiDetailItem {
  const KrsValidasiDetailItem({
    required this.id,
    required this.kelasId,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.namaKelas,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
  });

  final String id;
  final String kelasId;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final String namaKelas;
  final String hari;
  final String jamMulai;
  final String jamSelesai;

  factory KrsValidasiDetailItem.fromMap(Map<String, dynamic> m) {
    final kj = m['kelas_jadwal'] is Map<String, dynamic>
        ? m['kelas_jadwal'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final mk = kj['mata_kuliah'] is Map<String, dynamic>
        ? kj['mata_kuliah'] as Map<String, dynamic>
        : const <String, dynamic>{};
    return KrsValidasiDetailItem(
      id: m['id']?.toString() ?? '',
      kelasId: m['kelas_id']?.toString() ?? '',
      kodeMk: mk['kode_mk']?.toString() ?? '-',
      namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
      sks: (mk['sks'] as num?)?.toInt() ?? 0,
      namaKelas: kj['nama_kelas']?.toString() ?? 'A',
      hari: kj['hari']?.toString() ?? '',
      jamMulai: kj['jam_mulai']?.toString() ?? '',
      jamSelesai: kj['jam_selesai']?.toString() ?? '',
    );
  }
}

class KrsValidasiItem {
  const KrsValidasiItem({
    required this.id,
    required this.mahasantriId,
    required this.mahasantriNama,
    required this.nim,
    required this.tahunAkademikId,
    required this.tahunAkademikNama,
    required this.semesterKe,
    required this.status,
    required this.details,
    this.catatanPembimbing,
    this.diajukanAt,
    this.disetujuiAt,
  });

  final String id;
  final String mahasantriId;
  final String mahasantriNama;
  final String nim;
  final String tahunAkademikId;
  final String tahunAkademikNama;
  final int semesterKe;
  final String status;
  final String? catatanPembimbing;
  final String? diajukanAt;
  final String? disetujuiAt;
  final List<KrsValidasiDetailItem> details;

  int get totalSks => details.fold<int>(0, (sum, d) => sum + d.sks);
}
