const List<String> kPengumumanKategori = [
  'umum',
  'akademik',
  'keuangan',
  'kemahasiswaan',
  'penting',
];

const List<String> kSemuaRoleSanad = [
  'mahasantri',
  'dosen',
  'bendahara',
  'admin',
  'mudir',
];

class PengumumanItem {
  const PengumumanItem({
    required this.id,
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.targetRoles,
    required this.isPinned,
    required this.isPublished,
    required this.createdAt,
    this.lampiranUrl,
    this.dibuatOleh,
    this.namaPembuat,
    this.publishedAt,
  });

  final String id;
  final String judul;
  final String isi;
  final String kategori;
  final List<String> targetRoles;
  final String? lampiranUrl;
  final bool isPinned;
  final bool isPublished;
  final String? dibuatOleh;
  final String? namaPembuat;
  final String? publishedAt;
  final String createdAt;

  String get tanggalTampil =>
      (publishedAt != null && publishedAt!.isNotEmpty)
          ? publishedAt!
          : createdAt;

  static String kategoriLabel(String k) {
    switch (k) {
      case 'akademik':
        return 'Akademik';
      case 'keuangan':
        return 'Keuangan';
      case 'kemahasiswaan':
        return 'Kemahasiswaan';
      case 'penting':
        return 'Penting';
      default:
        return 'Umum';
    }
  }

  static String roleLabel(String r) {
    switch (r) {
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

  factory PengumumanItem.fromMap(
    Map<String, dynamic> m, {
    Map<String, String> authorNames = const {},
  }) {
    final rawRoles = m['target_roles'];
    final roles = rawRoles is List
        ? rawRoles
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final authorId = m['dibuat_oleh']?.toString();
    return PengumumanItem(
      id: m['id']?.toString() ?? '',
      judul: m['judul']?.toString() ?? 'Pengumuman',
      isi: m['isi']?.toString() ?? '',
      kategori: m['kategori']?.toString() ?? 'umum',
      targetRoles: roles,
      lampiranUrl: m['lampiran_url']?.toString(),
      isPinned: m['is_pinned'] == true,
      isPublished: m['is_published'] != false,
      dibuatOleh: (authorId == null || authorId.isEmpty) ? null : authorId,
      namaPembuat:
          (authorId != null && authorId.isNotEmpty) ? authorNames[authorId] : null,
      publishedAt: m['published_at']?.toString(),
      createdAt: m['created_at']?.toString() ?? '',
    );
  }
}
