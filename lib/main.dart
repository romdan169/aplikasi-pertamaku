import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/sanad_logo.dart';
import 'features/auth/login_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'models/user_profile.dart';
import 'services/auth_service.dart';
import 'services/fcm_service.dart';

bool _supabaseInitialized = false;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SanadApp());
}

class SanadApp extends StatelessWidget {
  const SanadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: FcmService.scaffoldMessengerKey,
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AppConfig.isConfigured
          ? const _BootstrapGate()
          : const _MissingConfigPage(),
    );
  }
}

class _BootstrapGate extends StatefulWidget {
  const _BootstrapGate();

  @override
  State<_BootstrapGate> createState() => _BootstrapGateState();
}

class _BootstrapGateState extends State<_BootstrapGate> {
  bool _ready = false;
  String? _initError;

  @override
  void initState() {
    super.initState();
    _initSupabase();
  }

  Future<void> _initSupabase() async {
    if (_supabaseInitialized) {
      if (mounted) setState(() => _ready = true);
      return;
    }
    try {
      final uri = Uri.tryParse(AppConfig.supabaseUrl);
      if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
        throw FormatException(
          'Format SUPABASE_URL tidak valid (${AppConfig.urlHostHint}).',
        );
      }
      try {
        await Supabase.initialize(
          url: AppConfig.supabaseUrl,
          anonKey: AppConfig.supabaseAnonKey,
        ).timeout(const Duration(seconds: 15));
        _supabaseInitialized = true;
      } catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('already') && msg.contains('initialized')) {
          _supabaseInitialized = true;
        } else {
          rethrow;
        }
      }
      await FcmService.instance.init();
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _initError = e.toString());
    }
  }

  void _retry() {
    setState(() {
      _ready = false;
      _initError = null;
    });
    _initSupabase();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const _AuthGate();
    if (_initError != null) {
      return _StatusNoticePage(
        title: 'Gagal Menghubungkan Server',
        message: 'URL Host: ${AppConfig.urlHostHint}\n'
            'Key: ${AppConfig.keyStatusHint}\n\n'
            'Detail: $_initError',
        actionLabel: 'Coba Lagi',
        onAction: _retry,
      );
    }
    return const Scaffold(
      backgroundColor: AppColors.indigoDark,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SanadLogo(
              size: 88,
              borderRadius: 22,
              backgroundColor: AppColors.surface,
              fallbackIconColor: AppColors.indigoDark,
            ),
            SizedBox(height: 14),
            Text(
              'SANAD',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 18),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.isRecoveringPassword,
      builder: (context, recovering, _) {
        return StreamBuilder<AuthState>(
          stream: authService.authStateChanges,
          builder: (context, snapshot) {
            final session =
                snapshot.data?.session ?? authService.currentSession;
            if (session == null || recovering) return const LoginPage();
            return _SessionLoader(
              key: ValueKey(session.user.id),
              authService: authService,
            );
          },
        );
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

  void _retry() => setState(
        () => _profileFuture = widget.authService.fetchCurrentProfile(),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _StatusNoticePage(
            title: 'Gagal Memuat Profil',
            message: 'Periksa koneksi internetmu lalu coba muat ulang.',
            actionLabel: 'Coba Lagi',
            onAction: _retry,
            onLogout: () => widget.authService.signOut(),
          );
        }
        final profile = snapshot.data;
        if (profile == null) {
          return _StatusNoticePage(
            title: 'Profil Tidak Ditemukan',
            message: 'Akun ini belum memiliki data profil di SANAD.',
            actionLabel: 'Muat Ulang',
            onAction: _retry,
            onLogout: () => widget.authService.signOut(),
          );
        }
        if (!profile.isActive) {
          return _StatusNoticePage(
            title: 'Akun Nonaktif',
            message: 'Silakan hubungi Admin Akademik untuk mengaktifkan akun.',
            onLogout: () => widget.authService.signOut(),
          );
        }
        return DashboardPage(profile: profile);
      },
    );
  }
}

class _StatusNoticePage extends StatelessWidget {
  const _StatusNoticePage({
    required this.title,
    required this.message,
    this.onLogout,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final VoidCallback? onLogout;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 48,
                  color: AppColors.indigoLight,
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                if (actionLabel != null && onAction != null) ...[
                  ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
                  const SizedBox(height: 10),
                ],
                if (onLogout != null)
                  OutlinedButton(
                    onPressed: onLogout,
                    child: const Text('Keluar'),
                  ),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Konfigurasi Supabase belum lengkap.\n\n'
            'URL Host: ${AppConfig.urlHostHint}\n'
            'Key: ${AppConfig.keyStatusHint}\n\n'
            'Pastikan SUPABASE_URL dan SUPABASE_ANON_KEY sudah diisi di GitHub Secrets, lalu build ulang APK.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
        ),
      ),
    );
  }
}
