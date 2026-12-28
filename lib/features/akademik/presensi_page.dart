import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/presensi_models.dart';
import '../../models/user_profile.dart';
import '../../services/akademik_service.dart';

class PresensiPage extends StatefulWidget {
  const PresensiPage({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<PresensiPage> createState() => _PresensiPageState();
}

class _PresensiPageState extends State<PresensiPage> {
  final _service = AkademikService();
  bool _loading = true;
  String? _error;
  List<PresensiKelasItem> _items = [];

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
      final result = await _service.fetchPresensiData(widget.profile.id);
      if (!mounted) return;
      setState(() {
        _items = result;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat rekap presensi. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Rekap Presensi')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.fact_check_outlined,
                      title: 'Belum Ada Kelas Aktif',
                      message: 'Presensi akan muncul setelah Daftar Kuliah semester ini diaktifkan bagian Akademik.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.tealPrimary,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                        children: [
                          _buildSummaryCard(),
                          const SizedBox(height: 14),
                          for (final item in _items) ...[
                            _PresensiKelasCard(item: item),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
    );
  }

  Widget _buildSummaryCard() {
    final hadir = _items.fold<int>(0, (s, e) => s + e.hadir);
    final izin = _items.fold<int>(0, (s, e) => s + e.izin);
    final sakit = _items.fold<int>(0, (s, e) => s + e.sakit);
    final alpha = _items.fold<int>(0, (s, e) => s + e.alpha);
    final tercatat = _items.fold<int>(0, (s, e) => s + e.tercatat);
    final ratio = tercatat == 0 ? 0.0 : hadir / tercatat;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.tealPrimary, AppColors.tealDark]),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x2800695C), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('KEHADIRAN KESELURUHAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF))),
              ),
              Text('${(ratio * 100).toStringAsFixed(0)}%', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: const Color(0x38FFFFFF),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
          const SizedBox(height: 12),
          Text('Hadir: $hadir  •  Izin: $izin  •  Sakit: $sakit  •  Alpha: $alpha', style: const TextStyle(fontSize: 12.5, color: Color(0xEBFFFFFF))),
        ],
      ),
    );
  }
}

class _PresensiKelasCard extends StatelessWidget {
  const _PresensiKelasCard({required this.item});
  final PresensiKelasItem item;

  @override
  Widget build(BuildContext context) {
    final pct = item.persentaseHadir;
    final (bg, fg) = item.tercatat == 0
        ? (const Color(0xFFEEF0F6), AppColors.textSecondary)
        : pct >= 80
            ? (AppColors.softTealBg, AppColors.softTealIcon)
            : pct >= 60
                ? (AppColors.softAmberBg, AppColors.softAmberIcon)
                : (AppColors.softRoseBg, AppColors.softRoseIcon);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 14, offset: Offset(0, 5))],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.kelas.kodeMk} • Kls ${item.kelas.namaKelas}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.indigoLight)),
              const SizedBox(height: 2),
              Text(item.kelas.namaMk, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('H: ${item.hadir}  I: ${item.izin}  S: ${item.sakit}  A: ${item.alpha}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
          trailing: StatusBadge(label: item.tercatat == 0 ? '-' : '${pct.toStringAsFixed(0)}%', bgColor: bg, fgColor: fg),
          children: item.pertemuan.isEmpty
              ? const [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text('Belum ada pertemuan yang dicatat dosen.', style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                    ),
                  ),
                ]
              : [
                  const Divider(height: 12),
                  for (final p in item.pertemuan) _PertemuanRow(item: p),
                ],
        ),
      ),
    );
  }
}

class _PertemuanRow extends StatelessWidget {
  const _PertemuanRow({required this.item});
  final PertemuanPresensiItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pertemuan ${item.pertemuanKe} • ${item.tanggalLabel}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                if (item.materi != null && item.materi!.isNotEmpty)
                  Text(item.materi!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (item.keterangan != null && item.keterangan!.isNotEmpty)
                  Text('Catatan: ${item.keterangan}', style: const TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: AppColors.indigoLight)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge.presensi(item.status),
        ],
      ),
    );
  }
}
