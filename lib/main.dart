import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'models/user_profile.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.isConfigured) {
    await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
  }
  runApp(const SanadApp());
}

class SanadApp extends StatelessWidget {
  const SanadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AppConfig.isConfigured ? const _AuthGate() : const _MissingConfigPage(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    return StreamBuilder<AuthState>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? authService.currentSession;
        if (session == null) return const LoginPage();
        return _SessionLoader(key: ValueKey(session.user.id), authService: authService);
      },
    );
  }
}

class _SessionLoader extends StatefulWidget {
  const _SessionLoader({super.key, required this.authService});
  final AuthService authService;

  @override
  State<_SessionLoader> createState() => _SessionLoaderState();
}

class _SessionLoaderState extends State<_SessionLoader> {
  late Future<UserProfile?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = widget.authService.fetchCurrentProfile();
  }

  void _retry() => setState(() => _profileFuture = widget.authService.fetchCurrentProfile());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(backgroundColor: AppColors.background, body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return _StatusNoticePage(title: 'Gagal Memuat Profil', message: 'Periksa koneksi internetmu lalu coba muat ulang.', actionLabel: 'Coba Lagi', onAction: _retry, onLogout: () => widget.authService.signOut());
        }
        final profile = snapshot.data;
        if (profile == null) {
          return _StatusNoticePage(title: 'Profil Tidak Ditemukan', message: 'Akun ini belum memiliki data profil di SANAD.', actionLabel: 'Muat Ulang', onAction: _retry, onLogout: () => widget.authService.signOut());
        }
        if (!profile.isActive) {
          return _StatusNoticePage(title: 'Akun Nonaktif', message: 'Silakan hubungi Admin Akademik untuk mengaktifkan akun.', onLogout: () => widget.authService.signOut());
        }
        return DashboardPage(profile: profile);
      },
    );
  }
}

class _StatusNoticePage extends StatelessWidget {
  const _StatusNoticePage({required this.title, required this.message, required this.onLogout, this.actionLabel, this.onAction});
  final String title;
  final String message;
  final VoidCallback onLogout;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.info_outline_rounded, size: 48, color: AppColors.indigoLight),
                const SizedBox(height: 12),
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const SizedBox(height: 6),
                Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 20),
                if (actionLabel != null && onAction != null) ...[
                  ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
                  const SizedBox(height: 10),
                ],
                OutlinedButton(onPressed: onLogout, child: const Text('Keluar')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissingConfigPage extends StatelessWidget {
  const _MissingConfigPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Konfigurasi Supabase belum lengkap.\nPastikan SUPABASE_URL dan SUPABASE_ANON_KEY sudah diisi di GitHub Secrets, lalu jalankan ulang build APK.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}
