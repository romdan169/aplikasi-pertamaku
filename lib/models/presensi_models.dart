import 'kelas_jadwal_item.dart';

class PertemuanPresensiItem {
  const PertemuanPresensiItem({
    required this.id,
    required this.pertemuanKe,
    required this.tanggal,
    this.materi,
    this.status,
    this.keterangan,
  });

  final String id;
  final int pertemuanKe;
  final String tanggal;
  final String? materi;
  final String? status;
  final String? keterangan;

  String get tanggalLabel {
    final dt = DateTime.tryParse(tanggal);
    if (dt == null) return tanggal;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

class PresensiKelasItem {
  const PresensiKelasItem({required this.kelas, required this.pertemuan});

  final KelasJadwalItem kelas;
  final List<PertemuanPresensiItem> pertemuan;

  int countByStatus(String st) => pertemuan.where((p) => p.status == st).length;
  int get hadir => countByStatus('hadir');
  int get izin => countByStatus('izin');
  int get sakit => countByStatus('sakit');
  int get alpha => countByStatus('alpha');
  int get tercatat => pertemuan.where((p) => p.status != null).length;

  double get persentaseHadir => tercatat == 0 ? 0 : (hadir / tercatat) * 100;
}
