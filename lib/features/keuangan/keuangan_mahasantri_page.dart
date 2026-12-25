import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/keuangan_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/keuangan_models.dart';
import '../../models/user_profile.dart';
import '../../services/keuangan_service.dart';
import 'widgets/bukti_preview_sheet.dart';
import 'widgets/upload_bayar_sheet.dart';

class KeuanganMahasantriPage extends StatefulWidget {
  const KeuanganMahasantriPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<KeuanganMahasantriPage> createState() => _KeuanganMahasantriPageState();
}

class _KeuanganMahasantriPageState extends State<KeuanganMahasantriPage> {
  final _service = KeuanganService();
  bool _loading = true;
  String? _error;
  List<TagihanItem> _tagihan = [];
  Map<String, List<PembayaranItem>> _bayarByTagihan = {};
  String _filter = 'semua';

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
      final results = await Future.wait([
        _service.fetchTagihanByMahasantri(widget.profile.id),
        _service.fetchPembayaranByMahasantri(widget.profile.id),
      ]);
      if (!mounted) return;
      final grouped = <String, List<PembayaranItem>>{};
      for (final p in results[1] as List<PembayaranItem>) {
        grouped.putIfAbsent(p.tagihanId, () => []).add(p);
      }
      setState(() {
        _tagihan = results[0] as List<TagihanItem>;
        _bayarByTagihan = grouped;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data keuangan. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  List<TagihanItem> get _filtered => _tagihan.where((t) {
        if (_filter == 'belum') return !t.isLunas;
        if (_filter == 'menunggu') return t.status == 'menunggu_verifikasi';
        if (_filter == 'lunas') return t.isLunas;
        return true;
      }).toList();

  Future<void> _openUpload(TagihanItem item) async {
    final sent = await showUploadBayarSheet(
      context,
      tagihan: item,
      mahasantriId: widget.profile.id,
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bukti pembayaran terkirim! Menunggu verifikasi Bendahara.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Keuangan & SPP')),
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
                      _buildSummaryCard(),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final f in const [
                              ('semua', 'Semua'),
                              ('belum', 'Belum Lunas'),
                              ('menunggu', 'Menunggu'),
                              ('lunas', 'Lunas'),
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
                      if (items.isEmpty)
                        const EmptyStateView(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'Tidak Ada Tagihan',
                          message: 'Belum ada tagihan pada kategori ini.',
                        )
                      else
                        for (final item in items) ...[
                          _TagihanMahasantriCard(
                            item: item,
                            riwayat: _bayarByTagihan[item.id] ?? const [],
                            onBayar: () => _openUpload(item),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummaryCard() {
    final total = _tagihan.fold<double>(0, (s, e) => s + e.nominal);
    final bayar = _tagihan.fold<double>(0, (s, e) => s + e.nominalTerbayar);
    final sisa = _tagihan.fold<double>(0, (s, e) => s + (e.isLunas ? 0 : e.sisa));
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.indigoDark, AppColors.indigoLight],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x281F3585), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SISA TAGIHAN AKTIF', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF))),
          const SizedBox(height: 4),
          Text(formatRupiah(sisa), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text('Total: ${formatRupiah(total)}', style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF)))),
              Text('Terbayar: ${formatRupiah(bayar)}', style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF))),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagihanMahasantriCard extends StatelessWidget {
  const _TagihanMahasantriCard({
    required this.item,
    required this.riwayat,
    required this.onBayar,
  });

  final TagihanItem item;
  final List<PembayaranItem> riwayat;
  final VoidCallback onBayar;

  @override
  Widget build(BuildContext context) {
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
              if (item.jenisKode != null) ...[
                StatusBadge(label: item.jenisKode!, bgColor: AppColors.softBlueBg, fgColor: AppColors.softBlueIcon),
                const SizedBox(width: 6),
              ],
              const Spacer(),
              KeuanganBadge.tagihan(item.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.judul, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text('Jatuh tempo: ${formatTanggalIndo(item.jatuhTempo)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: item.progress,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: const Color(0xFFEEF0F6),
            valueColor: AlwaysStoppedAnimation<Color>(item.isLunas ? AppColors.tealPrimary : AppColors.indigoLight),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text('Terbayar ${formatRupiah(item.nominalTerbayar)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
              Text('Sisa ${formatRupiah(item.sisa)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ],
          ),
          if (item.canBayar) ...[
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onBayar,
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text('Bayar / Upload Bukti'),
            ),
          ],
          if (riwayat.isNotEmpty) ...[
            const Divider(height: 20),
            const Text('Riwayat Pembayaran', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            for (final p in riwayat) _RiwayatRow(item: p),
          ],
        ],
      ),
    );
  }
}

class _RiwayatRow extends StatelessWidget {
  const _RiwayatRow({required this.item});
  final PembayaranItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${formatRupiah(item.nominalBayar)} • ${KeuanganBadge.metodeLabel(item.metodePembayaran)}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                Text(formatTanggalIndo(item.tanggalBayar), style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                if (item.catatanVerifikasi != null && item.catatanVerifikasi!.isNotEmpty)
                  Text('Catatan: ${item.catatanVerifikasi}', style: const TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: AppColors.indigoLight)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              KeuanganBadge.pembayaran(item.status),
              if (item.buktiUrl != null && item.buktiUrl!.isNotEmpty)
                TextButton(
                  onPressed: () => showBuktiPreviewSheet(context, buktiPath: item.buktiUrl!),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 28)),
                  child: const Text('Lihat Bukti', style: TextStyle(fontSize: 11.5)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
