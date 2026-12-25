import '../core/constants/app_roles.dart';

class UserProfile {
  const UserProfile({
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
    this.nim,
    this.angkatan,
    this.semesterAktif,
    this.statusMahasantri,
    this.takhassusNama,
    this.nidn,
    this.gelarDepan,
    this.gelarBelakang,
    this.jabatanAkademik,
  });

  final String id;
  final String namaLengkap;
  final AppRole role;
  final bool isActive;
  final String? email;
  final String? noHp;
  final String? jenisKelamin;
  final String? tempatLahir;
  final String? tanggalLahir;
  final String? alamat;
  final String? fotoUrl;
  final String? nim;
  final int? angkatan;
  final int? semesterAktif;
  final String? statusMahasantri;
  final String? takhassusNama;
  final String? nidn;
  final String? gelarDepan;
  final String? gelarBelakang;
  final String? jabatanAkademik;

  String get displayId {
    if (nim != null && nim!.isNotEmpty) return 'NIM: $nim';
    if (nidn != null && nidn!.isNotEmpty) return 'NIDN: $nidn';
    return email ?? '-';
  }

  String get initials {
    final parts = namaLengkap
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  factory UserProfile.fromMaps({
    required Map<String, dynamic> profile,
    Map<String, dynamic>? mahasantri,
    Map<String, dynamic>? dosen,
  }) {
    String? takhassus;
    final rawMhsTakhassus = mahasantri?['takhassus'];
    final rawDosenTakhassus = dosen?['takhassus'];
    if (rawMhsTakhassus is Map<String, dynamic>) {
      takhassus = rawMhsTakhassus['nama']?.toString();
    } else if (rawDosenTakhassus is Map<String, dynamic>) {
      takhassus = rawDosenTakhassus['nama']?.toString();
    }

    int? parseInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '');
    }

    return UserProfile(
      id: profile['id']?.toString() ?? '',
      namaLengkap: profile['nama_lengkap']?.toString() ?? 'Pengguna SANAD',
      role: AppRole.fromDb(profile['role']?.toString()),
      isActive: profile['is_active'] != false,
      email: profile['email']?.toString(),
      noHp: profile['no_hp']?.toString(),
      jenisKelamin: profile['jenis_kelamin']?.toString(),
      tempatLahir: profile['tempat_lahir']?.toString(),
      tanggalLahir: profile['tanggal_lahir']?.toString(),
      alamat: profile['alamat']?.toString(),
      fotoUrl: profile['foto_url']?.toString(),
      nim: mahasantri?['nim']?.toString(),
      angkatan: parseInt(mahasantri?['angkatan']),
      semesterAktif: parseInt(mahasantri?['semester_aktif']),
      statusMahasantri: mahasantri?['status']?.toString(),
      takhassusNama: takhassus,
      nidn: dosen?['nidn']?.toString(),
      gelarDepan: dosen?['gelar_depan']?.toString(),
      gelarBelakang: dosen?['gelar_belakang']?.toString(),
      jabatanAkademik: dosen?['jabatan_akademik']?.toString(),
    );
  }
}
