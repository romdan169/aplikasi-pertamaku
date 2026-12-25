import '../core/utils/formatters.dart';
import '../core/widgets/surat_badge.dart';

class PengajuanSuratItem {
  const PengajuanSuratItem({
    required this.id,
    required this.mahasantriId,
    required this.mahasantriNama,
    required this.jenis,
    required this.keperluan,
    required this.status,
    required this.createdAt,
    this.tahunAkademikId,
    this.tahunAkademikNama,
    this.judulCustom,
    this.tanggalMulaiIzin,
    this.tanggalSelesaiIzin,
    this.lampiranUrl,
    this.nomorSurat,
    this.fileHasilUrl,
    this.catatanAdmin,
    this.diprosesAt,
    this.disetujuiMudirAt,
  });

  final String id;
  final String mahasantriId;
  final String mahasantriNama;
  final String? tahunAkademikId;
  final String? tahunAkademikNama;
  final String jenis;
  final String? judulCustom;
  final String keperluan;
  final String? tanggalMulaiIzin;
  final String? tanggalSelesaiIzin;
  final String? lampiranUrl;
  final String status;
  final String? nomorSurat;
  final String? fileHasilUrl;
  final String? catatanAdmin;
  final String? diprosesAt;
  final String? disetujuiMudirAt;
  final String createdAt;

  String get displayJudul =>
      (judulCustom != null && judulCustom!.trim().isNotEmpty)
          ? judulCustom!.trim()
          : SuratBadge.jenisLabel(jenis);

  bool get isIzinOrCuti => jenis == 'izin' || jenis == 'cuti';
  bool get canEditMahasantri => status == 'diajukan';

  String get rentangIzin {
    if (tanggalMulaiIzin == null || tanggalMulaiIzin!.isEmpty) return '';
    final m = formatTanggalIndo(tanggalMulaiIzin);
    if (tanggalSelesaiIzin == null ||
        tanggalSelesaiIzin!.isEmpty ||
        tanggalSelesaiIzin == tanggalMulaiIzin) {
      return m;
    }
    return '$m – ${formatTanggalIndo(tanggalSelesaiIzin)}';
  }

  factory PengajuanSuratItem.fromMap(
    Map<String, dynamic> m, {
    Map<String, String> profileNames = const {},
  }) {
    final ta = m['tahun_akademik'] is Map<String, dynamic>
        ? m['tahun_akademik'] as Map<String, dynamic>
        : null;
    final mid = m['mahasantri_id']?.toString() ?? '';
    return PengajuanSuratItem(
      id: m['id']?.toString() ?? '',
      mahasantriId: mid,
      mahasantriNama: profileNames[mid] ?? 'Mahasantri',
      tahunAkademikId: m['tahun_akademik_id']?.toString(),
      tahunAkademikNama: ta?['nama']?.toString(),
      jenis: m['jenis']?.toString() ?? 'lainnya',
      judulCustom: m['judul_custom']?.toString(),
      keperluan: m['keperluan']?.toString() ?? '',
      tanggalMulaiIzin: m['tanggal_mulai_izin']?.toString(),
      tanggalSelesaiIzin: m['tanggal_selesai_izin']?.toString(),
      lampiranUrl: m['lampiran_url']?.toString(),
      status: m['status']?.toString() ?? 'diajukan',
      nomorSurat: m['nomor_surat']?.toString(),
      fileHasilUrl: m['file_hasil_url']?.toString(),
      catatanAdmin: m['catatan_admin']?.toString(),
      diprosesAt: m['diproses_at']?.toString(),
      disetujuiMudirAt: m['disetujui_mudir_at']?.toString(),
      createdAt: m['created_at']?.toString() ?? '',
    );
  }
}

class KalenderAkademikItem {
  const KalenderAkademikItem({
    required this.id,
    required this.tahunAkademikId,
    required this.judulKegiatan,
    required this.kategori,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    this.tahunAkademikNama,
    this.deskripsi,
  });

  final String id;
  final String tahunAkademikId;
  final String? tahunAkademikNama;
  final String judulKegiatan;
  final String kategori;
  final String tanggalMulai;
  final String tanggalSelesai;
  final String? deskripsi;

  bool get isSatuHari => tanggalMulai == tanggalSelesai;

  String get rentangTanggal => isSatuHari
      ? formatTanggalIndo(tanggalMulai)
      : '${formatTanggalIndo(tanggalMulai)} – ${formatTanggalIndo(tanggalSelesai)}';

  DateTime? get _mulaiDt => DateTime.tryParse(tanggalMulai);
  DateTime? get _selesaiDt => DateTime.tryParse(tanggalSelesai);

  bool get isBerlangsung {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final m = _mulaiDt;
    final s = _selesaiDt;
    if (m == null || s == null) return false;
    return !today.isBefore(m) && !today.isAfter(s);
  }

  bool get isAkanDatang {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final m = _mulaiDt;
    if (m == null) return false;
    return m.isAfter(today);
  }

  factory KalenderAkademikItem.fromMap(Map<String, dynamic> m) {
    final ta = m['tahun_akademik'] is Map<String, dynamic>
        ? m['tahun_akademik'] as Map<String, dynamic>
        : null;
    return KalenderAkademikItem(
      id: m['id']?.toString() ?? '',
      tahunAkademikId: m['tahun_akademik_id']?.toString() ?? '',
      tahunAkademikNama: ta?['nama']?.toString(),
      judulKegiatan: m['judul_kegiatan']?.toString() ?? '-',
      kategori: m['kategori']?.toString() ?? 'akademik',
      tanggalMulai: m['tanggal_mulai']?.toString() ?? '',
      tanggalSelesai: m['tanggal_selesai']?.toString() ?? '',
      deskripsi: m['deskripsi']?.toString(),
    );
  }
}
