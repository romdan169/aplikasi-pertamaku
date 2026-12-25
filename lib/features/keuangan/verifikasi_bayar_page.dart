import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/keuangan_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/keuangan_models.dart';
import '../../models/user_profile.dart';
import '../../services/keuangan_service.dart';
import 'widgets/bukti_preview_sheet.dart';

class VerifikasiBayarPage extends StatefulWidget {
  const VerifikasiBayarPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<VerifikasiBayarPage> createState() => _VerifikasiBayarPageState();
}

class _VerifikasiBayarPageState extends State<VerifikasiBayarPage> {
  final _service = KeuanganService();
  bool _loading = true;
  String? _busyId;
  String? _error;
  String _filter = 'menunggu';
  List<PembayaranItem> _items = [];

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
      final list = await _service.fetchAllPembayaran(
        status: _filter == 'semua' ? null : _filter,
      );
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar pembayaran. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  Future<void> _proses(PembayaranItem item, bool approve) async {
    if (_busyId != null) return;
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _VerifikasiDialog(item: item, approve: approve),
    );
    if (note == null || !mounted) return;

    setState(() => _busyId = item.id);
    try {
      await _service.verifikasiPembayaran(
        pembayaranId: item.id,
        verifikatorId: widget.profile.id,
        status: approve ? 'disetujui' : 'ditolak',
        catatan: note,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve
                ? 'Pembayaran disetujui. Status tagihan tersinkron otomatis.'
                : 'Pembayaran ditolak dan catatan dikirim ke mahasantri.',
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
          content: Text('Gagal memproses verifikasi: $e'),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Verifikasi Pembayaran')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                for (final f in const [
                  ('menunggu', 'Menunggu'),
                  ('disetujui', 'Disetujui'),
                  ('ditolak', 'Ditolak'),
                  ('semua', 'Semua'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _filter == f.$1,
                      onSelected: (_) {
                        if (_filter == f.$1) return;
                        setState(() => _filter = f.$1);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ErrorRetryView(message: _error!, onRetry: _load)
                    : _items.isEmpty
                        ? const EmptyStateView(
                            icon: Icons.verified_outlined,
                            title: 'Tidak Ada Data',
                            message: 'Belum ada pembayaran pada kategori status ini.',
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            color: AppColors.tealPrimary,
                            child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (_, i) {
                                final item = _items[i];
                                return _VerifikasiCard(
                                  item: item,
                                  busy: _busyId == item.id,
                                  onApprove: () => _proses(item, true),
                                  onReject: () => _proses(item, false),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _VerifikasiCard extends StatelessWidget {
  const _VerifikasiCard({
    required this.item,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final PembayaranItem item;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final hasBukti = item.buktiUrl != null && item.buktiUrl!.isNotEmpty;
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
              Expanded(
                child: Text(item.mahasantriNama, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              ),
              KeuanganBadge.pembayaran(item.status),
            ],
          ),
          const SizedBox(height: 3),
          Text(item.tagihanJudul, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(formatRupiah(item.nominalBayar), style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.tealDark)),
              const Spacer(),
              Text('${KeuanganBadge.metodeLabel(item.metodePembayaran)} • ${formatTanggalIndo(item.tanggalBayar)}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ],
          ),
          if (item.catatanMahasantri != null && item.catatanMahasantri!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Catatan: ${item.catatanMahasantri}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.indigoLight)),
          ],
          if (item.catatanVerifikasi != null && item.catatanVerifikasi!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Verifikasi: ${item.catatanVerifikasi}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 10),
          if (hasBukti)
            OutlinedButton.icon(
              onPressed: () => showBuktiPreviewSheet(context, buktiPath: item.buktiUrl!),
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 40)),
              icon: const Icon(Icons.image_outlined, size: 18),
              label: const Text('Lihat Bukti Transfer'),
            ),
          if (item.status == 'menunggu') ...[
            const SizedBox(height: 8),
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

class _VerifikasiDialog extends StatefulWidget {
  const _VerifikasiDialog({required this.item, required this.approve});
  final PembayaranItem item;
  final bool approve;

  @override
  State<_VerifikasiDialog> createState() => _VerifikasiDialogState();
}

class _VerifikasiDialogState extends State<_VerifikasiDialog> {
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
      title: Text(widget.approve ? 'Setujui Pembayaran?' : 'Tolak Pembayaran?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.item.mahasantriNama} • ${formatRupiah(widget.item.nominalBayar)}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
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
