import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/state_views.dart';
import '../../models/dosen_models.dart';
import '../../services/dosen_service.dart';

class PresensiDetailPage extends StatefulWidget {
  const PresensiDetailPage({
    super.key,
    required this.kelas,
    required this.pertemuan,
  });

  final KelasMengajarItem kelas;
  final PertemuanItem pertemuan;

  @override
  State<PresensiDetailPage> createState() => _PresensiDetailPageState();
}

class _PresensiDetailPageState extends State<PresensiDetailPage> {
  final _service = DosenService();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<PresensiInputRow> _rows = [];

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
      final list = await _service.fetchPresensiRows(
        widget.kelas.id,
        widget.pertemuan.id,
      );
      if (!mounted) return;
      setState(() {
        _rows = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar peserta kelas. Coba lagi.';
        _loading = false;
      });
    }
  }

  void _semuaHadir() {
    setState(() {
      for (final r in _rows) {
        r.status = 'hadir';
      }
    });
  }

  Future<void> _editKeterangan(PresensiInputRow row) async {
    final ctrl = TextEditingController(text: row.keterangan);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(row.namaLengkap, style: const TextStyle(fontSize: 16)),
        content: TextField(
          controller: ctrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Keterangan (opsional)',
            hintText: 'Mis. izin pulang, sakit demam...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            style: ElevatedButton.styleFrom(minimumSize: const Size(88, 40)),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (res != null && mounted) {
      setState(() => row.keterangan = res.trim());
    }
  }

  Future<void> _save() async {
    if (_saving || _rows.isEmpty) return;
    setState(() => _saving = true);
    try {
      await _service.savePresensiBatch(widget.pertemuan.id, _rows);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Presensi pertemuan berhasil disimpan.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan presensi: $e'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  int _countStatus(String s) => _rows.where((r) => r.status == s).length;

  @override
  Widget build(BuildContext context) {
    final p = widget.pertemuan;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('Pertemuan ${p.pertemuanKe}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.indigoDark,
                                  AppColors.indigoLight,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.kelas.labelRingkas,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${formatTanggalIndo(p.tanggal)}'
                                  '${(p.materi ?? '').isNotEmpty ? ' • ${p.materi}' : ''}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xEBFFFFFF),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _StatPill('Hadir: ${_countStatus('hadir')}'),
                                    _StatPill('Izin: ${_countStatus('izin')}'),
                                    _StatPill('Sakit: ${_countStatus('sakit')}'),
                                    _StatPill('Alpha: ${_countStatus('alpha')}'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_rows.isEmpty)
                            const EmptyStateView(
                              icon: Icons.groups_outlined,
                              title: 'Belum Ada Peserta',
                              message:
                                  'Belum ada mahasantri aktif pada Daftar Kuliah kelas ini. Minta Admin menerapkan Paket Semester terlebih dahulu.',
                            )
                          else ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${_rows.length} Mahasantri Terdaftar',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _semuaHadir,
                                  icon: const Icon(Icons.done_all_rounded, size: 17),
                                  label: const Text('Semua Hadir'),
                                ),
                              ],
                            ),
                            for (final row in _rows) ...[
                              _PresensiRowCard(
                                row: row,
                                onSelect: (st) =>
                                    setState(() => row.status = st),
                                onNote: () => _editKeterangan(row),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ],
                      ),
                    ),
                    if (_rows.isNotEmpty)
                      SafeArea(
                        top: false,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            border: Border(
                              top: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: ElevatedButton.icon(
                            onPressed: _saving ? null : _save,
                            icon: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_rounded, size: 18),
                            label: Text(
                              _saving ? 'Menyimpan...' : 'Simpan Presensi',
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x2EFFFFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _PresensiRowCard extends StatelessWidget {
  const _PresensiRowCard({
    required this.row,
    required this.onSelect,
    required this.onNote,
  });

  final PresensiInputRow row;
  final ValueChanged<String> onSelect;
  final VoidCallback onNote;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x101D243B),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.namaLengkap,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'NIM: ${row.nim}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onNote,
                tooltip: 'Keterangan',
                icon: Icon(
                  row.keterangan.isEmpty
                      ? Icons.note_add_outlined
                      : Icons.sticky_note_2_rounded,
                  size: 19,
                  color: row.keterangan.isEmpty
                      ? AppColors.textSecondary
                      : AppColors.indigoLight,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (row.keterangan.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Ket: ${row.keterangan}',
              style: const TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: AppColors.indigoLight,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              for (final opt in const [
                ('hadir', 'Hadir', AppColors.softTealBg, AppColors.softTealIcon),
                ('izin', 'Izin', AppColors.softBlueBg, AppColors.softBlueIcon),
                ('sakit', 'Sakit', AppColors.softAmberBg, AppColors.softAmberIcon),
                ('alpha', 'Alpha', AppColors.softRoseBg, AppColors.softRoseIcon),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: InkWell(
                      onTap: () => onSelect(opt.$1),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: row.status == opt.$1 ? opt.$4 : opt.$3,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          opt.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: row.status == opt.$1 ? Colors.white : opt.$4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
