import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import 'fcm_service.dart';

class AuthService {
  static final ValueNotifier<bool> isRecoveringPassword =
      ValueNotifier<bool>(false);

  SupabaseClient get _client => Supabase.instance.client;

  Session? get currentSession => _client.auth.currentSession;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  static String friendlyError(Object error) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return 'Email atau password tidak sesuai.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Email belum dikonfirmasi. Hubungi Admin Akademik.';
      }
      if (msg.contains('different from the old') ||
          msg.contains('same password')) {
        return 'Password baru tidak boleh sama dengan password lama.';
      }
      if (msg.contains('should be at least')) {
        return 'Password minimal 6 karakter.';
      }
      if (msg.contains('token has expired') ||
          msg.contains('invalid') && msg.contains('otp')) {
        return 'Kode verifikasi salah atau sudah kedaluwarsa.';
      }
      if (msg.contains('rate limit') ||
          error.statusCode == '429' ||
          msg.contains('security purposes')) {
        return 'Terlalu banyak permintaan. Tunggu beberapa saat lalu coba lagi.';
      }
      return error.message;
    }
    final raw = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
    if (raw.toLowerCase().contains('socketexception') ||
        raw.toLowerCase().contains('failed host lookup')) {
      return 'Tidak ada koneksi internet. Periksa jaringanmu lalu coba lagi.';
    }
    return raw;
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() async {
    try {
      await FcmService.instance.unregisterToken();
    } catch (_) {}
    await _client.auth.signOut();
  }

  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> verifyRecoveryOtp({
    required String email,
    required String token,
  }) async {
    await _client.auth.verifyOTP(
      email: email.trim(),
      token: token.trim(),
      type: OtpType.recovery,
    );
  }

  Future<void> updatePassword(String newPassword) async {
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final email = currentUser?.email?.trim() ?? '';
    if (email.isEmpty) {
      throw Exception('Email akun tidak ditemukan. Silakan login ulang.');
    }
    try {
      await _client.auth.signInWithPassword(
        email: email,
        password: currentPassword,
      );
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('invalid login credentials')) {
        throw Exception('Password lama tidak sesuai.');
      }
      rethrow;
    }
    await _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<UserProfile?> fetchCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final profileRow = await _client
        .from('profiles')
        .select(
          'id, nama_lengkap, email, role, no_hp, jenis_kelamin, '
          'tempat_lahir, tanggal_lahir, alamat, foto_url, is_active',
        )
        .eq('id', user.id)
        .maybeSingle();

    if (profileRow == null) return null;

    Map<String, dynamic>? mahasantriRow;
    Map<String, dynamic>? dosenRow;
    final roleStr = profileRow['role']?.toString();

    if (roleStr == 'mahasantri') {
      mahasantriRow = await _client
          .from('mahasantri_profiles')
          .select('nim, angkatan, semester_aktif, status, takhassus(nama)')
          .eq('id', user.id)
          .maybeSingle();
    } else if (roleStr == 'dosen') {
      dosenRow = await _client
          .from('dosen_profiles')
          .select(
            'nidn, gelar_depan, gelar_belakang, jabatan_akademik, takhassus(nama)',
          )
          .eq('id', user.id)
          .maybeSingle();
    }

    return UserProfile.fromMaps(
      profile: profileRow,
      mahasantri: mahasantriRow,
      dosen: dosenRow,
    );
  }
}
