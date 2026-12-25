import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_models.dart';
import '../../models/mudir_admin_models.dart';
import '../../models/user_profile.dart';
import '../../services/admin_service.dart';
import '../../services/mudir_admin_service.dart';

class KelolaKrsPage extends StatefulWidget {
  const KelolaKrsPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<KelolaKrsPage> createState() => _KelolaKrsPageState();
}

class _KelolaKrsPageState extends State<KelolaKrsPage> {
  final _adminService = AdminService();
  final _service = MudirAdminService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  bool _initialized = false;
  String? _busyId;
  String? _error;
  String _selectedTaId = 'semua';
  String _statusFilter = 'semua';
  List<TahunAkademikItem> _taList = [];
  List<AdminKrsItem> _items = [];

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
      final taList = await _adminService.fetchTahunAkademik();
      var selTa = _selectedTaId;
      if (!_initialized) {
        final active = taList.where((t) => t.isAktif).toList();
        selTa = active.isNotEmpty ? active.first.id : 'semua';
        _initialized = true;
      } else if (selTa != 'semua' && !taList.any((t) => t.id == selTa)) {
        selTa = 'semua';
      }
      final list = await _service.fetchAllKrs(taId: selTa);
      if (!mounted) return;
      setState(() {
        _taList = taList;
        _selectedTaId = selTa;
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data KRS: $e';
        _loading = false;
      });
    }
  }

  List<AdminKrsItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((k) {
      if (_statusFilter != 'semua' && k.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      return k.mahasantriNama.toLowerCase().contains(q) ||
          k.nim.toLowerCase().contains(q);
    }).toList();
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

  Future<void> _setStatus(AdminKrsItem item, String newStatus) async {
    if (_busyId != null) return;
    final needsDialog = newStatus == 'disetujui' || newStatus == 'ditolak';
    String? note = item.catatanPembimbing;
    if (needsDialog) {
      final res = await showDialog<String>(
        context: context,
        builder: (_) => _AdminKrsNoteDialog(
          item: item,
          approve: newStatus == 'disetujui',
        ),
      );
      if (res == null || !mounted) return;
      note = res;
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Kembalikan ke Draft?'),
          content: Text(
            'KRS ${item.mahasantriNama} akan dikembalikan ke status Draft sehingga mahasantri dapat mengubah mata kuliahnya kembali.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 40)),
              child: const Text('Kembalikan'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    setState(() => _busyId = item.id);
    try {
      await _service.updateKrsStatus(
        krsId: item.id,
        status: newStatus,
        adminId: widget.profile.id,
        catatanPembimbing: note,
      );
      if (!mounted) return;
      final label = newStatus == 'disetujui'
          ? 'disetujui'
          : newStatus == 'ditolak'
              ? 'ditolak'
              : 'dikembalikan ke Draft';
      _snack('KRS ${item.mahasantriNama} $label.');
      await _load();
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal mengubah status KRS: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _deleteKrs(AdminKrsItem item) async {
    if (_busyId != null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Data KRS?'),
        content: Text(
          'Hapus KRS ${item.mahasantriNama} (${item.tahunAkademikNama}) beserta daftar mata kuliah di dalamnya?',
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
      await _service.deleteKrs(item.id);
      if (!mounted) return;
      _snack('KRS ${item.mahasantriNama} berhasil dihapus.');
      await _load();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      final msg = e.code == '23503'
          ? 'KRS ini sudah memiliki data nilai sehingga tidak dapat dihapus.'
          : 'Gagal menghapus KRS: ${e.message}';
      _snack(msg, isError: true);
    } catch (e) {
      if (!mounted) return;
      _snack('Gagal menghapus KRS: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final diajukan = _items.where((k) => k.status == 'diajukan').length;
    final disetujui = _items.where((k) => k.status == 'disetujui').length;
    final draft = _items.where((k) => k.status == 'draft').length;
    final ditolak = _items.where((k) => k.status == 'ditolak').length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Kelola KRS')),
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
                              'ADMINISTRASI RENCANA STUDI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_items.length} KRS Terdaftar',
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Diajukan: $diajukan  •  Disetujui: $disetujui  •  Draft: $draft  •  Ditolak: $ditolak',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xEBFFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedTaId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Filter Tahun Akademik',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'semua',
                            child: Text('Semua Tahun Akademik'),
                          ),
                          for (final t in _taList)
                            DropdownMenuItem(
                              value: t.id,
                              child: Text(
                                t.isAktif ? '${t.nama} (Aktif)' : t.nama,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null && v != _selectedTaId) {
                            setState(() => _selectedTaId = v);
                            _load();
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari nama atau NIM mahasantri...',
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
                              ('diajukan', 'Diajukan'),
                              ('disetujui', 'Disetujui'),
                              ('draft', 'Draft'),
                              ('ditolak', 'Ditolak'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(f.$2),
                                  selected: _statusFilter == f.$1,
                                  onSelected: (_) =>
                                      setState(() => _statusFilter = f.$1),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        const EmptyStateView(
                          icon: Icons.assignment_outlined,
                          title: 'Tidak Ada Data KRS',
                          message:
                              'Belum ada KRS pada Tahun Akademik atau filter status ini.',
                        )
                      else
                        for (final item in list) ...[
                          _AdminKrsCard(
                            item: item,
                            busy: _busyId == item.id,
                            onAction: (act) {
                              if (act == 'approve') _setStatus(item, 'disetujui');
                              if (act == 'reject') _setStatus(item, 'ditolak');
                              if (act == 'draft') _setStatus(item, 'draft');
                              if (act == 'delete') _deleteKrs(item);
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

class _AdminKrsCard extends StatelessWidget {
  const _AdminKrsCard({
    required this.item,
    required this.busy,
    required this.onAction,
  });

  final AdminKrsItem item;
  final bool busy;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.mahasantriNama,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'NIM: ${item.nim} • Sem ${item.semesterKe}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge.krsStatus(item.status),
              if (busy)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                PopupMenuButton<String>(
                  onSelected: onAction,
                  itemBuilder: (_) => [
                    if (item.status != 'disetujui')
                      const PopupMenuItem(
                        value: 'approve',
                        child: Text('Setujui KRS'),
                      ),
                    if (item.status != 'ditolak')
                      const PopupMenuItem(
                        value: 'reject',
                        child: Text('Tolak KRS'),
                      ),
                    if (item.status != 'draft')
                      const PopupMenuItem(
                        value: 'draft',
                        child: Text('Kembalikan ke Draft'),
                      ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Hapus KRS',
                        style: TextStyle(color: AppColors.softRoseIcon),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              '${item.tahunAkademikNama} • ${item.totalSks} SKS (${item.details.length} MK)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.indigoLight,
              ),
            ),
          ),
          if (item.disetujuiOlehNama != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text(
                'Disetujui: ${item.disetujuiOlehNama}'
                '${item.disetujuiAt != null ? ' (${formatTanggalIndo(item.disetujuiAt)})' : ''}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          if (item.details.isNotEmpty)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.only(right: 8),
                childrenPadding: const EdgeInsets.only(right: 8, bottom: 4),
                title: Text(
                  'Lihat ${item.details.length} Mata Kuliah',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                children: [
                  for (final d in item.details)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.namaMk,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${d.kodeMk} • Kelas ${d.namaKelas} • ${d.jadwalText}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${d.sks} SKS',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.indigoDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if ((item.catatanPembimbing ?? '').isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 6, right: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.softBlueBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Catatan: ${item.catatanPembimbing}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.softBlueIcon,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminKrsNoteDialog extends StatefulWidget {
  const _AdminKrsNoteDialog({required this.item, required this.approve});
  final AdminKrsItem item;
  final bool approve;

  @override
  State<_AdminKrsNoteDialog> createState() => _AdminKrsNoteDialogState();
}

class _AdminKrsNoteDialogState extends State<_AdminKrsNoteDialog> {
  final _ctrl = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.approve ? 'Setujui KRS?' : 'Tolak KRS?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.item.mahasantriNama} • ${widget.item.totalSks} SKS',
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ctrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: widget.approve
                  ? 'Catatan (opsional)'
                  : 'Alasan penolakan (wajib)',
              errorText: _err,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            final t = _ctrl.text.trim();
            if (!widget.approve && t.isEmpty) {
              setState(() => _err = 'Isi alasan penolakan.');
              return;
            }
            Navigator.of(context).pop(t);
          },
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(100, 40),
            backgroundColor:
                widget.approve ? AppColors.tealPrimary : AppColors.softRoseIcon,
          ),
          child: Text(widget.approve ? 'Setujui' : 'Tolak'),
        ),
      ],
    );
  }
}
