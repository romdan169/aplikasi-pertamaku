import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/keuangan_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/keuangan_models.dart';
import '../../models/user_profile.dart';
import '../../services/keuangan_service.dart';
import 'widgets/buat_tagihan_sheet.dart';

class KelolaTagihanPage extends StatefulWidget {
  const KelolaTagihanPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<KelolaTagihanPage> createState() => _KelolaTagihanPageState();
}

class _KelolaTagihanPageState extends State<KelolaTagihanPage> {
  final _service = KeuanganService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'semua';
  List<TagihanItem> _items = [];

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
      final list = await _service.fetchAllTagihan();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar tagihan. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  List<TagihanItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((t) {
      if (_filter != 'semua' && t.status != _filter) return false;
      if (q.isEmpty) return true;
      return t.mahasantriNama.toLowerCase().contains(q) ||
          t.judul.toLowerCase().contains(q) ||
          (t.jenisKode ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openCreate() async {
    final ok = await showBuatTagihanSheet(context, creatorId: widget.profile.id);
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tagihan baru berhasil diterbitkan.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Kelola Tagihan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        backgroundColor: AppColors.tealPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Buat Tagihan'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.tealPrimary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
                    children: [
                      _buildSummary(),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari nama mahasantri atau judul tagihan...',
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
                              ('belum_bayar', 'Belum Bayar'),
                              ('menunggu_verifikasi', 'Menunggu'),
                              ('sebagian', 'Sebagian'),
                              ('lunas', 'Lunas'),
                              ('dispensasi', 'Dispensasi'),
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
                          icon: Icons.receipt_long_outlined,
                          title: 'Tagihan Tidak Ditemukan',
                          message: 'Belum ada tagihan pada filter atau kata kunci ini.',
                        )
                      else
                        for (final item in list) ...[
                          _KelolaTagihanCard(item: item),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummary() {
    final total = _items.fold<double>(0, (s, e) => s + e.nominal);
    final bayar = _items.fold<double>(0, (s, e) => s + e.nominalTerbayar);
    final sisa = _items.fold<double>(0, (s, e) => s + (e.isLunas ? 0 : e.sisa));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.indigoDark, AppColors.indigoLight]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_items.length} Tagihan Tercatat', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xD9FFFFFF))),
          const SizedBox(height: 4),
          Text('Piutang: ${formatRupiah(sisa)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 6),
          Text('Total: ${formatRupiah(total)}  •  Masuk: ${formatRupiah(bayar)}', style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF))),
        ],
      ),
    );
  }
}

class _KelolaTagihanCard extends StatelessWidget {
  const _KelolaTagihanCard({required this.item});
  final TagihanItem item;

  @override
  Widget build(BuildContext context) {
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
              if (item.jenisKode != null)
                StatusBadge(label: item.jenisKode!, bgColor: AppColors.softBlueBg, fgColor: AppColors.softBlueIcon),
              const Spacer(),
              KeuanganBadge.tagihan(item.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.mahasantriNama, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          Text(item.judul, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: item.progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: const Color(0xFFEEF0F6),
            valueColor: AlwaysStoppedAnimation<Color>(item.isLunas ? AppColors.tealPrimary : AppColors.indigoLight),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: Text('Tempo: ${formatTanggalIndo(item.jatuhTempo)}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary))),
              Text('${formatRupiah(item.nominalTerbayar)} / ${formatRupiah(item.nominal)}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ],
          ),
        ],
      ),
    );
  }
}
