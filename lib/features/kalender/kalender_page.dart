import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/surat_badge.dart';
import '../../models/surat_models.dart';
import '../../models/user_profile.dart';
import '../../services/surat_service.dart';
import 'kalender_form_sheet.dart';

class KalenderPage extends StatefulWidget {
  const KalenderPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<KalenderPage> createState() => _KalenderPageState();
}

class _KalenderPageState extends State<KalenderPage> {
  final _service = SuratService();
  bool _loading = true;
  String? _error;
  String _filter = 'semua';
  List<KalenderAkademikItem> _items = [];

  bool get _isAdmin => widget.profile.role.dbValue == 'admin';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.fetchKalender();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat kalender akademik. Coba lagi.';
        _loading = false;
      });
    }
  }

  List<KalenderAkademikItem> get _filtered => _filter == 'semua'
      ? _items
      : _items.where((k) => k.kategori == _filter).toList();

  Future<void> _openForm([KalenderAkademikItem? existing]) async {
    final ok = await showKalenderFormSheet(
      context,
      userId: widget.profile.id,
      existing: existing,
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(existing == null ? 'Agenda ditambahkan.' : 'Agenda diperbarui.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    }
  }

  Future<void> _confirmDelete(KalenderAkademikItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Agenda?'),
        content: Text('Agenda "${item.judulKegiatan}" akan dihapus dari kalender akademik.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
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
    try {
      await _service.deleteKalender(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agenda dihapus.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus agenda: $e'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Kalender Akademik')),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppColors.tealPrimary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah'),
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
                    padding: EdgeInsets.fromLTRB(16, 14, 16, _isAdmin ? 88 : 28),
                    children: [
                      _buildSummary(),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final f in const [
                              ('semua', 'Semua'),
                              ('akademik', 'Akademik'),
                              ('perkuliahan', 'Perkuliahan'),
                              ('ujian', 'Ujian'),
                              ('libur', 'Libur'),
                              ('kegiatan', 'Kegiatan'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(f.$2),
                                  selected: _filter == f.$1,
                                  onSelected: (_) => setState(() => _filter = f.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        const EmptyStateView(
                          icon: Icons.event_note_outlined,
                          title: 'Belum Ada Agenda',
                          message: 'Belum ada jadwal kegiatan akademik pada kategori ini.',
                        )
                      else
                        for (final item in list) ...[
                          _KalenderCard(
                            item: item,
                            isAdmin: _isAdmin,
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

  Widget _buildSummary() {
    final aktif = _items.where((k) => k.isBerlangsung).length;
    final datang = _items.where((k) => k.isAkanDatang).length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.indigoDark, AppColors.indigoLight]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AGENDA AKADEMIK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF))),
                const SizedBox(height: 4),
                Text('${_items.length} Kegiatan Terjadwal', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 4),
                Text('Berlangsung: $aktif  •  Akan datang: $datang', style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF))),
              ],
            ),
          ),
          const Icon(Icons.calendar_month_outlined, size: 40, color: Color(0xB3FFFFFF)),
        ],
      ),
    );
  }
}

class _KalenderCard extends StatelessWidget {
  const _KalenderCard({
    required this.item,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  final KalenderAkademikItem item;
  final bool isAdmin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

  @override
  Widget build(BuildContext context) {
    final dt = DateTime.tryParse(item.tanggalMulai);
    final accent = SuratBadge.kategoriColor(item.kategori);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                Text(dt == null ? '-' : '${dt.day}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: accent)),
                Text(dt == null ? '' : _months[dt.month - 1], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SuratBadge.kategoriKalender(item.kategori),
                    if (item.isBerlangsung)
                      const StatusBadge(label: 'Berlangsung', bgColor: AppColors.softTealBg, fgColor: AppColors.softTealIcon),
                  ],
                ),
                const SizedBox(height: 6),
                Text(item.judulKegiatan, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(item.rentangTanggal, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (item.deskripsi != null && item.deskripsi!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(item.deskripsi!, style: const TextStyle(fontSize: 12, color: AppColors.indigoLight)),
                ],
              ],
            ),
          ),
          if (isAdmin)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.indigoLight),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.softRoseIcon),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
