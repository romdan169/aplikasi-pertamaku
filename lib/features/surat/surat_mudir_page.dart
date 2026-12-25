import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/surat_badge.dart';
import '../../models/surat_models.dart';
import '../../models/user_profile.dart';
import '../../services/surat_service.dart';
import 'widgets/file_preview_sheet.dart';

class SuratMudirPage extends StatefulWidget {
  const SuratMudirPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<SuratMudirPage> createState() => _SuratMudirPageState();
}

class _SuratMudirPageState extends State<SuratMudirPage> {
  final _service = SuratService();
  bool _loading = true;
  String? _busyId;
  String? _error;
  String _filter = 'perlu';
  List<PengajuanSuratItem> _items = [];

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
      final list = await _service.fetchAllSurat();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar otorisasi surat. Coba lagi.';
        _loading = false;
      });
    }
  }

  List<PengajuanSuratItem> get _filtered => _items.where((s) {
        if (_filter == 'perlu') return s.status == 'diajukan' || s.status == 'diproses';
        if (_filter == 'semua') return true;
        return s.status == _filter;
      }).toList();

  Future<void> _otorisasi(PengajuanSuratItem item, bool approve) async {
    if (_busyId != null) return;
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _OtorisasiDialog(item: item, approve: approve),
    );
    if (note == null || !mounted) return;

    setState(() => _busyId = item.id);
    try {
      await _service.otorisasiSuratMudir(
        suratId: item.id,
        mudirId: widget.profile.id,
        approve: approve,
        catatanAdmin: note,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Surat berhasil disetujui Mudir.'
                : 'Pengajuan surat ditolak.',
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
          content: Text('Gagal memproses otorisasi: $e'),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Otorisasi Surat')),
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
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final f in const [
                              ('perlu', 'Perlu Otorisasi'),
                              ('disetujui', 'Disetujui'),
                              ('selesai', 'Selesai'),
                              ('ditolak', 'Ditolak'),
                              ('semua', 'Semua'),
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
                          icon: Icons.verified_outlined,
                          title: 'Tidak Ada Antrean',
                          message: 'Belum ada surat pada kategori status ini.',
                        )
                      else
                        for (final item in list) ...[
                          _MudirSuratCard(
                            item: item,
                            busy: _busyId == item.id,
                            onApprove: () => _otorisasi(item, true),
                            onReject: () => _otorisasi(item, false),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummary() {
    final perlu = _items.where((s) => s.status == 'diajukan' || s.status == 'diproses').length;
    final setuju = _items.where((s) => s.status == 'disetujui').length;
    final selesai = _items.where((s) => s.status == 'selesai').length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.tealPrimary, AppColors.tealDark]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('OTORISASI PIMPINAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF))),
          const SizedBox(height: 4),
          Text('$perlu Menunggu Persetujuan', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Disetujui: $setuju  •  Selesai: $selesai  •  Total: ${_items.length}', style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF))),
        ],
      ),
    );
  }
}

class _MudirSuratCard extends StatelessWidget {
  const _MudirSuratCard({
    required this.item,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final PengajuanSuratItem item;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final canAct = item.status == 'diajukan' || item.status == 'diproses';
    final hasLampiran = item.lampiranUrl != null && item.lampiranUrl!.isNotEmpty;
    final hasHasil = item.fileHasilUrl != null && item.fileHasilUrl!.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 14, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(item.mahasantriNama, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary))),
              SuratBadge.status(item.status),
            ],
          ),
          const SizedBox(height: 2),
          Text('${item.displayJudul} • ${formatTanggalIndo(item.createdAt)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.indigoLight)),
          if (item.nomorSurat != null && item.nomorSurat!.isNotEmpty)
            Text('No: ${item.nomorSurat}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.tealDark)),
          const SizedBox(height: 6),
          Text(item.keperluan, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35)),
          if (item.rentangIzin.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Tanggal izin: ${item.rentangIzin}', style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
          ],
          if (item.catatanAdmin != null && item.catatanAdmin!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Catatan: ${item.catatanAdmin}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textSecondary)),
          ],
          if (hasLampiran || hasHasil) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (hasLampiran)
                  OutlinedButton.icon(
                    onPressed: () => showSuratFileSheet(context, bucket: SuratService.lampiranBucket, filePath: item.lampiranUrl!, title: 'Lampiran Mahasantri'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                    icon: const Icon(Icons.attach_file_rounded, size: 16),
                    label: const Text('Lihat Lampiran', style: TextStyle(fontSize: 12.5)),
                  ),
                if (hasHasil)
                  OutlinedButton.icon(
                    onPressed: () => showSuratFileSheet(context, bucket: SuratService.hasilBucket, filePath: item.fileHasilUrl!, title: 'Dokumen Hasil Surat'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('Lihat Hasil', style: TextStyle(fontSize: 12.5)),
                  ),
              ],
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
                    child: const Text('Tolak', style: TextStyle(color: AppColors.softRoseIcon)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: busy ? null : onApprove,
                    style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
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

class _OtorisasiDialog extends StatefulWidget {
  const _OtorisasiDialog({required this.item, required this.approve});
  final PengajuanSuratItem item;
  final bool approve;

  @override
  State<_OtorisasiDialog> createState() => _OtorisasiDialogState();
}

class _OtorisasiDialogState extends State<_OtorisasiDialog> {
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
      title: Text(widget.approve ? 'Setujui Surat?' : 'Tolak Pengajuan Surat?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.item.mahasantriNama} — ${widget.item.displayJudul}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: widget.approve ? 'Catatan (opsional)' : 'Alasan penolakan (wajib)',
              errorText: _err,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Batal')),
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
            backgroundColor: widget.approve ? AppColors.tealPrimary : AppColors.softRoseIcon,
          ),
          child: Text(widget.approve ? 'Setujui' : 'Tolak'),
        ),
      ],
    );
  }
}
