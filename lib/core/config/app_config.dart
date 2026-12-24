class AppConfig {
  AppConfig._();

  static const String appName = 'SANAD';
  static const String appSubtitle =
      "Sistem Akademik & Administrasi\nMa'had Aly Al-Karimiyyah";

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
