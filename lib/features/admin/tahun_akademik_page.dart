import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/tahun_akademik_models.dart';
import '../../services/tahun_akademik_service.dart';
import 'widgets/tahun_akademik_form_sheet.dart';

class TahunAkademikPage extends StatefulWidget {
  const TahunAkademikPage({super.key});

  @override
  State<TahunAkademikPage> createState() => _TahunAkademikPageState();
}

class _TahunAkademikPageState extends State<TahunAkademikPage> {
  final _service = TahunAkademikService();
  bool _loading = true;
  String? _busyId;
  String? _error;
  List<TahunAkademikDetailItem> _items = [];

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
      final list = await _service.fetchAll();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat tahun akademik: $e';
        _loading = false;
      });
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? AppColors.softRoseIcon : AppColors.tealDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openForm([TahunAkademikDetailItem? item]) async {
    final saved = await showTahunAkademikFormSheet(context, item: item);
    if (saved == true && mounted) {
      _snack(
        item == null
            ? 'Tahun akademik berhasil ditambahkan.'
            : 'Tahun akademik berhasil diperbarui.',
      );
      await _load();
    }
  }

  Future<void> _activate(TahunAkademikDetailItem item) async {
    if (_busyId != null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aktifkan Tahun Akademik?'),
        content: Text(
          'Jadikan "${item.nama}" sebagai periode aktif? Periode aktif sebelumnya akan dinonaktifkan otomatis.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(110, 40),
              backgroundColor: AppColors.tealPrimary,
            ),
            child: const Text('Aktifkan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busyId = item.id);
    try {
      await _service.activateTahunAkademik(item.id);
      if (!mounted) return;
      _snack('${item.nama} sekarang menjadi periode aktif.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal mengaktifkan periode: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _delete(TahunAkademikDetailItem item) async {
    if (_busyId != null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tahun Akademik?'),
        content: Text(
          'Hapus "${item.nama}" (${item.kode})? Tindakan ini tidak dapat dibatalkan.',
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

    setState(() => _busyId = item.id);
    try {
      await _service.deleteTahunAkademik(item.id);
      if (!mounted) return;
      _snack('${item.nama} berhasil dihapus.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal menghapus periode: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeList = _items.where((e) => e.isAktif).toList();
    final activeItem = activeList.isNotEmpty ? activeList.first : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Tahun Akademik')),
      floatingActionButton: !_loading && _error == null
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppColors.indigoDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah TA'),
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
                              'PERIODE AKADEMIK AKTIF',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              activeItem?.nama ?? 'Belum Ada TA Aktif',
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              activeItem == null
                                  ? 'Total ${_items.length} periode tercatat • Aktifkan salah satu.'
                                  : '${formatTanggalIndo(activeItem.tanggalMulai)} – '
                                      '${formatTanggalIndo(activeItem.tanggalSelesai)} • '
                                      '${_items.length} periode tercatat',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xEBFFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_items.isEmpty)
                        const EmptyStateView(
                          icon: Icons.date_range_outlined,
                          title: 'Belum Ada Tahun Akademik',
                          message:
                              'Ketuk tombol Tambah TA untuk membuat periode perkuliahan pertama.',
                        )
                      else
                        for (final item in _items) ...[
                          _TahunAkademikCard(
                            item: item,
                            busy: _busyId == item.id,
                            onAction: (act) {
                              if (act == 'activate') _activate(item);
                              if (act == 'edit') _openForm(item);
                              if (act == 'delete') _delete(item);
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

class _TahunAkademikCard extends StatelessWidget {
  const _TahunAkademikCard({
    required this.item,
    required this.busy,
    required this.onAction,
  });

  final TahunAkademikDetailItem item;
  final bool busy;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final krsText = item.hasKrsRange
        ? '${formatTanggalIndo(item.krsMulai)} – ${formatTanggalIndo(item.krsSelesai)}'
        : 'Belum diatur';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: item.isAktif
            ? Border.all(color: const Color(0x6600897B), width: 1.2)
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
                    StatusBadge(
                      label: item.isAktif ? 'Aktif' : 'Nonaktif',
                      bgColor: item.isAktif
                          ? AppColors.softTealBg
                          : const Color(0xFFEEF0F6),
                      fgColor: item.isAktif
                          ? AppColors.softTealIcon
                          : AppColors.textSecondary,
                    ),
                    StatusBadge(
                      label: item.semesterLabel,
                      bgColor: item.semester == 'genap'
                          ? AppColors.softVioletBg
                          : AppColors.softBlueBg,
                      fgColor: item.semester == 'genap'
                          ? AppColors.softVioletIcon
                          : AppColors.softBlueIcon,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.nama,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Kode: ${item.kode} • Tahun mulai: ${item.tahunMulai}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kuliah: ${formatTanggalIndo(item.tanggalMulai)} – '
                  '${formatTanggalIndo(item.tanggalSelesai)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.indigoLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Periode Daftar Kuliah: $krsText',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            PopupMenuButton<String>(
              onSelected: onAction,
              tooltip: 'Aksi',
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.textSecondary,
              ),
              itemBuilder: (_) => [
                if (!item.isAktif)
                  const PopupMenuItem(
                    value: 'activate',
                    child: Text('Jadikan Aktif'),
                  ),
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                if (!item.isAktif)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Hapus',
                      style: TextStyle(color: AppColors.softRoseIcon),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
