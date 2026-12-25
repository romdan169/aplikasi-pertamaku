import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/surat_models.dart';

class SuratService {
  static const String lampiranBucket = 'lampiran-surat';
  static const String hasilBucket = 'hasil-surat';
  static const String _suratSelect =
      'id, mahasantri_id, tahun_akademik_id, jenis, judul_custom, keperluan, '
      'tanggal_mulai_izin, tanggal_selesai_izin, lampiran_url, status, '
      'nomor_surat, file_hasil_url, catatan_admin, diproses_at, '
      'disetujui_mudir_at, created_at, tahun_akademik(nama)';

  SupabaseClient get _client => Supabase.instance.client;

  Future<Map<String, String>> _fetchNames(Iterable<String> rawIds) async {
    final ids = rawIds.where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const {};
    final rows = await _client
        .from('profiles')
        .select('id, nama_lengkap')
        .inFilter('id', ids);
    return {
      for (final r in rows)
        r['id'].toString(): r['nama_lengkap']?.toString() ?? 'Pengguna',
    };
  }

  Future<List<PengajuanSuratItem>> fetchSuratByMahasantri(String userId) async {
    final rows = await _client
        .from('pengajuan_surat')
        .select(_suratSelect)
        .eq('mahasantri_id', userId)
        .order('created_at', ascending: false);
    return rows.map((r) => PengajuanSuratItem.fromMap(r)).toList();
  }

  Future<List<PengajuanSuratItem>> fetchAllSurat({String? status}) async {
    var query = _client.from('pengajuan_surat').select(_suratSelect);
    if (status != null && status.isNotEmpty) {
      query = query.eq('status', status);
    }
    final rows = await query.order('created_at', ascending: false);
    final names = await _fetchNames(
      rows.map((r) => r['mahasantri_id']?.toString() ?? ''),
    );
    return rows
        .map((r) => PengajuanSuratItem.fromMap(r, profileNames: names))
        .toList();
  }

  Future<String> uploadLampiran({
    required String mahasantriId,
    required Uint8List bytes,
    required String ext,
  }) async {
    final clean = ext.toLowerCase().replaceAll('.', '');
    final safeExt =
        const {'jpg', 'jpeg', 'png', 'webp'}.contains(clean) ? clean : 'jpg';
    final mime = safeExt == 'png'
        ? 'image/png'
        : safeExt == 'webp'
            ? 'image/webp'
            : 'image/jpeg';
    final path =
        '$mahasantriId/lampiran_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
    await _client.storage.from(lampiranBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mime, upsert: false),
        );
    return path;
  }

  Future<String> uploadHasilSurat({
    required String mahasantriId,
    required Uint8List bytes,
    required String ext,
  }) async {
    final clean = ext.toLowerCase().replaceAll('.', '');
    if (!const {'jpg', 'jpeg', 'png'}.contains(clean)) {
      throw const FormatException(
        'File hasil surat dari galeri/kamera harus berformat JPG atau PNG.',
      );
    }
    final mime = clean == 'png' ? 'image/png' : 'image/jpeg';
    final path =
        '$mahasantriId/hasil_${DateTime.now().millisecondsSinceEpoch}.$clean';
    await _client.storage.from(hasilBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mime, upsert: false),
        );
    return path;
  }

  Future<String> resolveSignedUrl({
    required String bucket,
    required String rawPath,
  }) async {
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    return _client.storage.from(bucket).createSignedUrl(rawPath, 3600);
  }

  Future<void> createSurat({
    required String mahasantriId,
    required String? tahunAkademikId,
    required String jenis,
    required String keperluan,
    String? judulCustom,
    String? tanggalMulaiIzin,
    String? tanggalSelesaiIzin,
    String? lampiranUrl,
  }) async {
    final cleanJudul = (judulCustom == null || judulCustom.trim().isEmpty)
        ? null
        : judulCustom.trim();
    await _client.from('pengajuan_surat').insert({
      'mahasantri_id': mahasantriId,
      'tahun_akademik_id': tahunAkademikId,
      'jenis': jenis,
      'judul_custom': cleanJudul,
      'keperluan': keperluan.trim(),
      'tanggal_mulai_izin': tanggalMulaiIzin,
      'tanggal_selesai_izin': tanggalSelesaiIzin,
      'lampiran_url': lampiranUrl,
      'status': 'diajukan',
    });
  }

  Future<void> updateSuratMahasantri({
    required String suratId,
    required String jenis,
    required String keperluan,
    String? judulCustom,
    String? tanggalMulaiIzin,
    String? tanggalSelesaiIzin,
    String? newLampiranUrl,
  }) async {
    final payload = <String, dynamic>{
      'jenis': jenis,
      'judul_custom': (judulCustom == null || judulCustom.trim().isEmpty)
          ? null
          : judulCustom.trim(),
      'keperluan': keperluan.trim(),
      'tanggal_mulai_izin': tanggalMulaiIzin,
      'tanggal_selesai_izin': tanggalSelesaiIzin,
    };
    if (newLampiranUrl != null && newLampiranUrl.isNotEmpty) {
      payload['lampiran_url'] = newLampiranUrl;
    }
    await _client.from('pengajuan_surat').update(payload).eq('id', suratId);
  }

  Future<void> prosesSuratAdmin({
    required String suratId,
    required String adminId,
    required String status,
    String? nomorSurat,
    String? catatanAdmin,
    String? fileHasilUrl,
  }) async {
    final payload = <String, dynamic>{
      'status': status,
      'diproses_oleh': adminId,
      'diproses_at': DateTime.now().toUtc().toIso8601String(),
      'nomor_surat': (nomorSurat == null || nomorSurat.trim().isEmpty)
          ? null
          : nomorSurat.trim(),
      'catatan_admin': (catatanAdmin == null || catatanAdmin.trim().isEmpty)
          ? null
          : catatanAdmin.trim(),
    };
    if (fileHasilUrl != null && fileHasilUrl.isNotEmpty) {
      payload['file_hasil_url'] = fileHasilUrl;
    }
    await _client.from('pengajuan_surat').update(payload).eq('id', suratId);
  }

  Future<void> otorisasiSuratMudir({
    required String suratId,
    required String mudirId,
    required bool approve,
    String? catatanAdmin,
  }) async {
    final payload = <String, dynamic>{
      'status': approve ? 'disetujui' : 'ditolak',
      'disetujui_mudir_oleh': mudirId,
      'disetujui_mudir_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (catatanAdmin != null && catatanAdmin.trim().isNotEmpty) {
      payload['catatan_admin'] = catatanAdmin.trim();
    }
    await _client.from('pengajuan_surat').update(payload).eq('id', suratId);
  }

  Future<List<KalenderAkademikItem>> fetchKalender() async {
    final rows = await _client
        .from('kalender_akademik')
        .select(
          'id, tahun_akademik_id, judul_kegiatan, kategori, '
          'tanggal_mulai, tanggal_selesai, deskripsi, tahun_akademik(nama)',
        )
        .order('tanggal_mulai', ascending: true);
    return rows.map(KalenderAkademikItem.fromMap).toList();
  }

  Future<void> saveKalender({
    String? id,
    required String tahunAkademikId,
    required String judulKegiatan,
    required String kategori,
    required String tanggalMulai,
    required String tanggalSelesai,
    required String userId,
    String? deskripsi,
  }) async {
    final payload = {
      'tahun_akademik_id': tahunAkademikId,
      'judul_kegiatan': judulKegiatan.trim(),
      'kategori': kategori,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
      'deskripsi': (deskripsi == null || deskripsi.trim().isEmpty)
          ? null
          : deskripsi.trim(),
      if (id == null) 'dibuat_oleh': userId,
    };
    if (id == null) {
      await _client.from('kalender_akademik').insert(payload);
    } else {
      await _client.from('kalender_akademik').update(payload).eq('id', id);
    }
  }

  Future<void> deleteKalender(String id) async {
    await _client.from('kalender_akademik').delete().eq('id', id);
  }
}
