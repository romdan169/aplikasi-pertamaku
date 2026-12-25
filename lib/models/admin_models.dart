import 'dosen_models.dart';

class TakhassusItem {
  const TakhassusItem({
    required this.id,
    required this.kode,
    required this.nama,
    this.deskripsi,
  });

  final String id;
  final String kode;
  final String nama;
  final String? deskripsi;

  factory TakhassusItem.fromMap(Map<String, dynamic> m) => TakhassusItem(
        id: m['id']?.toString() ?? '',
        kode: m['kode']?.toString() ?? '-',
        nama: m['nama']?.toString() ?? 'Takhassus',
        deskripsi: m['deskripsi']?.toString(),
      );
}

class TahunAkademikItem {
  const TahunAkademikItem({
    required this.id,
    required this.kode,
    required this.nama,
    required this.semester,
    required this.tahunMulai,
    required this.isAktif,
  });

  final String id;
  final String kode;
  final String nama;
  final String semester;
  final int tahunMulai;
  final bool isAktif;

  factory TahunAkademikItem.fromMap(Map<String, dynamic> m) =>
      TahunAkademikItem(
        id: m['id']?.toString() ?? '',
        kode: m['kode']?.toString() ?? '-',
        nama: m['nama']?.toString() ?? 'Tahun Akademik',
        semester: m['semester']?.toString() ?? 'ganjil',
        tahunMulai: (m['tahun_mulai'] as num?)?.toInt() ?? 0,
        isAktif: m['is_aktif'] == true,
      );
}

class DosenOption {
  const DosenOption({
    required this.id,
    required this.namaLengkap,
    this.nidn,
    this.gelarDepan,
    this.gelarBelakang,
  });

  final String id;
  final String namaLengkap;
  final String? nidn;
  final String? gelarDepan;
  final String? gelarBelakang;

  String get namaGelar {
    final d = (gelarDepan ?? '').trim();
    final b = (gelarBelakang ?? '').trim();
    final depan = d.isEmpty ? '' : '$d ';
    final belakang = b.isEmpty ? '' : ', $b';
    return '$depan$namaLengkap$belakang';
  }
}

class AdminUserItem {
  const AdminUserItem({
    required this.id,
    required this.namaLengkap,
    required this.role,
    required this.isActive,
    this.email,
    this.noHp,
    this.jenisKelamin,
    this.tempatLahir,
    this.tanggalLahir,
    this.alamat,
    this.fotoUrl,
    this.hasMahasantriProfile = false,
    this.nim,
    this.mahasantriTakhassusId,
    this.mahasantriTakhassusNama,
    this.angkatan,
    this.semesterAktif,
    this.statusMahasantri,
    this.dosenWaliId,
    this.namaWali,
    this.noHpWali,
    this.hasDosenProfile = false,
    this.nidn,
    this.gelarDepan,
    this.gelarBelakang,
    this.jabatanAkademik,
    this.bidangKeahlian,
    this.dosenTakhassusId,
    this.dosenTakhassusNama,
  });

  final String id;
  final String namaLengkap;
  final String? email;
  final String role;
  final bool isActive;
  final String? noHp;
  final String? jenisKelamin;
  final String? tempatLahir;
  final String? tanggalLahir;
  final String? alamat;
  final String? fotoUrl;

  final bool hasMahasantriProfile;
  final String? nim;
  final String? mahasantriTakhassusId;
  final String? mahasantriTakhassusNama;
  final int? angkatan;
  final int? semesterAktif;
  final String? statusMahasantri;
  final String? dosenWaliId;
  final String? namaWali;
  final String? noHpWali;

  final bool hasDosenProfile;
  final String? nidn;
  final String? gelarDepan;
  final String? gelarBelakang;
  final String? jabatanAkademik;
  final String? bidangKeahlian;
  final String? dosenTakhassusId;
  final String? dosenTakhassusNama;

  String get identifierText {
    if (role == 'mahasantri' && (nim ?? '').isNotEmpty) return 'NIM: $nim';
    if (role == 'dosen' && (nidn ?? '').isNotEmpty) return 'NIDN: $nidn';
    return (email ?? '').isNotEmpty ? email! : '-';
  }

  static String roleLabel(String role) {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'dosen':
        return 'Dosen';
      case 'bendahara':
        return 'Bendahara';
      case 'mudir':
        return 'Mudir';
      default:
        return 'Mahasantri';
    }
  }

  static String statusMahasantriLabel(String? st) {
    switch (st) {
      case 'cuti':
        return 'Cuti';
      case 'nonaktif':
        return 'Nonaktif';
      case 'lulus':
        return 'Lulus';
      case 'keluar':
        return 'Keluar';
      default:
        return 'Aktif';
    }
  }
}

class MataKuliahItem {
  const MataKuliahItem({
    required this.id,
    required this.takhassusId,
    required this.takhassusNama,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.semesterPaket,
    required this.isWajib,
    this.kitabRujukan,
    this.deskripsi,
  });

  final String id;
  final String takhassusId;
  final String takhassusNama;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final int semesterPaket;
  final bool isWajib;
  final String? kitabRujukan;
  final String? deskripsi;

  factory MataKuliahItem.fromMap(Map<String, dynamic> m) {
    final tk = m['takhassus'] is Map<String, dynamic>
        ? m['takhassus'] as Map<String, dynamic>
        : null;
    return MataKuliahItem(
      id: m['id']?.toString() ?? '',
      takhassusId: m['takhassus_id']?.toString() ?? '',
      takhassusNama: tk?['nama']?.toString() ?? '-',
      kodeMk: m['kode_mk']?.toString() ?? '-',
      namaMk: m['nama_mk']?.toString() ?? 'Mata Kuliah',
      sks: (m['sks'] as num?)?.toInt() ?? 2,
      semesterPaket: (m['semester_paket'] as num?)?.toInt() ?? 1,
      isWajib: m['is_wajib'] != false,
      kitabRujukan: m['kitab_rujukan']?.toString(),
      deskripsi: m['deskripsi']?.toString(),
    );
  }
}

class KelasJadwalAdminItem {
  const KelasJadwalAdminItem({
    required this.id,
    required this.tahunAkademikId,
    required this.tahunAkademikNama,
    required this.mataKuliahId,
    required this.kodeMk,
    required this.namaMk,
    required this.sks,
    required this.namaKelas,
    required this.hari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.kuota,
    this.dosenId,
    this.dosenNama,
    this.ruangan,
    this.jumlahPeserta = 0,
  });

  final String id;
  final String tahunAkademikId;
  final String tahunAkademikNama;
  final String mataKuliahId;
  final String kodeMk;
  final String namaMk;
  final int sks;
  final String? dosenId;
  final String? dosenNama;
  final String namaKelas;
  final String hari;
  final String jamMulai;
  final String jamSelesai;
  final String? ruangan;
  final int kuota;
  final int jumlahPeserta;

  String get jadwalText =>
      '${formatHariLabel(hari)}, ${formatJamSingkat(jamMulai)}–${formatJamSingkat(jamSelesai)}';

  factory KelasJadwalAdminItem.fromMap(
    Map<String, dynamic> m, {
    Map<String, String> dosenNames = const {},
    int jumlahPeserta = 0,
  }) {
    final mk = m['mata_kuliah'] is Map<String, dynamic>
        ? m['mata_kuliah'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final ta = m['tahun_akademik'] is Map<String, dynamic>
        ? m['tahun_akademik'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final dId = m['dosen_id']?.toString();
    return KelasJadwalAdminItem(
      id: m['id']?.toString() ?? '',
      tahunAkademikId: m['tahun_akademik_id']?.toString() ?? '',
      tahunAkademikNama: ta['nama']?.toString() ?? '-',
      mataKuliahId: m['mata_kuliah_id']?.toString() ?? '',
      kodeMk: mk['kode_mk']?.toString() ?? '-',
      namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
      sks: (mk['sks'] as num?)?.toInt() ?? 0,
      dosenId: (dId == null || dId.isEmpty) ? null : dId,
      dosenNama: (dId != null && dId.isNotEmpty) ? dosenNames[dId] : null,
      namaKelas: m['nama_kelas']?.toString() ?? 'A',
      hari: m['hari']?.toString() ?? 'senin',
      jamMulai: m['jam_mulai']?.toString() ?? '08:00:00',
      jamSelesai: m['jam_selesai']?.toString() ?? '09:40:00',
      ruangan: m['ruangan']?.toString(),
      kuota: (m['kuota'] as num?)?.toInt() ?? 40,
      jumlahPeserta: jumlahPeserta,
    );
  }
}
