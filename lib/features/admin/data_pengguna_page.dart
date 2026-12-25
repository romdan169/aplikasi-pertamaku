import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import 'widgets/user_edit_sheet.dart';

class DataPenggunaPage extends StatefulWidget {
  const DataPenggunaPage({super.key});

  @override
  State<DataPenggunaPage> createState() => _DataPenggunaPageState();
}

class _DataPenggunaPageState extends State<DataPenggunaPage> {
  final _service = AdminService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'semua';
  List<AdminUserItem> _users = [];
  List<TakhassusItem> _takhassus = [];
  List<DosenOption> _dosenOptions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.fetchAllUsers(),
        _service.fetchTakhassus(),
        _service.fetchDosenOptions(),
      ]);
      if (!mounted) return;
      setState(() {
        _users = results[0] as List<AdminUserItem>;
        _takhassus = results[1] as List<TakhassusItem>;
        _dosenOptions = results[2] as List<DosenOption>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data pengguna. Pastikan akses admin aktif.';
        _loading = false;
      });
    }
  }

  List<AdminUserItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _users.where((u) {
      if (_filter == 'nonaktif' && u.isActive) return false;
      if (_filter != 'semua' && _filter != 'nonaktif' && u.role != _filter) {
        return false;
      }
      if (q.isEmpty) return true;
      return u.namaLengkap.toLowerCase().contains(q) ||
          (u.email ?? '').toLowerCase().contains(q) ||
          (u.nim ?? '').toLowerCase().contains(q) ||
          (u.nidn ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openEdit(AdminUserItem user) async {
    final ok = await showUserEditSheet(
      context,
      user: user,
      takhassusList: _takhassus,
      dosenOptions: _dosenOptions,
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Data ${user.namaLengkap} berhasil diperbarui.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    }
  }

  void _showAddInfo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Menambah Akun Login Baru'),
        content: const Text(
          'Untuk keamanan kata sandi, akun login baru dibuat melalui '
          'Supabase Dashboard → Authentication → Add User (Create New User).\n\n'
          'Setelah akun dibuat, profilnya otomatis masuk ke halaman ini '
          'sebagai Mahasantri. Tarik layar ke bawah untuk memuat ulang, '
          'lalu ketuk namanya untuk mengatur Peran, NIM/NIDN, dan Dosen Wali.',
          style: TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(minimumSize: const Size(96, 40)),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Data Pengguna'),
        actions: [
          IconButton(
            onPressed: _showAddInfo,
            tooltip: 'Info tambah akun',
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.tealPrimary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      _buildSummary(),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari nama, email, NIM, atau NIDN...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final f in const [
                              ('semua', 'Semua'),
                              ('mahasantri', 'Mahasantri'),
                              ('dosen', 'Dosen'),
                              ('admin', 'Admin'),
                              ('bendahara', 'Bendahara'),
                              ('mudir', 'Mudir'),
                              ('nonaktif', 'Nonaktif'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(f.$2),
                                  selected: _filter == f.$1,
                                  onSelected: (_) =>
                                      setState(() => _filter = f.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        const EmptyStateView(
                          icon: Icons.people_outline_rounded,
                          title: 'Tidak Ada Pengguna',
                          message:
                              'Tidak ditemukan akun pada filter atau kata kunci ini.',
                        )
                      else
                        for (final u in list) ...[
                          _UserCard(user: u, onTap: () => _openEdit(u)),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummary() {
    int cntRole(String r) => _users.where((u) => u.role == r).length;
    final aktif = _users.where((u) => u.isActive).length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.indigoDark, AppColors.indigoLight],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$aktif AKUN AKTIF DARI ${_users.length}',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: Color(0xD9FFFFFF),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${cntRole('mahasantri')} Mahasantri • ${cntRole('dosen')} Dosen',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Admin: ${cntRole('admin')}  •  Bendahara: ${cntRole('bendahara')}  •  Mudir: ${cntRole('mudir')}',
            style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF)),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.onTap});
  final AdminUserItem user;
  final VoidCallback onTap;

  StatusBadge _roleBadge() {
    switch (user.role) {
      case 'admin':
        return const StatusBadge(
          label: 'Admin',
          bgColor: AppColors.softRoseBg,
          fgColor: AppColors.softRoseIcon,
        );
      case 'dosen':
        return const StatusBadge(
          label: 'Dosen',
          bgColor: AppColors.softTealBg,
          fgColor: AppColors.softTealIcon,
        );
      case 'bendahara':
        return const StatusBadge(
          label: 'Bendahara',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
      case 'mudir':
        return const StatusBadge(
          label: 'Mudir',
          bgColor: AppColors.softVioletBg,
          fgColor: AppColors.softVioletIcon,
        );
      default:
        return const StatusBadge(
          label: 'Mahasantri',
          bgColor: AppColors.softBlueBg,
          fgColor: AppColors.softBlueIcon,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inisial = user.namaLengkap.trim().isNotEmpty
        ? user.namaLengkap.trim()[0].toUpperCase()
        : '?';
    final subDetail = user.role == 'mahasantri' && user.hasMahasantriProfile
        ? '${user.mahasantriTakhassusNama ?? '-'} • Sem ${user.semesterAktif ?? '-'} • ${AdminUserItem.statusMahasantriLabel(user.statusMahasantri)}'
        : user.role == 'dosen' && (user.jabatanAkademik ?? '').isNotEmpty
            ? user.jabatanAkademik!
            : (user.email ?? '');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x121D243B),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor:
                  user.isActive ? AppColors.softVioletBg : const Color(0xFFEEF0F6),
              child: Text(
                inisial,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: user.isActive
                      ? AppColors.indigoDark
                      : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.namaLengkap,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    user.identifierText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (subDetail.isNotEmpty)
                    Text(
                      subDetail,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.indigoLight,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _roleBadge(),
                if (!user.isActive) ...[
                  const SizedBox(height: 4),
                  const StatusBadge(
                    label: 'Nonaktif',
                    bgColor: Color(0xFFEEF0F6),
                    fgColor: AppColors.textSecondary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
