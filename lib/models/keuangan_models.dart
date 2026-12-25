double _kDbl(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;

class JenisTagihanItem {
  const JenisTagihanItem({
    required this.id,
    required this.kode,
    required this.nama,
    required this.nominalDefault,
    required this.periode,
    required this.isAktif,
    this.deskripsi,
  });

  final String id;
  final String kode;
  final String nama;
  final double nominalDefault;
  final String periode;
  final bool isAktif;
  final String? deskripsi;

  factory JenisTagihanItem.fromMap(Map<String, dynamic> m) => JenisTagihanItem(
        id: m['id']?.toString() ?? '',
        kode: m['kode']?.toString() ?? '-',
        nama: m['nama']?.toString() ?? '-',
        nominalDefault: _kDbl(m['nominal_default']),
        periode: m['periode']?.toString() ?? 'semester',
        isAktif: m['is_aktif'] != false,
        deskripsi: m['deskripsi']?.toString(),
      );
}

class TagihanItem {
  const TagihanItem({
    required this.id,
    required this.mahasantriId,
    required this.mahasantriNama,
    required this.judul,
    required this.nominal,
    required this.nominalTerbayar,
    required this.status,
    this.tahunAkademikId,
    this.tahunAkademikNama,
    this.jenisTagihanId,
    this.jenisKode,
    this.jenisNama,
    this.jatuhTempo,
    this.catatan,
  });

  final String id;
  final String mahasantriId;
  final String mahasantriNama;
  final String? tahunAkademikId;
  final String? tahunAkademikNama;
  final String? jenisTagihanId;
  final String? jenisKode;
  final String? jenisNama;
  final String judul;
  final double nominal;
  final double nominalTerbayar;
  final String? jatuhTempo;
  final String status;
  final String? catatan;

  double get sisa {
    final diff = nominal - nominalTerbayar;
    return diff <= 0 ? 0 : diff;
  }

  bool get isLunas => status == 'lunas' || status == 'dispensasi';
  bool get canBayar => !isLunas && sisa > 0;
  double get progress =>
      nominal <= 0 ? 0 : (nominalTerbayar / nominal).clamp(0, 1).toDouble();

  factory TagihanItem.fromMap(
    Map<String, dynamic> m, {
    Map<String, String> profileNames = const {},
  }) {
    final jt = m['jenis_tagihan'] is Map<String, dynamic>
        ? m['jenis_tagihan'] as Map<String, dynamic>
        : null;
    final ta = m['tahun_akademik'] is Map<String, dynamic>
        ? m['tahun_akademik'] as Map<String, dynamic>
        : null;
    final mid = m['mahasantri_id']?.toString() ?? '';
    return TagihanItem(
      id: m['id']?.toString() ?? '',
      mahasantriId: mid,
      mahasantriNama: profileNames[mid] ?? 'Mahasantri',
      tahunAkademikId: m['tahun_akademik_id']?.toString(),
      tahunAkademikNama: ta?['nama']?.toString(),
      jenisTagihanId: m['jenis_tagihan_id']?.toString(),
      jenisKode: jt?['kode']?.toString(),
      jenisNama: jt?['nama']?.toString(),
      judul: m['judul']?.toString() ?? 'Tagihan',
      nominal: _kDbl(m['nominal']),
      nominalTerbayar: _kDbl(m['nominal_terbayar']),
      jatuhTempo: m['jatuh_tempo']?.toString(),
      status: m['status']?.toString() ?? 'belum_bayar',
      catatan: m['catatan']?.toString(),
    );
  }
}

class PembayaranItem {
  const PembayaranItem({
    required this.id,
    required this.tagihanId,
    required this.tagihanJudul,
    required this.mahasantriId,
    required this.mahasantriNama,
    required this.nominalBayar,
    required this.tanggalBayar,
    required this.metodePembayaran,
    required this.status,
    this.buktiUrl,
    this.catatanMahasantri,
    this.catatanVerifikasi,
    this.diverifikasiAt,
  });

  final String id;
  final String tagihanId;
  final String tagihanJudul;
  final String mahasantriId;
  final String mahasantriNama;
  final double nominalBayar;
  final String tanggalBayar;
  final String metodePembayaran;
  final String? buktiUrl;
  final String? catatanMahasantri;
  final String status;
  final String? catatanVerifikasi;
  final String? diverifikasiAt;

  factory PembayaranItem.fromMap(
    Map<String, dynamic> m, {
    Map<String, String> profileNames = const {},
  }) {
    final t = m['tagihan'] is Map<String, dynamic>
        ? m['tagihan'] as Map<String, dynamic>
        : null;
    final mid = m['mahasantri_id']?.toString() ?? '';
    return PembayaranItem(
      id: m['id']?.toString() ?? '',
      tagihanId: m['tagihan_id']?.toString() ?? '',
      tagihanJudul: t?['judul']?.toString() ?? 'Tagihan',
      mahasantriId: mid,
      mahasantriNama: profileNames[mid] ?? 'Mahasantri',
      nominalBayar: _kDbl(m['nominal_bayar']),
      tanggalBayar: m['tanggal_bayar']?.toString() ?? '',
      metodePembayaran: m['metode_pembayaran']?.toString() ?? 'transfer',
      buktiUrl: m['bukti_url']?.toString(),
      catatanMahasantri: m['catatan_mahasantri']?.toString(),
      status: m['status']?.toString() ?? 'menunggu',
      catatanVerifikasi: m['catatan_verifikasi']?.toString(),
      diverifikasiAt: m['diverifikasi_at']?.toString(),
    );
  }
}

class MahasantriOption {
  const MahasantriOption({
    required this.id,
    required this.namaLengkap,
    required this.email,
  });

  final String id;
  final String namaLengkap;
  final String email;
}
