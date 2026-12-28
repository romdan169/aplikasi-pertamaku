import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/admin_models.dart';
import '../../../services/paket_semester_service.dart';

Future<PaketSemesterResult?> showTerapkanPaketSheet(
  BuildContext context, {
  required List<TahunAkademikItem> taList,
  String? initialTaId,
}) {
  return showModalBottomSheet<PaketSemesterResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _TerapkanPaketSheet(
      taList: taList,
      initialTaId: initialTaId,
    ),
  );
}

class _TerapkanPaketSheet extends StatefulWidget {
  const _TerapkanPaketSheet({
    required this.taList,
    this.initialTaId,
  });

  final List<TahunAkademikItem> taList;
  final String? initialTaId;

  @override
  State<_TerapkanPaketSheet> createState() => _TerapkanPaketSheetState();
}

class _TerapkanPaketSheetState extends State<_TerapkanPaketSheet> {
  final _service = PaketSemesterService();
  late String _taId;
  int _semester = 1;
  int _previewReqId = 0;
  bool _loadingPreview = false;
  bool _applying = false;
  PaketSemesterPreview? _preview;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialTaId != null &&
        widget.taList.any((t) => t.id == widget.initialTaId)) {
      _taId = widget.initialTaId!;
    } else {
      final active = widget.taList.where((t) => t.isAktif).toList();
      _taId = active.isNotEmpty ? active.first.id : widget.taList.first.id;
    }
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    final reqId = ++_previewReqId;
    setState(() {
      _loadingPreview = true;
      _error = null;
      _preview = null;
    });
    try {
      final data = await _service.preview(taId: _taId, semester: _semester);
      if (!mounted || reqId != _previewReqId) return;
      setState(() {
        _preview = data;
        _loadingPreview = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted || reqId != _previewReqId) return;
      setState(() {
        _loadingPreview = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted || reqId != _previewReqId) return;
      setState(() {
        _loadingPreview = false;
        _error = 'Gagal memuat ringkasan paket: $e';
      });
    }
  }

  Future<void> _apply() async {
    final preview = _preview;
    if (_applying || _loadingPreview || preview == null) return;
    if (preview.totalMk == 0 || preview.totalMahasantri == 0) return;

    final taNama = widget.taList.firstWhere((t) => t.id == _taId).nama;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Terapkan Paket Semester $_semester?'),
        content: Text(
          '${preview.totalMk} mata kuliah (${preview.totalSks} SKS) pada $taNama '
          'akan langsung diaktifkan ke ${preview.totalMahasantri} mahasantri aktif '
          'Semester $_semester tanpa mengirim notifikasi push massal.\n\n'
          'Nama mahasantri akan langsung masuk ke presensi dan input nilai dosen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(110, 40),
              backgroundColor: AppColors.tealPrimary,
            ),
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _applying = true;
      _error = null;
    });
    try {
      final result = await _service.terapkan(taId: _taId, semester: _semester);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _applying = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _applying = false;
        _error = 'Gagal menerapkan paket: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final canApply = !_loadingPreview &&
        !_applying &&
        preview != null &&
        preview.totalMk > 0 &&
        preview.totalMahasantri > 0;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Terapkan Paket Semester Otomatis',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Mendaftarkan seluruh kelas paket ke mahasantri aktif pada semester terpilih dengan status langsung aktif (disetujui). Aman dijalankan ulang tanpa duplikat.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _taId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tahun Akademik'),
                items: [
                  for (final t in widget.taList)
                    DropdownMenuItem(
                      value: t.id,
                      child: Text(
                        t.isAktif ? '${t.nama} (Aktif)' : t.nama,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _applying
                    ? null
                    : (v) {
                        if (v != null && v != _taId) {
                          setState(() => _taId = v);
                          _loadPreview();
                        }
                      },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                value: _semester,
                decoration: const InputDecoration(labelText: 'Semester Paket'),
                items: [
                  for (var s = 1; s <= 8; s++)
                    DropdownMenuItem(
                      value: s,
                      child: Text('Semester $s'),
                    ),
                ],
                onChanged: _applying
                    ? null
                    : (v) {
                        if (v != null && v != _semester) {
                          setState(() => _semester = v);
                          _loadPreview();
                        }
                      },
              ),
              const SizedBox(height: 12),
              if (_loadingPreview)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Menghitung mahasantri & kelas paket...',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else if (preview != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _PreviewRow(
                        label: 'Mahasantri aktif Semester $_semester',
                        value: '${preview.totalMahasantri} orang',
                      ),
                      _PreviewRow(
                        label: 'Sudah aktif di TA ini',
                        value: '${preview.sudahAktif} orang',
                      ),
                      _PreviewRow(
                        label: 'Mata kuliah paket tersedia',
                        value: '${preview.totalMk} MK',
                      ),
                      _PreviewRow(
                        label: 'Total SKS paket',
                        value: '${preview.totalSks} SKS',
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                if (preview.mkGanda > 0) ...[
                  const SizedBox(height: 10),
                  _InfoBox(
                    bgColor: AppColors.softAmberBg,
                    fgColor: AppColors.softAmberIcon,
                    icon: Icons.warning_amber_rounded,
                    text:
                        'Ada ${preview.mkGanda} mata kuliah yang memiliki lebih dari 1 kelas paralel. Sistem otomatis memilih kelas pertama secara alfabetis.',
                  ),
                ],
                if (preview.totalMk == 0) ...[
                  const SizedBox(height: 10),
                  _InfoBox(
                    bgColor: AppColors.softRoseBg,
                    fgColor: AppColors.softRoseIcon,
                    icon: Icons.error_outline_rounded,
                    text:
                        'Belum ada kelas jadwal Semester $_semester pada Tahun Akademik ini. Buat di menu Jadwal & Kelas terlebih dahulu.',
                  ),
                ],
                if (preview.totalMahasantri == 0) ...[
                  const SizedBox(height: 10),
                  _InfoBox(
                    bgColor: AppColors.softRoseBg,
                    fgColor: AppColors.softRoseIcon,
                    icon: Icons.person_off_outlined,
                    text:
                        'Belum ada mahasantri berstatus aktif pada Semester $_semester.',
                  ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                _InfoBox(
                  bgColor: AppColors.softRoseBg,
                  fgColor: AppColors.softRoseIcon,
                  icon: Icons.error_outline_rounded,
                  text: _error!,
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: canApply ? _apply : null,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: AppColors.tealPrimary,
                  ),
                  icon: _applying
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.playlist_add_check_rounded, size: 20),
                  label: Text(
                    _applying
                        ? 'Menerapkan...'
                        : 'Terapkan Paket Semester $_semester',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.bgColor,
    required this.fgColor,
    required this.icon,
    required this.text,
  });

  final Color bgColor;
  final Color fgColor;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fgColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12, height: 1.35, color: fgColor),
            ),
          ),
        ],
      ),
    );
  }
}
