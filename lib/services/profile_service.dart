import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  static const String avatarsBucket = 'avatars';
  static const int maxAvatarBytes = 2 * 1024 * 1024;
  static final Map<String, String> _signedUrlCache = {};

  SupabaseClient get _client => Supabase.instance.client;

  String? _nullIfEmpty(String? s) {
    if (s == null) return null;
    final t = s.trim();
    return t.isEmpty ? null : t;
  }

  Future<T> _guard<T>(String label, Future<T> Function() run) async {
    try {
      return await run();
    } on StorageException catch (e) {
      throw Exception('[$label] ${e.statusCode ?? '-'}: ${e.message}');
    } on PostgrestException catch (e) {
      throw Exception('[$label] ${e.code ?? '-'}: ${e.message}');
    } catch (e) {
      throw Exception('[$label] $e');
    }
  }

  static (String ext, String contentType) detectImageFormat(
    Uint8List bytes,
    String fileName,
    String filePath,
  ) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return ('png', 'image/png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return ('webp', 'image/webp');
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return ('jpg', 'image/jpeg');
    }
    final s = '$fileName $filePath'.toLowerCase();
    if (s.contains('.png')) return ('png', 'image/png');
    if (s.contains('.webp')) return ('webp', 'image/webp');
    return ('jpg', 'image/jpeg');
  }

  static String? extractAvatarPath(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      if (!trimmed.contains('/storage/v1/object/')) return null;
      const marker = '/avatars/';
      final idx = trimmed.indexOf(marker);
      if (idx == -1) return null;
      final rest = trimmed.substring(idx + marker.length).split('?').first;
      if (rest.isEmpty) return null;
      return Uri.decodeComponent(rest);
    }
    return trimmed;
  }

  Future<String?> resolveAvatarUrl(String? raw) async {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final cached = _signedUrlCache[trimmed];
    if (cached != null) return cached;

    final path = extractAvatarPath(trimmed);
    if (path == null) {
      return trimmed;
    }

    try {
      final signed = await _client.storage
          .from(avatarsBucket)
          .createSignedUrl(path, 3600);
      _signedUrlCache[trimmed] = signed;
      return signed;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile({
    required String userId,
    required String namaLengkap,
    String? noHp,
    String? jenisKelamin,
    String? tempatLahir,
    String? tanggalLahir,
    String? alamat,
    String? oldFotoUrl,
    Uint8List? newAvatarBytes,
    String? newAvatarExt,
    String? newAvatarContentType,
    bool removeAvatar = false,
  }) async {
    final payload = <String, dynamic>{
      'nama_lengkap': namaLengkap.trim(),
      'no_hp': _nullIfEmpty(noHp),
      'jenis_kelamin': (jenisKelamin == 'L' || jenisKelamin == 'P')
          ? jenisKelamin
          : null,
      'tempat_lahir': _nullIfEmpty(tempatLahir),
      'tanggal_lahir': _nullIfEmpty(tanggalLahir),
      'alamat': _nullIfEmpty(alamat),
    };

    String? uploadedPath;
    if (newAvatarBytes != null) {
      if (newAvatarBytes.length > maxAvatarBytes) {
        throw Exception('Ukuran foto maksimal 2 MB.');
      }
      final ext = newAvatarExt ?? 'jpg';
      final contentType = newAvatarContentType ?? 'image/jpeg';
      uploadedPath = '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await _guard('avatars_upload', () async {
        await _client.storage.from(avatarsBucket).uploadBinary(
              uploadedPath!,
              newAvatarBytes,
              fileOptions: FileOptions(contentType: contentType, upsert: true),
            );
      });

      payload['foto_url'] =
          _client.storage.from(avatarsBucket).getPublicUrl(uploadedPath);
    } else if (removeAvatar) {
      payload['foto_url'] = null;
    }

    try {
      await _guard('profiles_update', () async {
        await _client.from('profiles').update(payload).eq('id', userId);
      });
    } catch (_) {
      if (uploadedPath != null) {
        try {
          await _client.storage.from(avatarsBucket).remove([uploadedPath]);
        } catch (_) {}
      }
      rethrow;
    }

    if (newAvatarBytes != null || removeAvatar) {
      final oldTrimmed = oldFotoUrl?.trim();
      if (oldTrimmed != null && oldTrimmed.isNotEmpty) {
        _signedUrlCache.remove(oldTrimmed);
      }
      final oldPath = extractAvatarPath(oldFotoUrl);
      if (oldPath != null &&
          oldPath.startsWith('$userId/') &&
          oldPath != uploadedPath) {
        try {
          await _client.storage.from(avatarsBucket).remove([oldPath]);
        } catch (_) {}
      }
    }
  }
}
