import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/pengumuman_models.dart';
import '../../models/user_profile.dart';
import '../../services/pengumuman_service.dart';
import 'widgets/pengumuman_detail_sheet.dart';
import 'widgets/pengumuman_form_sheet.dart';

class PengumumanPage extends StatefulWidget {
  const PengumumanPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<PengumumanPage> createState() => _PengumumanPageState();
}

class _PengumumanPageState extends State<PengumumanPage> {
  final _service = PengumumanService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String _filter = 'semua';
  List<PengumumanItem> _items = [];

  bool get _canManage {
    final r = widget.profile.role.dbValue;
    return r == 'admin' || r == 'mudir';
  }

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
      final list = await _service.fetchPengumuman();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat pengumuman: $e';
        _loading = false;
      });
    }
  }

  List<PengumumanItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((it) {
      if (_filter == 'draft' && it.isPublished) return false;
      if (_filter != 'semua' &&
          _filter != 'draft' &&
          it.kategori != _filter) {
        return false;
      }
      if (q.isEmpty) return true;
      return it.judul.toLowerCase().contains(q) ||
          it.isi.toLowerCase().contains(q) ||
          (it.namaPembuat ?? '').toLowerCase().contains(q);
    }).toList();
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? AppColors.softRoseIcon : AppColors.tealDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openForm([PengumumanItem? item]) async {
    final ok = await showPengumumanFormSheet(
      context,
      item: item,
      userId: widget.profile.id,
    );
    if (ok == true && mounted) {
      _showSnack(
        item == null
            ? 'Pengumuman berhasil ditambahkan.'
            : 'Pengumuman berhasil diperbarui.',
      );
      await _load();
    }
  }

  Future<void> _openDetail(PengumumanItem item) async {
    final action = await showPengumumanDetailSheet(
      context,
      item: item,
      canManage: _canManage,
    );
    if (!mounted || action == null) return;
    if (action == PengumumanDetailAction.edit) {
      await _openForm(item);
    } else if (action == PengumumanDetailAction.delete) {
      await _confirmDelete(item);
    }
  }

  Future<void> _togglePin(PengumumanItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.togglePin(item.id, !item.isPinned);
      if (!mounted) return;
      _showSnack(
        !item.isPinned
            ? 'Pengumuman disematkan di atas.'
            : 'Sematan pengumuman dilepas.',
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal mengubah sematan: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _togglePublish(PengumumanItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.togglePublish(item.id, !item.isPublished);
      if (!mounted) return;
      _showSnack(
        !item.isPublished
            ? 'Pengumuman dipublikasikan.'
            : 'Pengumuman dipindahkan ke Draft.',
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal mengubah status publikasi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete(PengumumanItem item) async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengumuman?'),
        content: Text(
          'Hapus "${item.judul}"? Tindakan ini tidak dapat dibatalkan.',
        ),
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.deletePengumuman(item.id);
      if (!mounted) return;
      _showSnack('Pengumuman berhasil dihapus.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal menghapus pengumuman: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final pinned = _items.where((e) => e.isPinned).length;
    final published = _items.where((e) => e.isPublished).length;
    final draft = _items.length - published;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Pengumuman')),
      floatingActionButton: _canManage && !_loading && _error == null
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppColors.violetDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Buat Baru'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.tealPrimary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      14,
                      16,
                      _canManage ? 92 : 28,
                    ),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.violetDark,
                              AppColors.violetLight,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'INFORMASI & PENGUMUMAN KAMPUS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_items.length} Pengumuman',
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _canManage
                                  ? 'Publik: $published  •  Draft: $draft  •  Disematkan: $pinned'
                                  : 'Disematkan: $pinned  •  Ketuk kartu untuk membaca detail',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xEBFFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari judul atau isi pengumuman...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: const Text('Semua'),
                                selected: _filter == 'semua',
                                onSelected: (_) =>
                                    setState(() => _filter = 'semua'),
                              ),
                            ),
                            for (final k in kPengumumanKategori)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(PengumumanItem.kategoriLabel(k)),
                                  selected: _filter == k,
                                  onSelected: (_) =>
                                      setState(() => _filter = k),
                                ),
                              ),
                            if (_canManage)
                              ChoiceChip(
                                label: const Text('Draft'),
                                selected: _filter == 'draft',
                                onSelected: (_) =>
                                    setState(() => _filter = 'draft'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        EmptyStateView(
                          icon: Icons.campaign_outlined,
                          title: 'Belum Ada Pengumuman',
                          message: _canManage
                              ? 'Belum ada pengumuman pada filter ini. Ketuk Buat Baru untuk menambahkan.'
                              : 'Belum ada pengumuman terbaru untuk peran Anda.',
                        )
                      else
                        for (final item in list) ...[
                          _PengumumanCard(
                            item: item,
                            canManage: _canManage,
                            onTap: () => _openDetail(item),
                            onMenu: (act) {
                              if (act == 'pin') _togglePin(item);
                              if (act == 'pub') _togglePublish(item);
                              if (act == 'edit') _openForm(item);
                              if (act == 'del') _confirmDelete(item);
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _PengumumanCard extends StatelessWidget {
  const _PengumumanCard({
    required this.item,
    required this.canManage,
    required this.onTap,
    required this.onMenu,
  });

  final PengumumanItem item;
  final bool canManage;
  final VoidCallback onTap;
  final ValueChanged<String> onMenu;

  @override
  Widget build(BuildContext context) {
    final author = (item.namaPembuat ?? '').isNotEmpty
        ? item.namaPembuat!
        : 'Pengelola Kampus';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: EdgeInsets.fromLTRB(14, 14, canManage ? 6 : 14, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: item.isPinned
              ? Border.all(color: const Color(0x66B4690E), width: 1.1)
              : null,
          boxShadow: const [
            BoxShadow(
              color: Color(0x121D243B),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      buildPengumumanKategoriBadge(item.kategori),
                      if (item.isPinned)
                        const StatusBadge(
                          label: 'Disematkan',
                          bgColor: AppColors.softAmberBg,
                          fgColor: AppColors.softAmberIcon,
                        ),
                      if (!item.isPublished)
                        const StatusBadge(
                          label: 'Draft',
                          bgColor: Color(0xFFEEF0F6),
                          fgColor: AppColors.textSecondary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.judul,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.isi,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${formatTanggalIndo(item.tanggalTampil)} • $author',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.indigoLight,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if ((item.lampiranUrl ?? '').trim().isNotEmpty)
                        const Icon(
                          Icons.link_rounded,
                          size: 16,
                          color: AppColors.softBlueIcon,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (canManage)
              PopupMenuButton<String>(
                onSelected: onMenu,
                tooltip: 'Aksi',
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.textSecondary,
                ),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'pin',
                    child: Text(item.isPinned ? 'Lepas Sematan' : 'Sematkan'),
                  ),
                  PopupMenuItem(
                    value: 'pub',
                    child: Text(
                      item.isPublished ? 'Jadikan Draft' : 'Publikasikan',
                    ),
                  ),
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(
                    value: 'del',
                    child: Text(
                      'Hapus',
                      style: TextStyle(color: AppColors.softRoseIcon),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
