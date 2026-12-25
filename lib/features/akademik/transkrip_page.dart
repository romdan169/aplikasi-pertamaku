import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/grade_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/khs_models.dart';
import '../../models/user_profile.dart';
import '../../services/akademik_service.dart';

class TranskripPage extends StatefulWidget {
  const TranskripPage({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<TranskripPage> createState() => _TranskripPageState();
}

class _TranskripPageState extends State<TranskripPage> {
  final _service = AkademikService();
  bool _loading = true;
  String? _error;
  TranskripIpkItem? _ipk;
  List<KhsDetailItem> _items = [];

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
      final data = await _service.fetchTranskripData(widget.profile.id);
      if (!mounted) return;
      setState(() {
        _ipk = data.ipk;
        _items = data.items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat transkrip nilai. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  String _predikat(double ipk) {
    if (ipk >= 3.51) return 'Dengan Pujian (Cum Laude)';
    if (ipk >= 3.01) return 'Sangat Memuaskan';
    if (ipk >= 2.76) return 'Memuaskan';
    if (ipk >= 2.00) return 'Cukup';
    return 'Perlu Peningkatan';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Transkrip & IPK')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : (_ipk == null || _items.isEmpty)
                  ? const EmptyStateView(
                      icon: Icons.workspace_premium_outlined,
                      title: 'Transkrip Belum Tersedia',
                      message: 'Data transkrip akan terisi otomatis setelah ada nilai yang diterbitkan.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.tealPrimary,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                        children: [
                          _buildHeaderCard(_ipk!),
                          const SizedBox(height: 16),
                          for (final item in _items) ...[
                            _TranskripItemCard(item: item),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 6),
                          const Text(
                            'Transkrip otomatis mengambil nilai terbaik dari setiap mata kuliah yang sudah terbit.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
    );
  }

  Widget _buildHeaderCard(TranskripIpkItem ipk) {
    final p = widget.profile;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.indigoDark, AppColors.indigoLight]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x281F3585), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.namaLengkap, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 2),
          Text('${p.displayId} • ${p.takhassusNama ?? 'Tafsir & Ilmu Tafsir'}', style: const TextStyle(fontSize: 12, color: Color(0xD9FFFFFF))),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('IPK KUMULATIF', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF))),
                    Text(ipk.ipk.toStringAsFixed(2), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
                    Text(_predikat(ipk.ipk), style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF))),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _MiniStat(label: 'MK Ditempuh', value: '${ipk.jumlahMk} MK'),
                  const SizedBox(height: 6),
                  _MiniStat(label: 'SKS Lulus', value: '${ipk.totalSksLulus} / ${ipk.totalSksTempuh}'),
                  const SizedBox(height: 6),
                  _MiniStat(label: 'Total Mutu', value: ipk.totalMutu.toStringAsFixed(2)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: const Color(0x26FFFFFF), borderRadius: BorderRadius.circular(10)),
      child: Text('$label: $value', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}

class _TranskripItemCard extends StatelessWidget {
  const _TranskripItemCard({required this.item});
  final KhsDetailItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          GradeBadge(huruf: item.nilaiHuruf),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(label: item.kodeMk, bgColor: AppColors.softBlueBg, fgColor: AppColors.softBlueIcon),
                    const SizedBox(width: 6),
                    StatusBadge(label: 'Sem ${item.semesterKe}', bgColor: AppColors.softVioletBg, fgColor: AppColors.softVioletIcon),
                  ],
                ),
                const SizedBox(height: 5),
                Text(item.namaMk, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const SizedBox(height: 3),
                Text('${item.sks} SKS • Nilai ${item.nilaiAkhir.toStringAsFixed(2)} • Mutu ${item.mutu.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
