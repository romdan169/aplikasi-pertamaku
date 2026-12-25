import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import 'widgets/mata_kuliah_sheet.dart';

class MataKuliahPage extends StatefulWidget {
  const MataKuliahPage({super.key});

  @override
  State<MataKuliahPage> createState() => _MataKuliahPageState();
}

class _MataKuliahPageState extends State<MataKuliahPage> {
  final _service = AdminService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  bool _deleting = false;
  String? _error;
  String _jenisFilter = 'semua';
  int _semFilter = 0;
  List<MataKuliahItem> _items = [];
  List<TakhassusItem> _takhassus = [];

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
        _service.fetchMataKuliah(),
        _service.fetchTakhassus(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = results[0] as List<MataKuliahItem>;
        _takhassus = results[1] as List<TakhassusItem>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data mata kuliah. Coba lagi.';
        _loading = false;
      });
    }
  }

  List<MataKuliahItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((m) {
      if (_jenisFilter == 'wajib' && !m.isWajib) return false;
      if (_jenisFilter == 'pilihan' && m.isWajib) return false;
      if (_semFilter != 0 && m.semesterPaket != _semFilter) return false;
      if (q.isEmpty) return true;
      return m.kodeMk.toLowerCase().contains(q) ||
          m.namaMk.toLowerCase().contains(q) ||
          (m.kitabRujukan ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openForm([MataKuliahItem? item]) async {
    if (_takhassus.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data Takhassus belum tersedia di database.'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final ok = await showMataKuliahSheet(
      context,
      item: item,
      takhassusList: _takhassus,
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            item == null
                ? 'Mata kuliah baru berhasil ditambahkan.'
                : 'Mata kuliah ${item.kodeMk} berhasil diperbarui.',
          ),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    }
  }

  Future<void> _confirmDelete(MataKuliahItem item) async {
    if (_deleting) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Mata Kuliah?'),
        content: Text(
          'Hapus "${item.kodeMk} — ${item.namaMk}" dari kurikulum? '
          'Tindakan ini tidak dapat dibatalkan.',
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

    setState(() => _deleting = true);
    try {
      await _service.deleteMataKuliah(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mata kuliah ${item.kodeMk} dihapus.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      final msg = e.code == '23503'
          ? 'Mata kuliah ini masih dipakai di Jadwal & Kelas. Hapus kelas terkait terlebih dahulu.'
          : 'Gagal menghapus mata kuliah: ${e.message}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus mata kuliah: $e'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final totalSks = list.fold<int>(0, (s, m) => s + m.sks);
    final wajibCount = _items.where((m) => m.isWajib).length;
    final pilihanCount = _items.length - wajibCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Mata Kuliah')),
      floatingActionButton: _loading || _error != null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppColors.indigoDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah MK'),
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
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.indigoDark,
                              AppColors.indigoLight,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'KURIKULUM & MATA KULIAH',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${list.length} Mata Kuliah • $totalSks SKS',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total: ${_items.length} MK  •  Wajib: $wajibCount  •  Pilihan: $pilihanCount',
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
                          hintText: 'Cari kode, nama MK, atau kitab rujukan...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (final f in const [
                            ('semua', 'Semua'),
                            ('wajib', 'Wajib'),
                            ('pilihan', 'Pilihan'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(f.$2),
                                selected: _jenisFilter == f.$1,
                                onSelected: (_) =>
                                    setState(() => _jenisFilter = f.$1),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: const Text('Semua Sem'),
                                selected: _semFilter == 0,
                                onSelected: (_) =>
                                    setState(() => _semFilter = 0),
                              ),
                            ),
                            for (var sem = 1; sem <= 8; sem++)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text('Sem $sem'),
                                  selected: _semFilter == sem,
                                  onSelected: (_) =>
                                      setState(() => _semFilter = sem),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        const EmptyStateView(
                          icon: Icons.menu_book_outlined,
                          title: 'Belum Ada Mata Kuliah',
                          message:
                              'Belum ada mata kuliah pada filter ini. Ketuk Tambah MK untuk menambahkan.',
                        )
                      else
                        for (final item in list) ...[
                          _MataKuliahCard(
                            item: item,
                            onEdit: () => _openForm(item),
                            onDelete: () => _confirmDelete(item),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _MataKuliahCard extends StatelessWidget {
  const _MataKuliahCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final MataKuliahItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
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
                      StatusBadge(
                        label: '${item.kodeMk} • ${item.sks} SKS',
                        bgColor: AppColors.softBlueBg,
                        fgColor: AppColors.softBlueIcon,
                      ),
                      StatusBadge(
                        label: 'Sem ${item.semesterPaket}',
                        bgColor: AppColors.softVioletBg,
                        fgColor: AppColors.softVioletIcon,
                      ),
                      StatusBadge(
                        label: item.isWajib ? 'Wajib' : 'Pilihan',
                        bgColor: item.isWajib
                            ? AppColors.softTealBg
                            : AppColors.softAmberBg,
                        fgColor: item.isWajib
                            ? AppColors.softTealIcon
                            : AppColors.softAmberIcon,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.namaMk,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.takhassusNama,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.indigoLight,
                    ),
                  ),
                  if ((item.kitabRujukan ?? '').isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Kitab: ${item.kitabRujukan}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.indigoLight,
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.softRoseIcon,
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
