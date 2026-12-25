double _toDbl(dynamic v) => v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;
double? _toDblN(dynamic v) => v == null ? null : _toDbl(v);
int _toInt(dynamic v) => v is int ? v : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

class KhsRekapItem {
  const KhsRekapItem({
    required this.tahunAkademikId,
    required this.tahunAkademik,
    required this.semesterKe,
    required this.totalSks,
    required this.totalMutu,
    required this.ips,
  });

  final String tahunAkademikId;
  final String tahunAkademik;
  final int semesterKe;
  final int totalSks;
  final double totalMutu;
  final double ips;

  factory KhsRekapItem.fromMap(Map<String, dynamic> m) => KhsRekapItem(
        tahunAkademikId: m['tahun_akademik_id']?.toString() ?? '',
        tahunAkademik: m['tahun_akademik']?.toString() ?? '-',
        semesterKe: _toInt(m['semester_ke']),
        totalSks: _toInt(m['total_sks']),
        totalMutu: _toDbl(m['total_mutu']),
        ips: _toDbl(m['ips']),
      );
}

class KhsDetailItem {
  const KhsDetailItem({
    required this.tahunAkademikId,
    required this.semesterKe,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.nilaiAkhir,
    required this.nilaiHuruf,
    required this.bobot,
    required this.mutu,
    this.kehadiran,
    this.tugas,
    this.uts,
    this.uas,
  });

  final String tahunAkademikId;
  final int semesterKe;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final double nilaiAkhir;
  final String nilaiHuruf;
  final double bobot;
  final double mutu;
  final double? kehadiran;
  final double? tugas;
  final double? uts;
  final double? uas;

  factory KhsDetailItem.fromMap(Map<String, dynamic> m) => KhsDetailItem(
        tahunAkademikId: m['tahun_akademik_id']?.toString() ?? '',
        semesterKe: _toInt(m['semester_ke']),
        kodeMk: m['kode_mk']?.toString() ?? '-',
        namaMk: m['nama_mk']?.toString() ?? '-',
        sks: _toInt(m['sks']),
        nilaiAkhir: _toDbl(m['nilai_akhir']),
        nilaiHuruf: m['nilai_huruf']?.toString() ?? '-',
        bobot: _toDbl(m['bobot']),
        mutu: _toDbl(m['mutu']),
        kehadiran: _toDblN(m['nilai_kehadiran']),
        tugas: _toDblN(m['nilai_tugas']),
        uts: _toDblN(m['nilai_uts']),
        uas: _toDblN(m['nilai_uas']),
      );
}

class TranskripIpkItem {
  const TranskripIpkItem({
    required this.jumlahMk,
    required this.totalSksTempuh,
    required this.totalSksLulus,
    required this.totalMutu,
    required this.ipk,
  });

  final int jumlahMk;
  final int totalSksTempuh;
  final int totalSksLulus;
  final double totalMutu;
  final double ipk;

  factory TranskripIpkItem.fromMap(Map<String, dynamic> m) => TranskripIpkItem(
        jumlahMk: _toInt(m['jumlah_mk']),
        totalSksTempuh: _toInt(m['total_sks_tempuh']),
        totalSksLulus: _toInt(m['total_sks_lulus']),
        totalMutu: _toDbl(m['total_mutu']),
        ipk: _toDbl(m['ipk']),
      );
}
