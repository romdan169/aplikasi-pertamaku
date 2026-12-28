import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/tahun_akademik_models.dart';

class TahunAkademikService {
  SupabaseClient get _client => Supabase.instance.client;

  String? _nullIfEmpty(String? s) {
    if (s == null) return null;
    final t = s.trim();
    return t.isEmpty ? null : t;
  }

  String _formatPostgrest(String label, PostgrestException e) {
    final msg = e.message.toLowerCase();
    if (e.code == '23505') {
      if (msg.contains('kode')) {
        return '[$label] 23505: Kode tahun akademik sudah digunakan.';
      }
      return '[$label] 23505: Data duplikat atau sudah ada periode aktif lain.';
    }
    if (e.code == '23503') {
      return '[$label] 23503: Tidak dapat dihapus karena sudah dipakai kelas jadwal, Daftar Kuliah, atau data lain.';
    }
    if (e.code == '23514') {
      return '[$label] 23514: Tanggal selesai harus sama atau setelah tanggal mulai.';
    }
    return '[$label] ${e.code ?? '-'}: ${e.message}';
  }

  Future<T> _guard<T>(String label, Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      throw Exception(_formatPostgrest(label, e));
    } catch (e) {
      throw Exception('[$label] $e');
    }
  }

  Future<List<TahunAkademikDetailItem>> fetchAll() =>
      _guard('tahun_akademik', () async {
        final rows = await _client
            .from('tahun_akademik')
            .select(
              'id, kode, nama, tahun_mulai, semester, '
              'tanggal_mulai, tanggal_selesai, krs_mulai, krs_selesai, is_aktif',
            )
            .order('tahun_mulai', ascending: false);

        final list = rows.map(TahunAkademikDetailItem.fromMap).toList();
        list.sort((a, b) {
          if (a.isAktif != b.isAktif) return a.isAktif ? -1 : 1;
          final t = b.tahunMulai.compareTo(a.tahunMulai);
          if (t != 0) return t;
          final s = b.semester.compareTo(a.semester);
          return s != 0 ? s : b.kode.compareTo(a.kode);
        });
        return list;
      });

  Future<void> saveTahunAkademik({
    String? id,
    required bool wasAktif,
    required String kode,
    required String nama,
    required int tahunMulai,
    required String semester,
    required String tanggalMulai,
    required String tanggalSelesai,
    String? krsMulai,
    String? krsSelesai,
    required bool isAktif,
  }) async {
    final basePayload = <String, dynamic>{
      'kode': kode.trim(),
      'nama': nama.trim(),
      'tahun_mulai': tahunMulai,
      'semester': semester,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
      'krs_mulai': _nullIfEmpty(krsMulai),
      'krs_selesai': _nullIfEmpty(krsSelesai),
    };

    if (id == null) {
      final inserted = await _guard('tahun_akademik_tambah', () async {
        return await _client
            .from('tahun_akademik')
            .insert({...basePayload, 'is_aktif': false})
            .select('id')
            .single();
      });
      if (isAktif) {
        await activateTahunAkademik(inserted['id'].toString());
      }
      return;
    }

    if (wasAktif && isAktif) {
      await _guard('tahun_akademik_edit', () async {
        await _client
            .from('tahun_akademik')
            .update({...basePayload, 'is_aktif': true})
            .eq('id', id);
      });
      return;
    }

    await _guard('tahun_akademik_edit', () async {
      await _client
          .from('tahun_akademik')
          .update({...basePayload, 'is_aktif': false})
          .eq('id', id);
    });

    if (isAktif && !wasAktif) {
      await activateTahunAkademik(id);
    }
  }

  Future<void> activateTahunAkademik(String targetId) async {
    final prevActive = await _guard('tahun_akademik_cek_aktif', () async {
      return await _client
          .from('tahun_akademik')
          .select('id')
          .eq('is_aktif', true)
          .neq('id', targetId);
    });
    final prevIds = prevActive.map((r) => r['id'].toString()).toList();

    if (prevIds.isNotEmpty) {
      await _guard('tahun_akademik_nonaktif_lama', () async {
        await _client
            .from('tahun_akademik')
            .update({'is_aktif': false})
            .inFilter('id', prevIds);
      });
    }

    try {
      await _guard('tahun_akademik_aktifkan', () async {
        await _client
            .from('tahun_akademik')
            .update({'is_aktif': true})
            .eq('id', targetId);
      });
    } catch (_) {
      if (prevIds.isNotEmpty) {
        try {
          await _client
              .from('tahun_akademik')
              .update({'is_aktif': true})
              .eq('id', prevIds.first);
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<void> deleteTahunAkademik(String id) =>
      _guard('tahun_akademik_hapus', () async {
        await _client.from('tahun_akademik').delete().eq('id', id);
      });
}
