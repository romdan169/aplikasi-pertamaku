import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/krs_models.dart';
import '../../models/surat_models.dart';
import '../../services/akademik_service.dart';
import '../../services/surat_service.dart';

Future<bool?> showKalenderFormSheet(
  BuildContext context, {
  required String userId,
  KalenderAkademikItem? existing,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _KalenderFormSheet(userId: userId, existing: existing),
  );
}

class _KalenderFormSheet extends StatefulWidget {
  const _KalenderFormSheet({required this.userId, this.existing});
  final String userId;
  final KalenderAkademikItem? existing;

  @override
  State<_KalenderFormSheet> createState() => _KalenderFormSheetState();
}

class _KalenderFormSheetState extends State<_KalenderFormSheet> {
  final _service = SuratService();
  final _akademik = AkademikService();
  late final TextEditingController _judulCtrl;
  late final TextEditingController _deskCtrl;
  TahunAkademikInfo? _ta;
  late String _kategori;
  late DateTime _tglMulai;
  late DateTime _tglSelesai;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _judulCtrl = TextEditingController(text: e?.judulKegiatan ?? '');
    _deskCtrl = TextEditingController(text: e?.deskripsi ?? '');
    _kategori = e?.kategori ?? 'akademik';
    _tglMulai = (e == null ? null : DateTime.tryParse(e.tanggalMulai)) ?? DateTime.now();
    _tglSelesai = (e == null ? null : DateTime.tryParse(e.tanggalSelesai)) ?? _tglMulai;
    _akademik.fetchActiveTa().then((ta) {
      if (mounted) setState(() => _ta = ta);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _deskCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _tglMulai : _tglSelesai,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _tglMulai = picked;
        if (_tglSelesai.isBefore(picked)) _tglSelesai = picked;
      } else {
        _tglSelesai = picked;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final taId = widget.existing?.tahunAkademikId ?? _ta?.id;
    if (taId == null || taId.isEmpty) {
      setState(() => _error = 'Belum ada Tahun Akademik aktif.');
      return;
    }
    if (_judulCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Judul kegiatan wajib diisi.');
      return;
    }
    if (_tglSelesai.isBefore(_tglMulai)) {
      setState(() => _error = 'Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveKalender(
        id: widget.existing?.id,
        tahunAkademikId: taId,
        judulKegiatan: _judulCtrl.text,
        kategori: _kategori,
        tanggalMulai: formatTanggalIso(_tglMulai),
        tanggalSelesai: formatTanggalIso(_tglSelesai),
        userId: widget.userId,
        deskripsi: _deskCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan agenda: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existing != null;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 18),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isEdit ? 'Edit Agenda Akademik' : 'Tambah Agenda Akademik',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _judulCtrl,
                decoration: const InputDecoration(labelText: 'Judul Kegiatan'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _kategori,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: const [
                  DropdownMenuItem(value: 'akademik', child: Text('Akademik')),
                  DropdownMenuItem(value: 'perkuliahan', child: Text('Perkuliahan')),
                  DropdownMenuItem(value: 'ujian', child: Text('Ujian')),
                  DropdownMenuItem(value: 'libur', child: Text('Libur')),
                  DropdownMenuItem(value: 'kegiatan', child: Text('Kegiatan')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _kategori = v);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(true),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                      icon: const Icon(Icons.event_rounded, size: 17),
                      label: Text(formatTanggalIndo(formatTanggalIso(_tglMulai)), style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(false),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                      icon: const Icon(Icons.event_available_rounded, size: 17),
                      label: Text(formatTanggalIndo(formatTanggalIso(_tglSelesai)), style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _deskCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.softRoseIcon)),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan Agenda'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
