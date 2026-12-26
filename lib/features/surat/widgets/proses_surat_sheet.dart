import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/image_compressor.dart';
import '../../../core/widgets/surat_badge.dart';
import '../../../models/surat_models.dart';
import '../../../services/surat_service.dart';

Future<bool?> showProsesSuratSheet(
  BuildContext context, {
  required PengajuanSuratItem surat,
  required String adminId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _ProsesSuratSheet(surat: surat, adminId: adminId),
  );
}

class _ProsesSuratSheet extends StatefulWidget {
  const _ProsesSuratSheet({required this.surat, required this.adminId});
  final PengajuanSuratItem surat;
  final String adminId;

  @override
  State<_ProsesSuratSheet> createState() => _ProsesSuratSheetState();
}

class _ProsesSuratSheetState extends State<_ProsesSuratSheet> {
  final _service = SuratService();
  final _picker = ImagePicker();
  late final TextEditingController _nomorCtrl;
  late final TextEditingController _catatanCtrl;
  late String _status;
  Uint8List? _bytes;
  String _ext = 'jpg';
  String? _sizeSummary;
  bool _compressing = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.surat;
    _status = s.status == 'diajukan'
        ? 'diproses'
        : (s.status == 'disetujui' ? 'selesai' : s.status);
    _nomorCtrl = TextEditingController(text: s.nomorSurat ?? '');
    _catatanCtrl = TextEditingController(text: s.catatanAdmin ?? '');
  }

  @override
  void dispose() {
    _nomorCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_compressing || _saving) return;
    try {
      const preset = ImageCompressPreset.hasilSurat;
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: preset.pickerMaxDimension,
        maxHeight: preset.pickerMaxDimension,
        imageQuality: preset.pickerQuality,
      );
      if (picked == null) return;
      if (!mounted) return;
      setState(() {
        _compressing = true;
        _error = null;
      });
      final rawBytes = await picked.readAsBytes();
      final result = await ImageCompressor.compress(
        bytes: rawBytes,
        fileName: picked.name,
        preset: preset,
      );
      if (!mounted) return;
      setState(() {
        _bytes = result.bytes;
        _ext = result.ext;
        _sizeSummary = result.summaryLabel;
        _compressing = false;
        _error = null;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _compressing = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _compressing = false;
        _error = 'Gagal memproses file. Pastikan izin akses aktif.';
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _compressing) return;
    if (_status == 'ditolak' && _catatanCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Isi alasan penolakan pada kolom catatan.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      String? hasilPath;
      if (_bytes != null) {
        hasilPath = await _service.uploadHasilSurat(
          mahasantriId: widget.surat.mahasantriId,
          bytes: _bytes!,
          ext: _ext,
        );
      }
      await _service.prosesSuratAdmin(
        suratId: widget.surat.id,
        adminId: widget.adminId,
        status: _status,
        nomorSurat: _nomorCtrl.text,
        catatanAdmin: _catatanCtrl.text,
        fileHasilUrl: hasilPath,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan perubahan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.88;
    final hasOldHasil = widget.surat.fileHasilUrl?.isNotEmpty ?? false;
    final busy = _saving || _compressing;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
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
                const Text('Proses Pengajuan Surat', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${widget.surat.mahasantriNama} • ${widget.surat.displayJudul}',
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SuratBadge.status(widget.surat.status),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _status,
                  decoration: const InputDecoration(labelText: 'Perbarui Status'),
                  items: const [
                    DropdownMenuItem(value: 'diajukan', child: Text('Diajukan')),
                    DropdownMenuItem(value: 'diproses', child: Text('Diproses (teruskan ke Mudir)')),
                    DropdownMenuItem(value: 'disetujui', child: Text('Disetujui Mudir')),
                    DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
                    DropdownMenuItem(value: 'ditolak', child: Text('Ditolak')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _status = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nomorCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Surat (opsional)',
                    hintText: 'Mis. 012/MA-AK/XII/2026',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _catatanCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: _status == 'ditolak' ? 'Alasan Penolakan (wajib)' : 'Catatan Admin (opsional)',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  hasOldHasil
                      ? 'Ganti Scan Hasil Surat (opsional, otomatis dikompres)'
                      : 'Upload Scan Hasil Surat (opsional, otomatis dikompres)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Galeri'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Kamera'),
                      ),
                    ),
                  ],
                ),
                if (_compressing) ...[
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 8),
                      Text('Mengompres hasil surat...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ],
                if (_bytes != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(_bytes!, height: 140, width: double.infinity, fit: BoxFit.cover),
                  ),
                  if (_sizeSummary != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Ukuran siap unggah: $_sizeSummary',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.tealDark),
                    ),
                  ],
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.softRoseIcon)),
                ],
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: busy ? null : _save,
                  child: Text(_saving ? 'Menyimpan...' : 'Simpan Proses'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
