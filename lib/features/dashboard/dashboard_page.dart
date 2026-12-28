import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/menu_tile_card.dart';
import '../../core/widgets/sanad_logo.dart';
import '../../models/dashboard_summary.dart';
import '../../models/pengumuman_item.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/fcm_service.dart';
import '../profile/edit_profil_sheet.dart';
import '../profile/ganti_password_sheet.dart';
import '../profile/profile_sheet.dart';
import '../profile/widgets/profile_avatar.dart';
import 'dashboard_navigator.dart';
import 'dashboard_widgets.dart';
import 'role_menu_config.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _dashboardService = DashboardService();
  final _authService = AuthService();

  late UserProfile _profile;
  DashboardSummary? _summary;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _loadData();
    FcmService.instance.registerNotificationHandler(_handleNotificationTap);
    FcmService.instance.syncToken();
  }

  @override
  void dispose() {
    FcmService.instance.unregisterNotificationHandler(_handleNotificationTap);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      _profile = widget.profile;
    }
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    if (!mounted) return;
    handleNotificationNavigation(
      context,
      _profile,
      data,
      onReturn: _loadData,
    );
  }

  Future<void> _loadData({bool refreshProfile = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    if (refreshProfile) {
      try {
        final fresh = await _authService.fetchCurrentProfile();
        if (fresh != null && mounted) {
          _profile = fresh;
        }
      } catch (_) {}
    }
    try {
      final result = await _dashboardService.fetchSummary(_profile);
      if (!mounted) return;
      setState(() {
        _summary = result;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data terbaru. Tarik layar ke bawah untuk ulang.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openEditProfile() async {
    final saved = await showEditProfilSheet(context, profile: _profile);
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _loadData(refreshProfile: true);
    }
  }

  Future<void> _openChangePassword() async {
    final changed = await showGantiPasswordSheet(context);
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diubah.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari SANAD?'),
        content: const Text('Kamu perlu login ulang untuk mengakses data akun.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 40),
              backgroundColor: AppColors.softRoseIcon,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _authService.signOut();
    }
  }

  void _onMenuTap(RoleMenuItem item) {
    if (handleAkademikNavigation(context, _profile, item, onReturn: _loadData)) {
      return;
    }
    if (item.id == 'pengumuman') {
      showPengumumanListSheet(context, _summary?.pengumuman ?? const []);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Menu ${item.title} belum tersedia di versi ini.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.violetDark,
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () => _loadData(refreshProfile: true),
              color: AppColors.tealPrimary,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader()),
                  SliverFillRemaining(hasScrollBody: false, child: _buildBody()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 290,
      child: Container(
        decoration: const BoxDecoration(gradient: AppColors.dashboardGradient),
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -35,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x1CFFFFFF),
                ),
              ),
            ),
            Positioned(
              top: 56,
              left: -38,
              child: Container(
                width: 110,
                height: 110,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x14FFFFFF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final profile = _profile;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SanadLogo(
                size: 38,
                borderRadius: 11,
                backgroundColor: AppColors.surface,
                fallbackIconColor: AppColors.violetDark,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SANAD',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      "Ma'had Aly Al-Karimiyyah",
                      style: TextStyle(fontSize: 11, color: Color(0xD9FFFFFF)),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => showSanadProfileSheet(
                  context,
                  profile: profile,
                  onEditProfile: _openEditProfile,
                  onChangePassword: _openChangePassword,
                  onLogout: _confirmLogout,
                ),
                borderRadius: BorderRadius.circular(24),
                child: ProfileAvatar(
                  profile: profile,
                  radius: 20,
                  backgroundColor: const Color(0x33FFFFFF),
                  textColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Selamat Datang,',
            style: TextStyle(fontSize: 13, color: Color(0xD9FFFFFF)),
          ),
          const SizedBox(height: 2),
          Text(
            profile.namaLengkap,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _HeaderPill(text: profile.role.label),
              _HeaderPill(text: _summary?.tahunAkademikNama ?? 'Memuat TA...'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final menus = menuItemsForRole(_profile.role);
    final summary = _summary;
    final pengumuman = summary?.pengumuman ?? const <PengumumanItem>[];

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isLoading && summary == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && summary == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.softRoseBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.softRoseIcon,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _loadData,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(120, 40),
                    ),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else if (summary != null) ...[
            HighlightBannerCard(
              label: summary.highlightLabel,
              value: summary.highlightValue,
              subtitle: summary.highlightSubtitle,
            ),
            const SizedBox(height: 14),
            PengumumanPreviewCard(
              items: pengumuman,
              onSeeAll: () => showPengumumanListSheet(context, pengumuman),
              onTapItem: (item) => showPengumumanDetailSheet(context, item),
            ),
          ],
          const SizedBox(height: 20),
          const Row(
            children: [
              SizedBox(
                width: 4,
                height: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.violetDark,
                    borderRadius: BorderRadius.all(Radius.circular(4)),
                  ),
                ),
              ),
              SizedBox(width: 8),
              Text(
                'MENU UTAMA',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MenuGrid(items: menus, onTap: _onMenuTap),
        ],
      ),
    );
  }
}

class _HeaderPill extends StatelessWidget {
  const _HeaderPill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x2BFFFFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.items, required this.onTap});
  final List<RoleMenuItem> items;
  final ValueChanged<RoleMenuItem> onTap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 140,
                child: MenuTileCard(
                  icon: left.icon,
                  iconBg: left.iconBg,
                  iconColor: left.iconColor,
                  title: left.title,
                  subtitle: left.subtitle,
                  onTap: () => onTap(left),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: right == null
                  ? const SizedBox.shrink()
                  : SizedBox(
                      height: 140,
                      child: MenuTileCard(
                        icon: right.icon,
                        iconBg: right.iconBg,
                        iconColor: right.iconColor,
                        title: right.title,
                        subtitle: right.subtitle,
                        onTap: () => onTap(right),
                      ),
                    ),
            ),
          ],
        ),
      );
      if (i + 2 < items.length) rows.add(const SizedBox(height: 12));
    }
    return Column(children: rows);
  }
}
