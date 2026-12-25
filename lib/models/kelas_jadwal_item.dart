class KelasJadwalItem {
  const KelasJadwalItem({
    required this.id,
    required this.tahunAkademikId,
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
    required this.dosenNama,
    this.ruangan,
    this.kitabRujukan,
  });

  final String id;
  final String tahunAkademikId;
  final String mataKuliahId;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final int semesterPaket;
  final String namaKelas;
  final String hari;
  final String jamMulai;
  final String jamSelesai;
  final int kuota;
  final String dosenNama;
  final String? ruangan;
  final String? kitabRujukan;

  String get jamRentang => '$jamMulai - $jamSelesai';

  String get hariLabel {
    const labels = {
      'senin': 'Senin', 'selasa': 'Selasa', 'rabu': 'Rabu',
      'kamis': 'Kamis', 'jumat': 'Jumat', 'sabtu': 'Sabtu', 'ahad': 'Ahad',
    };
    return labels[hari] ?? hari;
  }

  int get hariOrder {
    const order = {'senin': 1, 'selasa': 2, 'rabu': 3, 'kamis': 4, 'jumat': 5, 'sabtu': 6, 'ahad': 7};
    return order[hari] ?? 9;
  }

  factory KelasJadwalItem.fromMap(Map<String, dynamic> map) {
    final mk = map['mata_kuliah'] is Map<String, dynamic>
        ? map['mata_kuliah'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final dosen = map['profiles'] is Map<String, dynamic>
        ? map['profiles'] as Map<String, dynamic>
        : const <String, dynamic>{};
    String shortTime(dynamic raw) {
      final s = raw?.toString() ?? '00:00';
      return s.length >= 5 ? s.substring(0, 5) : s;
    }
    int toInt(dynamic v, [int fb = 0]) =>
        v is int ? v : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? fb);

    return KelasJadwalItem(
      id: map['id']?.toString() ?? '',
      tahunAkademikId: map['tahun_akademik_id']?.toString() ?? '',
      mataKuliahId: map['mata_kuliah_id']?.toString() ?? '',
      kodeMk: mk['kode_mk']?.toString() ?? '-',
      namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
      sks: toInt(mk['sks']),
      semesterPaket: toInt(mk['semester_paket'], 1),
      namaKelas: map['nama_kelas']?.toString() ?? 'A',
      hari: map['hari']?.toString() ?? 'senin',
      jamMulai: shortTime(map['jam_mulai']),
      jamSelesai: shortTime(map['jam_selesai']),
      kuota: toInt(map['kuota'], 40),
      dosenNama: dosen['nama_lengkap']?.toString() ?? 'Belum ditentukan',
      ruangan: map['ruangan']?.toString(),
      kitabRujukan: mk['kitab_rujukan']?.toString(),
    );
  }
}
