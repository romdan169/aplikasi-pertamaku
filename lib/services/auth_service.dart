import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';

class AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  Session? get currentSession => _client.auth.currentSession;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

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
    await _client.auth.signOut();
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
