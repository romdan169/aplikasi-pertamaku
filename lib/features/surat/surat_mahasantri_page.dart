import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/surat_badge.dart';
import '../../models/surat_models.dart';
import '../../models/user_profile.dart';
import '../../services/surat_service.dart';
import 'widgets/ajukan_surat_sheet.dart';
import 'widgets/file_preview_sheet.dart';

class SuratMahasantriPage extends StatefulWidget {
  const SuratMahasantriPage({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<SuratMahasantriPage> createState() => _SuratMahasantriPageState();
}

class _SuratMahasantriPageState extends State<SuratMahasantriPage> {
  final _service = SuratService();
  bool _loading = true;
  String? _error;
  String _filter = 'semua';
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
      final list = await _service.fetchSuratByMahasantri(widget.profile.id);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat riwayat pengajuan surat. Coba lagi.';
        _loading = false;
      });
    }
  }

  List<PengajuanSuratItem> get _filtered => _filter == 'semua'
      ? _items
      : _items.where((s) => s.status == _filter).toList();

  Future<void> _openForm([PengajuanSuratItem? existing]) async {
    final ok = await showAjukanSuratSheet(
      context,
      mahasantriId: widget.profile.id,
      existing: existing,
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(existing == null
              ? 'Pengajuan surat terkirim ke Admin Akademik.'
              : 'Perubahan pengajuan surat disimpan.'),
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
      appBar: AppBar(title: const Text('Pengajuan Surat')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.tealPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan Surat'),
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
                          title: 'Belum Ada Pengajuan Surat',
                          message: 'Tekan tombol Ajukan Surat untuk membuat permohonan surat baru.',
                        )
                      else
                        for (final item in list) ...[
                          _SuratCard(
                            item: item,
                            onEdit: item.canEditMahasantri ? () => _openForm(item) : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                    ],
                  ),
                ),
    );
  }

  Widget _buildSummary() {
    final aktif = _items
        .where((s) => s.status == 'diajukan' || s.status == 'diproses' || s.status == 'disetujui')
        .length;
    final selesai = _items.where((s) => s.status == 'selesai').length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.indigoDark, AppColors.indigoLight]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x281F3585), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('STATUS LAYANAN SURAT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: Color(0xD9FFFFFF))),
                const SizedBox(height: 4),
                Text('$aktif Surat Diproses', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 4),
                Text('Total ${_items.length} pengajuan • $selesai selesai', style: const TextStyle(fontSize: 12, color: Color(0xEBFFFFFF))),
              ],
            ),
          ),
          const Icon(Icons.description_outlined, size: 42, color: Color(0xB3FFFFFF)),
        ],
      ),
    );
  }
}

class _SuratCard extends StatelessWidget {
  const _SuratCard({required this.item, this.onEdit});
  final PengajuanSuratItem item;
  final VoidCallback? onEdit;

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
                child: Text(
                  formatTanggalIndo(item.createdAt),
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
              ),
              SuratBadge.status(item.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.displayJudul, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          if (item.nomorSurat != null && item.nomorSurat!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('No: ${item.nomorSurat}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.tealDark)),
          ],
          const SizedBox(height: 4),
          Text(item.keperluan, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35)),
          if (item.rentangIzin.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Tanggal izin: ${item.rentangIzin}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.indigoLight)),
          ],
          if (item.catatanAdmin != null && item.catatanAdmin!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.softBlueBg, borderRadius: BorderRadius.circular(10)),
              child: Text('Catatan: ${item.catatanAdmin}', style: const TextStyle(fontSize: 12, color: AppColors.softBlueIcon)),
            ),
          ],
          if (hasLampiran || hasHasil || onEdit != null) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (onEdit != null)
                  OutlinedButton.icon(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit', style: TextStyle(fontSize: 12.5)),
                  ),
                if (hasLampiran)
                  OutlinedButton.icon(
                    onPressed: () => showSuratFileSheet(
                      context,
                      bucket: SuratService.lampiranBucket,
                      filePath: item.lampiranUrl!,
                      title: 'Lampiran Pengajuan',
                    ),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                    icon: const Icon(Icons.attach_file_rounded, size: 16),
                    label: const Text('Lampiran', style: TextStyle(fontSize: 12.5)),
                  ),
                if (hasHasil)
                  ElevatedButton.icon(
                    onPressed: () => showSuratFileSheet(
                      context,
                      bucket: SuratService.hasilBucket,
                      filePath: item.fileHasilUrl!,
                      title: 'Dokumen Hasil Surat',
                    ),
                    style: ElevatedButton.styleFrom(minimumSize: const Size(0, 38)),
                    icon: const Icon(Icons.download_done_rounded, size: 16),
                    label: const Text('Lihat Hasil', style: TextStyle(fontSize: 12.5)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
