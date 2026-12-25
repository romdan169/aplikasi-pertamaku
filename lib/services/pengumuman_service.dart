import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/pengumuman_models.dart';

class PengumumanService {
  SupabaseClient get _client => Supabase.instance.client;

  String? _nullIfEmpty(String? s) {
    if (s == null) return null;
    final t = s.trim();
    return t.isEmpty ? null : t;
  }

  Future<T> _guard<T>(String label, Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      throw Exception('[$label] ${e.code ?? '-'}: ${e.message}');
    } catch (e) {
      throw Exception('[$label] $e');
    }
  }

  Future<List<PengumumanItem>> fetchPengumuman() async {
    final rows = await _guard(
      'pengumuman',
      () async => await _client
          .from('pengumuman')
          .select(
            'id, judul, isi, kategori, target_roles, lampiran_url, '
            'is_pinned, is_published, dibuat_oleh, published_at, created_at',
          )
          .order('is_pinned', ascending: false)
          .order('created_at', ascending: false),
    );

    final authorIds = rows
        .map((r) => r['dibuat_oleh']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    final authorNames = <String, String>{};
    if (authorIds.isNotEmpty) {
      try {
        final pRows = await _client
            .from('profiles')
            .select('id, nama_lengkap')
            .inFilter('id', authorIds);
        for (final r in pRows) {
          authorNames[r['id'].toString()] =
              r['nama_lengkap']?.toString() ?? 'Pengelola Kampus';
        }
      } catch (_) {}
    }

    final list = rows
        .map((r) => PengumumanItem.fromMap(r, authorNames: authorNames))
        .toList();

    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.tanggalTampil.compareTo(a.tanggalTampil);
    });
    return list;
  }

  Future<void> savePengumuman({
    String? id,
    required String judul,
    required String isi,
    required String kategori,
    required List<String> targetRoles,
    String? lampiranUrl,
    required bool isPinned,
    required bool isPublished,
    required String dibuatOleh,
    String? existingPublishedAt,
  }) =>
      _guard('pengumuman_simpan', () async {
        final payload = <String, dynamic>{
          'judul': judul.trim(),
          'isi': isi.trim(),
          'kategori': kategori,
          'target_roles': targetRoles,
          'lampiran_url': _nullIfEmpty(lampiranUrl),
          'is_pinned': isPinned,
          'is_published': isPublished,
        };
        if (id == null) {
          payload['dibuat_oleh'] = dibuatOleh;
          payload['published_at'] =
              isPublished ? DateTime.now().toIso8601String() : null;
          await _client.from('pengumuman').insert(payload);
        } else {
          if (!isPublished) {
            payload['published_at'] = null;
          } else if (existingPublishedAt == null ||
              existingPublishedAt.isEmpty) {
            payload['published_at'] = DateTime.now().toIso8601String();
          }
          await _client.from('pengumuman').update(payload).eq('id', id);
        }
      });

  Future<void> togglePin(String id, bool isPinned) =>
      _guard('pengumuman_pin', () async {
        await _client
            .from('pengumuman')
            .update({'is_pinned': isPinned})
            .eq('id', id);
      });

  Future<void> togglePublish(String id, bool isPublished) =>
      _guard('pengumuman_publish', () async {
        await _client
            .from('pengumuman')
            .update({
              'is_published': isPublished,
              'published_at':
                  isPublished ? DateTime.now().toIso8601String() : null,
            })
            .eq('id', id);
      });

  Future<void> deletePengumuman(String id) =>
      _guard('pengumuman_hapus', () async {
        await _client.from('pengumuman').delete().eq('id', id);
      });
}
