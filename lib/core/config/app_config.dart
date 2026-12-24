class AppConfig {
  AppConfig._();

  static const String appName = 'SANAD';
  static const String appSubtitle =
      "Sistem Akademik & Administrasi\nMa'had Aly Al-Karimiyyah";

  static const String _rawSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _rawSupabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get supabaseUrl => _rawSupabaseUrl.trim();
  static String get supabaseAnonKey => _rawSupabaseAnonKey.trim();

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static String get urlHostHint {
    final uri = Uri.tryParse(supabaseUrl);
    if (supabaseUrl.isEmpty) return '(kosong)';
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'format URL tidak valid';
    }
    return uri.host;
  }

  static String get keyStatusHint {
    if (supabaseAnonKey.isEmpty) return '(kosong)';
    if (supabaseAnonKey.startsWith('eyJ')) return 'terisi (format JWT)';
    if (supabaseAnonKey.startsWith('sb_publishable_')) {
      return 'terisi (format publishable)';
    }
    if (supabaseAnonKey.startsWith('sb_secret_')) {
      return 'SALAH: ini secret key, bukan anon/publishable!';
    }
    return 'terisi (${supabaseAnonKey.length} karakter)';
  }
}
