import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/dosen_models.dart';
import '../../models/user_profile.dart';
import '../../services/dosen_service.dart';

class ValidasiKrsPage extends StatefulWidget {
  const ValidasiKrsPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<ValidasiKrsPage> createState() => _ValidasiKrsPageState();
}

class _ValidasiKrsPageState extends State<ValidasiKrsPage> {
  final _service = DosenService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _busyId;
  String? _error;
  String _filter = 'diajukan';
  List<KrsValidasiItem> _items = [];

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
      final list = await _service.fetchKrsForValidasi();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar pengajuan KRS. Coba lagi.';
        _loading = false;
      });
    }
  }

  List<KrsValidasiItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((k) {
      if (_filter != 'semua' && k.status != _filter) return false;
      if (q.isEmpty) return true;
      return k.mahasantriNama.toLowerCase().contains(q) ||
          k.nim.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _validasi(KrsValidasiItem item, bool approve) async {
    if (_busyId != null) return;
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _ValidasiKrsDialog(item: item, approve: approve),
    );
    if (note == null || !mounted) return;

    setState(() => _busyId = item.id);
    try {
      await _service.validasiKrs(
        krsId: item.id,
        dosenId: widget.profile.id,
        approve: approve,
        catatanPembimbing: note,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'KRS ${item.mahasantriNama} disetujui.'
                : 'KRS ${item.mahasantriNama} ditolak.',
          ),
          backgroundColor: approve ? AppColors.tealDark : AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memproses validasi KRS: $e'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final menunggu = _items.where((k) => k.status == 'diajukan').length;
    final disetujui = _items.where((k) => k.status == 'disetujui').length;
    final ditolak = _items.where((k) => k.status == 'ditolak').length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Validasi KRS')),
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
                              AppColors.tealPrimary,
                              AppColors.tealDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'VALIDASI RENCANA STUDI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$menunggu Menunggu Validasi',
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Disetujui: $disetujui  •  Ditolak: $ditolak  •  Total: ${_items.length}',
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
                              ('diajukan', 'Menunggu'),
                              ('disetujui', 'Disetujui'),
                              ('ditolak', 'Ditolak'),
                              ('semua', 'Semua'),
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
                          icon: Icons.assignment_turned_in_outlined,
                          title: 'Tidak Ada KRS',
                          message:
                              'Belum ada pengajuan KRS pada status ini untuk kelas/bimbingan Anda.',
                        )
                      else
                        for (final item in list) ...[
                          _KrsValidasiCard(
                            item: item,
                            busy: _busyId == item.id,
                            onApprove: () => _validasi(item, true),
                            onReject: () => _validasi(item, false),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _KrsValidasiCard extends StatelessWidget {
  const _KrsValidasiCard({
    required this.item,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final KrsValidasiItem item;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final canAct = item.status == 'diajukan';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x121D243B),
            blurRadius: 14,
            offset: Offset(0, 5),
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
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'NIM: ${item.nim}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge.krsStatus(item.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Semester ${item.semesterKe} • ${item.tahunAkademikNama} • '
            '${item.totalSks} SKS (${item.details.length} MK)',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.indigoLight,
            ),
          ),
          if (item.diajukanAt != null && item.diajukanAt!.isNotEmpty)
            Text(
              'Diajukan: ${formatTanggalIndo(item.diajukanAt)}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          if (item.details.isNotEmpty)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 4),
                initiallyExpanded: canAct,
                title: Text(
                  'Daftar Mata Kuliah (${item.details.length})',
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
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${d.kodeMk} • Kelas ${d.namaKelas} • '
                                  '${formatHariLabel(d.hari)}, '
                                  '${formatJamSingkat(d.jamMulai)}–${formatJamSingkat(d.jamSelesai)}',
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
          if (item.catatanPembimbing != null &&
              item.catatanPembimbing!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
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
          if (canAct) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onReject,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      side: const BorderSide(color: AppColors.softRoseIcon),
                    ),
                    child: const Text(
                      'Tolak',
                      style: TextStyle(color: AppColors.softRoseIcon),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: busy ? null : onApprove,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                    ),
                    child: Text(busy ? 'Memproses...' : 'Setujui'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ValidasiKrsDialog extends StatefulWidget {
  const _ValidasiKrsDialog({required this.item, required this.approve});
  final KrsValidasiItem item;
  final bool approve;

  @override
  State<_ValidasiKrsDialog> createState() => _ValidasiKrsDialogState();
}

class _ValidasiKrsDialogState extends State<_ValidasiKrsDialog> {
  final _noteCtrl = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.approve ? 'Setujui KRS?' : 'Tolak Pengajuan KRS?'),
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
            controller: _noteCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: widget.approve
                  ? 'Catatan pembimbing (opsional)'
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
            final text = _noteCtrl.text.trim();
            if (!widget.approve && text.isEmpty) {
              setState(() => _err = 'Isi alasan penolakan.');
              return;
            }
            Navigator.of(context).pop(text);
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
