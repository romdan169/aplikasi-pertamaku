import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/keuangan_models.dart';

class KeuanganService {
  static const String buktiBucket = 'bukti-pembayaran';
  static const String _tagihanSelect =
      'id, mahasantri_id, tahun_akademik_id, jenis_tagihan_id, judul, '
      'nominal, nominal_terbayar, jatuh_tempo, status, catatan, '
      'jenis_tagihan(kode, nama), tahun_akademik(nama)';
  static const String _pembayaranSelect =
      'id, tagihan_id, mahasantri_id, nominal_bayar, tanggal_bayar, '
      'metode_pembayaran, bukti_url, catatan_mahasantri, status, '
      'catatan_verifikasi, diverifikasi_at, tagihan(judul)';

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

  Future<List<TagihanItem>> fetchTagihanByMahasantri(String userId) async {
    final rows = await _client
        .from('tagihan')
        .select(_tagihanSelect)
        .eq('mahasantri_id', userId)
        .order('jatuh_tempo', ascending: true)
        .order('created_at', ascending: false);
    return rows.map((r) => TagihanItem.fromMap(r)).toList();
  }

  Future<List<PembayaranItem>> fetchPembayaranByMahasantri(String userId) async {
    final rows = await _client
        .from('pembayaran')
        .select(_pembayaranSelect)
        .eq('mahasantri_id', userId)
        .order('created_at', ascending: false);
    return rows.map((r) => PembayaranItem.fromMap(r)).toList();
  }

  Future<String> uploadBuktiBayar({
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
        '$mahasantriId/bukti_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
    await _client.storage.from(buktiBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mime, upsert: false),
        );
    return path;
  }

  Future<String> resolveBuktiUrl(String rawPath) async {
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    return _client.storage.from(buktiBucket).createSignedUrl(rawPath, 3600);
  }

  Future<void> submitPembayaran({
    required String tagihanId,
    required String mahasantriId,
    required num nominalBayar,
    required String tanggalBayar,
    required String metode,
    required String buktiPath,
    String? catatan,
  }) async {
    await _client.from('pembayaran').insert({
      'tagihan_id': tagihanId,
      'mahasantri_id': mahasantriId,
      'nominal_bayar': nominalBayar,
      'tanggal_bayar': tanggalBayar,
      'metode_pembayaran': metode,
      'bukti_url': buktiPath,
      'catatan_mahasantri':
          (catatan == null || catatan.trim().isEmpty) ? null : catatan.trim(),
      'status': 'menunggu',
    });
  }

  Future<List<TagihanItem>> fetchAllTagihan() async {
    final rows = await _client
        .from('tagihan')
        .select(_tagihanSelect)
        .order('created_at', ascending: false);
    final names = await _fetchNames(
      rows.map((r) => r['mahasantri_id']?.toString() ?? ''),
    );
    return rows
        .map((r) => TagihanItem.fromMap(r, profileNames: names))
        .toList();
  }

  Future<List<PembayaranItem>> fetchAllPembayaran({String? status}) async {
    var query = _client.from('pembayaran').select(_pembayaranSelect);
    if (status != null && status.isNotEmpty) {
      query = query.eq('status', status);
    }
    final rows = await query.order('created_at', ascending: false);
    final names = await _fetchNames(
      rows.map((r) => r['mahasantri_id']?.toString() ?? ''),
    );
    return rows
        .map((r) => PembayaranItem.fromMap(r, profileNames: names))
        .toList();
  }

  Future<void> verifikasiPembayaran({
    required String pembayaranId,
    required String verifikatorId,
    required String status,
    String? catatan,
  }) async {
    await _client.from('pembayaran').update({
      'status': status,
      'catatan_verifikasi':
          (catatan == null || catatan.trim().isEmpty) ? null : catatan.trim(),
      'diverifikasi_oleh': verifikatorId,
      'diverifikasi_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', pembayaranId);
  }

  Future<List<JenisTagihanItem>> fetchJenisTagihan() async {
    final rows = await _client
        .from('jenis_tagihan')
        .select('id, kode, nama, nominal_default, periode, deskripsi, is_aktif')
        .order('kode', ascending: true);
    return rows.map(JenisTagihanItem.fromMap).toList();
  }

  Future<void> saveJenisTagihan({
    String? id,
    required String kode,
    required String nama,
    required num nominalDefault,
    required String periode,
    required bool isAktif,
    String? deskripsi,
  }) async {
    final payload = {
      'kode': kode.trim().toUpperCase(),
      'nama': nama.trim(),
      'nominal_default': nominalDefault,
      'periode': periode,
      'is_aktif': isAktif,
      'deskripsi': (deskripsi == null || deskripsi.trim().isEmpty)
          ? null
          : deskripsi.trim(),
    };
    if (id == null) {
      await _client.from('jenis_tagihan').insert(payload);
    } else {
      await _client.from('jenis_tagihan').update(payload).eq('id', id);
    }
  }

  Future<List<MahasantriOption>> fetchMahasantriOptions() async {
    final rows = await _client
        .from('profiles')
        .select('id, nama_lengkap, email')
        .eq('role', 'mahasantri')
        .eq('is_active', true)
        .order('nama_lengkap', ascending: true);
    return rows
        .map((r) => MahasantriOption(
              id: r['id'].toString(),
              namaLengkap: r['nama_lengkap']?.toString() ?? 'Mahasantri',
              email: r['email']?.toString() ?? '',
            ))
        .toList();
  }

  Future<void> createTagihanBatch({
    required List<String> mahasantriIds,
    required String jenisTagihanId,
    required String? tahunAkademikId,
    required String judul,
    required num nominal,
    required String dibuatOleh,
    String? jatuhTempo,
    String? catatan,
  }) async {
    final cleanNote =
        (catatan == null || catatan.trim().isEmpty) ? null : catatan.trim();
    final rows = mahasantriIds
        .map((mid) => {
              'mahasantri_id': mid,
              'jenis_tagihan_id': jenisTagihanId,
              'tahun_akademik_id': tahunAkademikId,
              'judul': judul.trim(),
              'nominal': nominal,
              'jatuh_tempo': jatuhTempo,
              'catatan': cleanNote,
              'status': 'belum_bayar',
              'dibuat_oleh': dibuatOleh,
            })
        .toList();
    await _client.from('tagihan').insert(rows);
  }
}
