import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/grade_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/khs_models.dart';
import '../../models/user_profile.dart';
import '../../services/akademik_service.dart';

class KhsPage extends StatefulWidget {
  const KhsPage({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<KhsPage> createState() => _KhsPageState();
}

class _KhsPageState extends State<KhsPage> {
  final _service = AkademikService();
  bool _loading = true;
  String? _error;
  List<KhsRekapItem> _rekap = [];
  List<KhsDetailItem> _details = [];
  String? _selectedTaId;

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
      final data = await _service.fetchKhsData(widget.profile.id);
      if (!mounted) return;
      String? chosen = _selectedTaId;
      if (data.rekap.isEmpty) {
        chosen = null;
      } else if (chosen == null || !data.rekap.any((r) => r.tahunAkademikId == chosen)) {
        chosen = data.rekap.first.tahunAkademikId;
      }
      setState(() {
        _rekap = data.rekap;
        _details = data.details;
        _selectedTaId = chosen;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data KHS. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('KHS & Nilai')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : _rekap.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.grade_outlined,
                      title: 'Nilai Belum Diterbitkan',
                      message: 'KHS akan tampil setelah dosen menginput dan menerbitkan nilai semester.',
                    )
                  : _buildContent(),
    );
  }

  Widget _buildContent() {
    final active = _rekap.firstWhere(
      (r) => r.tahunAkademikId == _selectedTaId,
      orElse: () => _rekap.first,
    );
    final items = _details.where((d) => d.tahunAkademikId == active.tahunAkademikId).toList();
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.tealPrimary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          if (_rekap.length > 1) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _rekap.map((r) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('Sem ${r.semesterKe} • ${r.tahunAkademik}'),
                      selected: r.tahunAkademikId == active.tahunAkademikId,
                      onSelected: (_) => setState(() => _selectedTaId = r.tahunAkademikId),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _KhsSummaryCard(rekap: active),
          const SizedBox(height: 14),
          for (final item in items) ...[
            _KhsDetailCard(item: item),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          const Text(
            'Hanya nilai yang sudah diterbitkan dosen yang tampil di KHS.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _KhsSummaryCard extends StatelessWidget {
  const _KhsSummaryCard({required this.rekap});
  final KhsRekapItem rekap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.tealPrimary, AppColors.tealDark]),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x2800695C), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SEMESTER ${rekap.semesterKe}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF))),
                const SizedBox(height: 3),
                Text(rekap.tahunAkademik, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 6),
                Text('${rekap.totalSks} SKS  •  Mutu ${rekap.totalMutu.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12.5, color: Color(0xEBFFFFFF))),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: const Color(0x29FFFFFF), borderRadius: BorderRadius.circular(14)),
            child: Column(
              children: [
                const Text('IPS', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xD9FFFFFF))),
                Text(rekap.ips.toStringAsFixed(2), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KhsDetailCard extends StatelessWidget {
  const _KhsDetailCard({required this.item});
  final KhsDetailItem item;

  String _fmt(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final chips = <String>[
      if (item.kehadiran != null) 'Hadir ${_fmt(item.kehadiran!)}',
      if (item.tugas != null) 'Tugas ${_fmt(item.tugas!)}',
      if (item.uts != null) 'UTS ${_fmt(item.uts!)}',
      if (item.uas != null) 'UAS ${_fmt(item.uas!)}',
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                        Text('${item.sks} SKS', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(item.namaMk, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                    const SizedBox(height: 3),
                    Text('Akhir ${item.nilaiAkhir.toStringAsFixed(2)} • Bobot ${item.bobot.toStringAsFixed(2)} • Mutu ${item.mutu.toStringAsFixed(2)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: chips.map((c) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFF3F5FC), borderRadius: BorderRadius.circular(8)),
                child: Text(c, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              )).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
