import 'dosen_models.dart';

class AdminKrsDetailItem {
  const AdminKrsDetailItem({
    required this.kelasId,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.namaKelas,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
  });

  final String kelasId;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final String namaKelas;
  final String hari;
  final String jamMulai;
  final String jamSelesai;

  String get jadwalText =>
      '${formatHariLabel(hari)}, ${formatJamSingkat(jamMulai)}–${formatJamSingkat(jamSelesai)}';
}

class AdminKrsItem {
  const AdminKrsItem({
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
    this.disetujuiOlehNama,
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
  final String? disetujuiOlehNama;
  final String? disetujuiAt;
  final List<AdminKrsDetailItem> details;

  int get totalSks => details.fold<int>(0, (sum, d) => sum + d.sks);
}

class KelasMonitoringItem {
  const KelasMonitoringItem({
    required this.id,
    required this.tahunAkademikId,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.namaKelas,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.kuota,
    required this.jumlahPeserta,
    required this.jumlahPertemuan,
    required this.totalHadir,
    required this.totalPresensi,
    this.ruangan,
    this.dosenNama,
  });

  final String id;
  final String tahunAkademikId;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final String namaKelas;
  final String hari;
  final String jamMulai;
  final String jamSelesai;
  final String? ruangan;
  final String? dosenNama;
  final int kuota;
  final int jumlahPeserta;
  final int jumlahPertemuan;
  final int totalHadir;
  final int totalPresensi;

  double? get persenHadir =>
      totalPresensi == 0 ? null : (totalHadir * 100.0 / totalPresensi);

  String get jadwalText =>
      '${formatHariLabel(hari)}, ${formatJamSingkat(jamMulai)}–${formatJamSingkat(jamSelesai)}';
}

class MonitoringAkademikData {
  const MonitoringAkademikData({
    required this.totalMahasantri,
    required this.mhsAktif,
    required this.mhsCuti,
    required this.mhsNonaktif,
    required this.mhsLulus,
    required this.mhsKeluar,
    required this.totalDosen,
    required this.totalMataKuliah,
    required this.krsDraft,
    required this.krsDiajukan,
    required this.krsDisetujui,
    required this.krsDitolak,
    required this.totalPertemuan,
    required this.hadirCount,
    required this.izinCount,
    required this.sakitCount,
    required this.alphaCount,
    required this.kelasList,
  });

  final int totalMahasantri;
  final int mhsAktif;
  final int mhsCuti;
  final int mhsNonaktif;
  final int mhsLulus;
  final int mhsKeluar;
  final int totalDosen;
  final int totalMataKuliah;

  final int krsDraft;
  final int krsDiajukan;
  final int krsDisetujui;
  final int krsDitolak;

  final int totalPertemuan;
  final int hadirCount;
  final int izinCount;
  final int sakitCount;
  final int alphaCount;

  final List<KelasMonitoringItem> kelasList;

  int get totalKrs => krsDraft + krsDiajukan + krsDisetujui + krsDitolak;
  int get totalPresensi => hadirCount + izinCount + sakitCount + alphaCount;
  double? get persenHadir =>
      totalPresensi == 0 ? null : (hadirCount * 100.0 / totalPresensi);
}

class NilaiPesertaLaporan {
  const NilaiPesertaLaporan({
    required this.namaLengkap,
    required this.nim,
    required this.sudahDinilai,
    required this.isPublished,
    this.nilaiKehadiran,
    this.nilaiTugas,
    this.nilaiUts,
    this.nilaiUas,
    this.nilaiAkhir,
    this.nilaiHuruf,
    this.bobot,
  });

  final String namaLengkap;
  final String nim;
  final bool sudahDinilai;
  final bool isPublished;
  final double? nilaiKehadiran;
  final double? nilaiTugas;
  final double? nilaiUts;
  final double? nilaiUas;
  final double? nilaiAkhir;
  final String? nilaiHuruf;
  final double? bobot;
}

class KelasLaporanNilai {
  const KelasLaporanNilai({
    required this.kelasId,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.namaKelas,
    required this.dosenNama,
    required this.peserta,
  });

  final String kelasId;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final String namaKelas;
  final String dosenNama;
  final List<NilaiPesertaLaporan> peserta;

  int get totalPeserta => peserta.length;
  int get jumlahDinilai => peserta.where((p) => p.sudahDinilai).length;
  int get jumlahPublik =>
      peserta.where((p) => p.sudahDinilai && p.isPublished).length;
  int get jumlahDraft => jumlahDinilai - jumlahPublik;

  double? get rataRataAkhir {
    final vals = peserta
        .where((p) => p.nilaiAkhir != null)
        .map((p) => p.nilaiAkhir!)
        .toList();
    if (vals.isEmpty) return null;
    final sum = vals.fold<double>(0, (s, v) => s + v);
    return sum / vals.length;
  }
}

class LaporanNilaiData {
  const LaporanNilaiData({
    required this.kelasList,
    required this.distribusiHuruf,
  });

  final List<KelasLaporanNilai> kelasList;
  final Map<String, int> distribusiHuruf;

  int get totalPeserta =>
      kelasList.fold<int>(0, (s, k) => s + k.totalPeserta);
  int get totalDinilai =>
      kelasList.fold<int>(0, (s, k) => s + k.jumlahDinilai);
  int get totalPublik =>
      kelasList.fold<int>(0, (s, k) => s + k.jumlahPublik);
  int get totalDraft =>
      kelasList.fold<int>(0, (s, k) => s + k.jumlahDraft);

  double? get rataRataSemua {
    final vals = <double>[];
    for (final k in kelasList) {
      for (final p in k.peserta) {
        if (p.nilaiAkhir != null) vals.add(p.nilaiAkhir!);
      }
    }
    if (vals.isEmpty) return null;
    final sum = vals.fold<double>(0, (s, v) => s + v);
    return sum / vals.length;
  }
}
