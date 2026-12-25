class TahunAkademikDetailItem {
  const TahunAkademikDetailItem({
    required this.id,
    required this.kode,
    required this.nama,
    required this.tahunMulai,
    required this.semester,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.isAktif,
    this.krsMulai,
    this.krsSelesai,
  });

  final String id;
  final String kode;
  final String nama;
  final int tahunMulai;
  final String semester;
  final String tanggalMulai;
  final String tanggalSelesai;
  final String? krsMulai;
  final String? krsSelesai;
  final bool isAktif;

  String get semesterLabel => semester == 'genap' ? 'Genap' : 'Ganjil';

  bool get hasKrsRange =>
      (krsMulai ?? '').trim().isNotEmpty && (krsSelesai ?? '').trim().isNotEmpty;

  factory TahunAkademikDetailItem.fromMap(Map<String, dynamic> m) {
    String? optStr(dynamic v) {
      final s = v?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    final rawTahun = m['tahun_mulai'];
    final tahun = rawTahun is num
        ? rawTahun.toInt()
        : (int.tryParse(rawTahun?.toString() ?? '') ?? DateTime.now().year);

    return TahunAkademikDetailItem(
      id: m['id']?.toString() ?? '',
      kode: m['kode']?.toString() ?? '',
      nama: m['nama']?.toString() ?? 'Tahun Akademik',
      tahunMulai: tahun,
      semester: m['semester']?.toString() == 'genap' ? 'genap' : 'ganjil',
      tanggalMulai: m['tanggal_mulai']?.toString() ?? '',
      tanggalSelesai: m['tanggal_selesai']?.toString() ?? '',
      krsMulai: optStr(m['krs_mulai']),
      krsSelesai: optStr(m['krs_selesai']),
      isAktif: m['is_aktif'] == true,
    );
  }
}
