import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_roles.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/mahad_aly_emblem.dart';
import '../../models/dashboard_summary.dart';
import '../../models/pengumuman_item.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/dashboard_service.dart';
import '../../services/fcm_service.dart';
import '../profile/edit_profil_sheet.dart';
import '../profile/ganti_password_sheet.dart';
import '../profile/kartu_mahasantri_sheet.dart';
import '../profile/profile_sheet.dart';
import 'dashboard_navigator.dart';
import 'dashboard_widgets.dart';
import 'role_menu_config.dart';
import 'widgets/home_role_cards.dart';
import 'widgets/notifikasi_sheet.dart';
import 'widgets/semua_menu_sheet.dart';

class _QuickAction {
  const _QuickAction({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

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
          backgroundColor: AppColors.oceanPrimary,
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
          backgroundColor: AppColors.oceanPrimary,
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

  void _openProfile() {
    showSanadProfileSheet(
      context,
      profile: _profile,
      onEditProfile: _openEditProfile,
      onChangePassword: _openChangePassword,
      onLogout: _confirmLogout,
    );
  }

  void _openKartuMahasantri() {
    showKartuMahasantriSheet(
      context,
      profile: _profile,
      tahunAkademikNama: _summary?.tahunAkademikNama,
    );
  }

  void _openAllMenu() {
    showSemuaMenuSheet(
      context,
      profile: _profile,
      onSelect: _onMenuTap,
    );
  }

  void _openMenuById(String id) {
    if (id == 'beranda') return;
    if (id == 'lainnya') {
      _openAllMenu();
      return;
    }
    if (id == 'kartu_mahasantri') {
      _openKartuMahasantri();
      return;
    }
    if (id == 'profil') {
      _openProfile();
      return;
    }

    final existing = menuItemsForRole(_profile.role).where((m) => m.id == id);
    if (existing.isNotEmpty) {
      _onMenuTap(existing.first);
      return;
    }

    _onMenuTap(
      RoleMenuItem(
        id: id,
        title: id,
        subtitle: '',
        icon: Icons.circle_outlined,
        iconBg: AppColors.iceBlueBg,
        iconColor: AppColors.oceanPrimary,
      ),
    );
  }

  void _onMenuTap(RoleMenuItem item) {
    if (item.id == 'kartu_mahasantri') {
      _openKartuMahasantri();
      return;
    }
    if (item.id == 'profil') {
      _openProfile();
      return;
    }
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

  ({String label, IconData icon, String actionId}) _goldPillForRole(AppRole role) {
    switch (role) {
      case AppRole.mahasantri:
        return (
          label: 'Kartu Mahasantri',
          icon: Icons.badge_outlined,
          actionId: 'kartu_mahasantri',
        );
      case AppRole.dosen:
        return (
          label: 'Input Presensi',
          icon: Icons.how_to_reg_outlined,
          actionId: 'presensi_dosen',
        );
      case AppRole.bendahara:
        return (
          label: 'Verifikasi Bayar',
          icon: Icons.verified_outlined,
          actionId: 'verifikasi_bayar',
        );
      case AppRole.admin:
        return (
          label: 'Daftar Kuliah',
          icon: Icons.assignment_turned_in_outlined,
          actionId: 'kelola_krs',
        );
      case AppRole.mudir:
        return (
          label: 'Otorisasi Surat',
          icon: Icons.task_alt_rounded,
          actionId: 'persetujuan_surat',
        );
    }
  }

  List<_QuickAction> _quickActionsForRole(AppRole role) {
    switch (role) {
      case AppRole.mahasantri:
        return const [
          _QuickAction(
            id: 'krs',
            label: 'Daftar Kuliah',
            icon: Icons.menu_book_outlined,
          ),
          _QuickAction(
            id: 'presensi',
            label: 'Presensi',
            icon: Icons.fact_check_outlined,
          ),
          _QuickAction(
            id: 'khs',
            label: 'KHS & Nilai',
            icon: Icons.grade_outlined,
          ),
          _QuickAction(
            id: 'lainnya',
            label: 'Lainnya',
            icon: Icons.grid_view_rounded,
          ),
        ];
      case AppRole.dosen:
        return const [
          _QuickAction(
            id: 'jadwal_mengajar',
            label: 'Jadwal',
            icon: Icons.schedule_rounded,
          ),
          _QuickAction(
            id: 'presensi_dosen',
            label: 'Presensi',
            icon: Icons.how_to_reg_outlined,
          ),
          _QuickAction(
            id: 'nilai_dosen',
            label: 'Input Nilai',
            icon: Icons.edit_note_rounded,
          ),
          _QuickAction(
            id: 'lainnya',
            label: 'Lainnya',
            icon: Icons.grid_view_rounded,
          ),
        ];
      case AppRole.bendahara:
        return const [
          _QuickAction(
            id: 'verifikasi_bayar',
            label: 'Verifikasi',
            icon: Icons.verified_outlined,
          ),
          _QuickAction(
            id: 'tagihan',
            label: 'Tagihan',
            icon: Icons.receipt_long_outlined,
          ),
          _QuickAction(
            id: 'jenis_tagihan',
            label: 'Jenis',
            icon: Icons.payments_outlined,
          ),
          _QuickAction(
            id: 'lainnya',
            label: 'Lainnya',
            icon: Icons.grid_view_rounded,
          ),
        ];
      case AppRole.admin:
        return const [
          _QuickAction(
            id: 'pengguna',
            label: 'Pengguna',
            icon: Icons.people_outline_rounded,
          ),
          _QuickAction(
            id: 'jadwal_kelas',
            label: 'Jadwal',
            icon: Icons.event_note_outlined,
          ),
          _QuickAction(
            id: 'keuangan',
            label: 'Keuangan',
            icon: Icons.account_balance_wallet_outlined,
          ),
          _QuickAction(
            id: 'lainnya',
            label: 'Lainnya',
            icon: Icons.grid_view_rounded,
          ),
        ];
      case AppRole.mudir:
        return const [
          _QuickAction(
            id: 'monitoring_akademik',
            label: 'Akademik',
            icon: Icons.school_outlined,
          ),
          _QuickAction(
            id: 'laporan_nilai',
            label: 'Nilai',
            icon: Icons.analytics_outlined,
          ),
          _QuickAction(
            id: 'laporan_keuangan',
            label: 'Keuangan',
            icon: Icons.account_balance_outlined,
          ),
          _QuickAction(
            id: 'lainnya',
            label: 'Lainnya',
            icon: Icons.grid_view_rounded,
          ),
        ];
    }
  }

  List<_QuickAction> _bottomTabsForRole(AppRole role) {
    switch (role) {
      case AppRole.mahasantri:
        return const [
          _QuickAction(
            id: 'beranda',
            label: 'Beranda',
            icon: Icons.home_outlined,
          ),
          _QuickAction(
            id: 'keuangan',
            label: 'Keuangan',
            icon: Icons.account_balance_wallet_outlined,
          ),
          _QuickAction(
            id: 'krs',
            label: 'Kuliah',
            icon: Icons.menu_book_outlined,
          ),
          _QuickAction(
            id: 'jadwal',
            label: 'Jadwal',
            icon: Icons.calendar_month_outlined,
          ),
          _QuickAction(
            id: 'profil',
            label: 'Profil',
            icon: Icons.person_outline_rounded,
          ),
        ];
      case AppRole.dosen:
        return const [
          _QuickAction(
            id: 'beranda',
            label: 'Beranda',
            icon: Icons.home_outlined,
          ),
          _QuickAction(
            id: 'jadwal_mengajar',
            label: 'Jadwal',
            icon: Icons.calendar_month_outlined,
          ),
          _QuickAction(
            id: 'presensi_dosen',
            label: 'Presensi',
            icon: Icons.fact_check_outlined,
          ),
          _QuickAction(
            id: 'nilai_dosen',
            label: 'Nilai',
            icon: Icons.edit_note_rounded,
          ),
          _QuickAction(
            id: 'profil',
            label: 'Profil',
            icon: Icons.person_outline_rounded,
          ),
        ];
      case AppRole.bendahara:
        return const [
          _QuickAction(
            id: 'beranda',
            label: 'Beranda',
            icon: Icons.home_outlined,
          ),
          _QuickAction(
            id: 'verifikasi_bayar',
            label: 'Verifikasi',
            icon: Icons.verified_outlined,
          ),
          _QuickAction(
            id: 'tagihan',
            label: 'Tagihan',
            icon: Icons.receipt_long_outlined,
          ),
          _QuickAction(
            id: 'laporan_keuangan',
            label: 'Laporan',
            icon: Icons.bar_chart_rounded,
          ),
          _QuickAction(
            id: 'profil',
            label: 'Profil',
            icon: Icons.person_outline_rounded,
          ),
        ];
      case AppRole.admin:
        return const [
          _QuickAction(
            id: 'beranda',
            label: 'Beranda',
            icon: Icons.home_outlined,
          ),
          _QuickAction(
            id: 'pengguna',
            label: 'Pengguna',
            icon: Icons.people_outline_rounded,
          ),
          _QuickAction(
            id: 'kelola_krs',
            label: 'Kuliah',
            icon: Icons.assignment_turned_in_outlined,
          ),
          _QuickAction(
            id: 'keuangan',
            label: 'Keuangan',
            icon: Icons.account_balance_wallet_outlined,
          ),
          _QuickAction(
            id: 'profil',
            label: 'Profil',
            icon: Icons.person_outline_rounded,
          ),
        ];
      case AppRole.mudir:
        return const [
          _QuickAction(
            id: 'beranda',
            label: 'Beranda',
            icon: Icons.home_outlined,
          ),
          _QuickAction(
            id: 'monitoring_akademik',
            label: 'Akademik',
            icon: Icons.school_outlined,
          ),
          _QuickAction(
            id: 'persetujuan_surat',
            label: 'Surat',
            icon: Icons.task_alt_rounded,
          ),
          _QuickAction(
            id: 'laporan_keuangan',
            label: 'Keuangan',
            icon: Icons.account_balance_outlined,
          ),
          _QuickAction(
            id: 'profil',
            label: 'Profil',
            icon: Icons.person_outline_rounded,
          ),
        ];
    }
  }

  String _subtitleLine() {
    final ta = _summary?.tahunAkademikNama ?? 'Memuat TA...';
    if (_profile.role == AppRole.mahasantri && _profile.semesterAktif != null) {
      return "Semester ${_profile.semesterAktif} • Ma'had Aly • $ta";
    }
    return '${_profile.role.label} • $ta';
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.oceanDeep,
        body: Stack(
          children: [
            // Latar header gradasi biru laut polos (tanpa siluet masjid/pola)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 360,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.headerGradient,
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: () => _loadData(refreshProfile: true),
                color: AppColors.oceanPrimary,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader()),
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildBody(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildHeader() {
    final profile = _profile;
    final goldPill = _goldPillForRole(profile.role);
    final quickActions = _quickActionsForRole(profile.role);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'ASSALAMUALAIKUM',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: Color(0xCCFFFFFF),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _openMenuById('pengumuman'),
                tooltip: 'Pengumuman',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.campaign_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              ValueListenableBuilder<NotificationPermissionStatus>(
                valueListenable: FcmService.instance.permissionStatus,
                builder: (_, status, __) {
                  final showAlert = status.known && !status.isFullyEnabled;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        onPressed: () => showNotifikasiSheet(
                          context,
                          pengumuman: _summary?.pengumuman ?? const [],
                          onOpenAllPengumuman: () =>
                              _openMenuById('pengumuman'),
                        ),
                        tooltip: 'Notifikasi',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.notifications_none_rounded,
                          color: Colors.white,
                          size: 23,
                        ),
                      ),
                      if (showAlert)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: AppColors.goldAccent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.oceanDeep,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.namaLengkap,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x26FFFFFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _subtitleLine(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Material(
                      color: AppColors.goldAccent,
                      borderRadius: BorderRadius.circular(22),
                      child: InkWell(
                        onTap: () => _openMenuById(goldPill.actionId),
                        borderRadius: BorderRadius.circular(22),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                goldPill.icon,
                                size: 16,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                goldPill.label,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              const MahadAlyEmblem(
                size: 66,
                borderColor: Color(0x66FFFFFF),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0x1EFFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x24FFFFFF)),
            ),
            child: Row(
              children: [
                for (final act in quickActions)
                  Expanded(
                    child: InkWell(
                      onTap: () => _openMenuById(act.id),
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 4,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0x24FFFFFF),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                act.icon,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                act.label,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final summary = _summary;
    final pengumuman = summary?.pengumuman ?? const <PengumumanItem>[];

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isLoading && summary == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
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
            HomeRoleCards(
              profile: _profile,
              summary: summary,
              onOpenMenuId: _openMenuById,
            ),
            const SizedBox(height: 14),
            PengumumanPreviewCard(
              items: pengumuman,
              onSeeAll: () => _openMenuById('pengumuman'),
              onTapItem: (item) => showPengumumanDetailSheet(context, item),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final tabs = _bottomTabsForRole(_profile.role);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: Color(0xFFE7EFF6))),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A0A334E),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 7, 6, 8),
          child: Row(
            children: [
              for (int i = 0; i < tabs.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => _openMenuById(tabs[i].id),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: i == 0
                                  ? AppColors.goldSoftBg
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              tabs[i].icon,
                              size: 21,
                              color: i == 0
                                  ? AppColors.goldDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tabs[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  i == 0 ? FontWeight.w800 : FontWeight.w500,
                              color: i == 0
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
