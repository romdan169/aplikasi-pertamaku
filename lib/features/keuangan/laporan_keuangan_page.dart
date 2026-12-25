import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/keuangan_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../models/keuangan_models.dart';
import '../../models/user_profile.dart';
import '../../services/keuangan_service.dart';
import 'widgets/bukti_preview_sheet.dart';

class LaporanKeuanganPage extends StatefulWidget {
  const LaporanKeuanganPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<LaporanKeuanganPage> createState() => _LaporanKeuanganPageState();
}

class _LaporanKeuanganPageState extends State<LaporanKeuanganPage> {
  final _service = KeuanganService();
  bool _loading = true;
  String? _error;
  List<TagihanItem> _tagihan = [];
  List<PembayaranItem> _approved = [];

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
      final fTagihan = _service.fetchAllTagihan();
      final fBayar = _service.fetchAllPembayaran(status: 'disetujui');
      final tagihan = await fTagihan;
      final bayar = await fBayar;
      if (!mounted) return;
      setState(() {
        _tagihan = tagihan;
        _approved = bayar;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat laporan keuangan. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Laporan Keuangan')),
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
                      _buildHero(),
                      const SizedBox(height: 14),
                      _buildStatusBreakdown(),
                      const SizedBox(height: 14),
                      _buildMetodeBreakdown(),
                      const SizedBox(height: 14),
                      _buildJenisBreakdown(),
                      const SizedBox(height: 14),
                      _buildRecentPayments(),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHero() {
    final total = _tagihan.fold<double>(0, (s, e) => s + e.nominal);
    final masuk = _tagihan.fold<double>(0, (s, e) => s + e.nominalTerbayar);
    final sisa = _tagihan.fold<double>(0, (s, e) => s + (e.isLunas ? 0 : e.sisa));
    final ratio = total <= 0 ? 0.0 : (masuk / total).clamp(0, 1).toDouble();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.tealPrimary, AppColors.tealDark]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x2800695C), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: Text('REALISASI PEMBAYARAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF)))),
              Text('${(ratio * 100).toStringAsFixed(0)}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 4),
          Text(formatRupiah(masuk), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: const Color(0x38FFFFFF),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
          const SizedBox(height: 10),
          Text('Ditagihkan: ${formatRupiah(total)}  •  Piutang: ${formatRupiah(sisa)}', style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF))),
        ],
      ),
    );
  }

  Widget _sectionCard(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _kvRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: valueColor ?? AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildStatusBreakdown() {
    int cnt(String st) => _tagihan.where((t) => t.status == st).length;
    return _sectionCard(
      'Ringkasan Status Tagihan (${_tagihan.length})',
      Column(
        children: [
          _kvRow('Lunas', '${cnt('lunas')} tagihan', valueColor: AppColors.softTealIcon),
          _kvRow('Sebagian', '${cnt('sebagian')} tagihan', valueColor: AppColors.softBlueIcon),
          _kvRow('Menunggu Verifikasi', '${cnt('menunggu_verifikasi')} tagihan', valueColor: AppColors.softAmberIcon),
          _kvRow('Belum Bayar', '${cnt('belum_bayar')} tagihan', valueColor: AppColors.softRoseIcon),
          _kvRow('Dispensasi', '${cnt('dispensasi')} tagihan', valueColor: AppColors.softVioletIcon),
        ],
      ),
    );
  }

  Widget _buildMetodeBreakdown() {
    final map = <String, double>{};
    for (final p in _approved) {
      map[p.metodePembayaran] = (map[p.metodePembayaran] ?? 0) + p.nominalBayar;
    }
    return _sectionCard(
      'Pemasukan per Metode',
      map.isEmpty
          ? const Text('Belum ada pembayaran yang disetujui.', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))
          : Column(
              children: map.entries
                  .map((e) => _kvRow(KeuanganBadge.metodeLabel(e.key), formatRupiah(e.value)))
                  .toList(),
            ),
    );
  }

  Widget _buildJenisBreakdown() {
    final map = <String, ({double ditagih, double dibayar})>{};
    for (final t in _tagihan) {
      final key = t.jenisNama ?? t.jenisKode ?? 'Lainnya';
      final prev = map[key] ?? (ditagih: 0.0, dibayar: 0.0);
      map[key] = (ditagih: prev.ditagih + t.nominal, dibayar: prev.dibayar + t.nominalTerbayar);
    }
    return _sectionCard(
      'Rekap per Jenis Tagihan',
      map.isEmpty
          ? const Text('Belum ada data tagihan.', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))
          : Column(
              children: map.entries
                  .map((e) => _kvRow(e.key, '${formatRupiah(e.value.dibayar)} / ${formatRupiah(e.value.ditagih)}'))
                  .toList(),
            ),
    );
  }

  Widget _buildRecentPayments() {
    final recent = _approved.take(10).toList();
    return _sectionCard(
      'Pembayaran Disetujui Terbaru',
      recent.isEmpty
          ? const Text('Belum ada transaksi terverifikasi.', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))
          : Column(
              children: [
                for (final p in recent)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.mahasantriNama, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                              Text('${p.tagihanJudul} • ${formatTanggalIndo(p.tanggalBayar)}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(formatRupiah(p.nominalBayar), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.tealDark)),
                            if (p.buktiUrl != null && p.buktiUrl!.isNotEmpty)
                              TextButton(
                                onPressed: () => showBuktiPreviewSheet(context, buktiPath: p.buktiUrl!),
                                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 24)),
                                child: const Text('Bukti', style: TextStyle(fontSize: 11.5)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
