import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/user_profile.dart';
import '../../services/keuangan_service.dart';
import 'jenis_tagihan_page.dart';
import 'kelola_tagihan_page.dart';
import 'laporan_keuangan_page.dart';
import 'verifikasi_bayar_page.dart';

class KeuanganAdminHubPage extends StatefulWidget {
  const KeuanganAdminHubPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<KeuanganAdminHubPage> createState() => _KeuanganAdminHubPageState();
}

class _KeuanganAdminHubPageState extends State<KeuanganAdminHubPage> {
  final _service = KeuanganService();
  int _menungguCount = 0;
  int _tagihanCount = 0;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    try {
      final fPending = _service.fetchAllPembayaran(status: 'menunggu');
      final fTagihan = _service.fetchAllTagihan();
      final pending = await fPending;
      final tagihan = await fTagihan;
      if (!mounted) return;
      setState(() {
        _menungguCount = pending.length;
        _tagihanCount = tagihan.length;
      });
    } catch (_) {}
  }

  void _open(Widget page) {
    Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => page))
        .then((_) {
      if (mounted) _loadCounts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Verifikasi Pembayaran',
        'Cek & konfirmasi bukti transfer masuk',
        Icons.verified_outlined,
        AppColors.softTealBg,
        AppColors.softTealIcon,
        _menungguCount > 0 ? '$_menungguCount menunggu' : null,
        () => _open(VerifikasiBayarPage(profile: widget.profile)),
      ),
      (
        'Kelola Tagihan',
        'Pantau & terbitkan tagihan satuan/massal',
        Icons.receipt_long_outlined,
        AppColors.softBlueBg,
        AppColors.softBlueIcon,
        _tagihanCount > 0 ? '$_tagihanCount data' : null,
        () => _open(KelolaTagihanPage(profile: widget.profile)),
      ),
      (
        'Jenis Tagihan',
        'Atur kategori SPP, Daftar Ulang, & lainnya',
        Icons.category_outlined,
        AppColors.softVioletBg,
        AppColors.softVioletIcon,
        null,
        () => _open(const JenisTagihanPage()),
      ),
      (
        'Laporan Keuangan',
        'Rekap pemasukan, piutang & metode bayar',
        Icons.analytics_outlined,
        AppColors.softAmberBg,
        AppColors.softAmberIcon,
        null,
        () => _open(LaporanKeuanganPage(profile: widget.profile)),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Kelola Keuangan')),
      body: RefreshIndicator(
        onRefresh: _loadCounts,
        color: AppColors.tealPrimary,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final it = items[i];
            return InkWell(
              onTap: it.$7,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 12, offset: Offset(0, 4))],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: it.$4, borderRadius: BorderRadius.circular(14)),
                      child: Icon(it.$3, color: it.$5),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(it.$1, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                          const SizedBox(height: 2),
                          Text(it.$2, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    if (it.$6 != null) ...[
                      StatusBadge(label: it.$6!, bgColor: it.$4, fgColor: it.$5),
                      const SizedBox(width: 6),
                    ],
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
