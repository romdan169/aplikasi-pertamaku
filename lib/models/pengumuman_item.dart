class PengumumanItem {
  const PengumumanItem({
    required this.id,
    required this.judul,
    required this.isi,
    required this.kategori,
    required this.isPinned,
    this.publishedAt,
  });

  final String id;
  final String judul;
  final String isi;
  final String kategori;
  final bool isPinned;
  final DateTime? publishedAt;

  factory PengumumanItem.fromMap(Map<String, dynamic> map) {
    final rawDate = map['published_at']?.toString();
    return PengumumanItem(
      id: map['id']?.toString() ?? '',
      judul: map['judul']?.toString() ?? 'Tanpa Judul',
      isi: map['isi']?.toString() ?? '',
      kategori: map['kategori']?.toString() ?? 'umum',
      isPinned: map['is_pinned'] == true,
      publishedAt: rawDate == null ? null : DateTime.tryParse(rawDate),
    );
  }

  String get formattedDate {
    final date = publishedAt?.toLocal();
    if (date == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
