import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/surat_badge.dart';
import '../../models/surat_models.dart';
import '../../models/user_profile.dart';
import '../../services/surat_service.dart';
import 'widgets/file_preview_sheet.dart';
import 'widgets/proses_surat_sheet.dart';

class SuratAdminPage extends StatefulWidget {
  const SuratAdminPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<SuratAdminPage> createState() => _SuratAdminPageState();
}

class _SuratAdminPageState extends State<SuratAdminPage> {
  final _service = SuratService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'semua';
  List<PengajuanSuratItem> _items = [];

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
      final list = await _service.fetchAllSurat();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar layanan surat. Coba lagi.';
        _loading = false;
      });
    }
  }

  List<PengajuanSuratItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((s) {
      if (_filter != 'semua' && s.status != _filter) return false;
      if (q.isEmpty) return true;
      return s.mahasantriNama.toLowerCase().contains(q) ||
          s.displayJudul.toLowerCase().contains(q) ||
          (s.nomorSurat ?? '').toLowerCase().contains(q) ||
          s.keperluan.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openProses(PengajuanSuratItem item) async {
    final ok = await showProsesSuratSheet(
      context,
      surat: item,
      adminId: widget.profile.id,
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status layanan surat berhasil diperbarui.'),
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
      appBar: AppBar(title: const Text('Layanan Surat')),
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
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari nama, judul, atau nomor surat...',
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
                              ('diajukan', 'Diajukan'),
                              ('diproses', 'Diproses'),
                              ('disetujui', 'Disetujui'),
                              ('selesai', 'Selesai'),
                              ('ditolak', 'Ditolak'),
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
                          icon: Icons.mark_email_read_outlined,
                          title: 'Tidak Ada Pengajuan',
                          message: 'Belum ada surat pada filter atau pencarian ini.',
                        )
                      else
                        for (final item in list) ...[
                          _AdminSuratCard(
                            item: item,
                            onProses: () => _openProses(item),
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummary() {
    int cnt(String st) => _items.where((s) => s.status == st).length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.indigoDark, AppColors.indigoLight]),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_items.length} Pengajuan Surat', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xD9FFFFFF))),
          const SizedBox(height: 4),
          Text('${cnt('diajukan') + cnt('diproses')} Antrean Aktif', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 6),
          Text('Baru: ${cnt('diajukan')}  •  Diproses: ${cnt('diproses')}  •  Disetujui: ${cnt('disetujui')}  •  Selesai: ${cnt('selesai')}', style: const TextStyle(fontSize: 11.5, color: Color(0xEBFFFFFF))),
        ],
      ),
    );
  }
}

class _AdminSuratCard extends StatelessWidget {
  const _AdminSuratCard({required this.item, required this.onProses});
  final PengajuanSuratItem item;
  final VoidCallback onProses;

  @override
  Widget build(BuildContext context) {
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
              Expanded(
                child: Text(item.mahasantriNama, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              ),
              SuratBadge.status(item.status),
            ],
          ),
          const SizedBox(height: 2),
          Text('${item.displayJudul} • ${formatTanggalIndo(item.createdAt)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.indigoLight)),
          if (item.nomorSurat != null && item.nomorSurat!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('No: ${item.nomorSurat}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.tealDark)),
          ],
          const SizedBox(height: 5),
          Text(item.keperluan, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.35)),
          if (item.rentangIzin.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Izin: ${item.rentangIzin}', style: const TextStyle(fontSize: 12, color: AppColors.textPrimary)),
          ],
          if (item.catatanAdmin != null && item.catatanAdmin!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Catatan: ${item.catatanAdmin}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ElevatedButton.icon(
                onPressed: onProses,
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 38)),
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const Text('Proses', style: TextStyle(fontSize: 12.5)),
              ),
              if (hasLampiran)
                OutlinedButton.icon(
                  onPressed: () => showSuratFileSheet(
                    context,
                    bucket: SuratService.lampiranBucket,
                    filePath: item.lampiranUrl!,
                    title: 'Lampiran Mahasantri',
                  ),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                  icon: const Icon(Icons.attach_file_rounded, size: 16),
                  label: const Text('Lampiran', style: TextStyle(fontSize: 12.5)),
                ),
              if (hasHasil)
                OutlinedButton.icon(
                  onPressed: () => showSuratFileSheet(
                    context,
                    bucket: SuratService.hasilBucket,
                    filePath: item.fileHasilUrl!,
                    title: 'Scan Hasil Surat',
                  ),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                  icon: const Icon(Icons.description_outlined, size: 16),
                  label: const Text('Hasil', style: TextStyle(fontSize: 12.5)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
