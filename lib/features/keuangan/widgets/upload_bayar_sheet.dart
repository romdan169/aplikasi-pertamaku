import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/image_compressor.dart';
import '../../../models/keuangan_models.dart';
import '../../../services/keuangan_service.dart';

Future<bool?> showUploadBayarSheet(
  BuildContext context, {
  required TagihanItem tagihan,
  required String mahasantriId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _UploadBayarSheet(
      tagihan: tagihan,
      mahasantriId: mahasantriId,
    ),
  );
}

class _UploadBayarSheet extends StatefulWidget {
  const _UploadBayarSheet({required this.tagihan, required this.mahasantriId});
  final TagihanItem tagihan;
  final String mahasantriId;

  @override
  State<_UploadBayarSheet> createState() => _UploadBayarSheetState();
}

class _UploadBayarSheetState extends State<_UploadBayarSheet> {
  final _service = KeuanganService();
  final _picker = ImagePicker();
  late final TextEditingController _nominalCtrl;
  final _catatanCtrl = TextEditingController();

  DateTime _tanggal = DateTime.now();
  String _metode = 'transfer';
  Uint8List? _bytes;
  String _ext = 'jpg';
  String? _sizeSummary;
  bool _compressing = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nominalCtrl =
        TextEditingController(text: widget.tagihan.sisa.round().toString());
  }

  @override
  void dispose() {
    _nominalCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_compressing || _submitting) return;
    try {
      const preset = ImageCompressPreset.buktiBayar;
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
        _error = 'Gagal memproses gambar. Pastikan izin akses aktif.';
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) setState(() => _tanggal = picked);
  }

  Future<void> _submit() async {
    if (_submitting || _compressing) return;
    final nominal = parseRupiahInput(_nominalCtrl.text);
    if (nominal <= 0) {
      setState(() => _error = 'Masukkan nominal pembayaran yang valid.');
      return;
    }
    if (nominal > widget.tagihan.sisa.ceil()) {
      setState(() => _error =
          'Nominal melebihi sisa tagihan (${formatRupiah(widget.tagihan.sisa)}).');
      return;
    }
    if (_bytes == null) {
      setState(() => _error = 'Unggah foto bukti pembayaran terlebih dahulu.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final path = await _service.uploadBuktiBayar(
        mahasantriId: widget.mahasantriId,
        bytes: _bytes!,
        ext: _ext,
      );
      await _service.submitPembayaran(
        tagihanId: widget.tagihan.id,
        mahasantriId: widget.mahasantriId,
        nominalBayar: nominal,
        tanggalBayar: formatTanggalIso(_tanggal),
        metode: _metode,
        buktiPath: path,
        catatan: _catatanCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Gagal mengirim bukti: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final parsed = parseRupiahInput(_nominalCtrl.text);
    final busy = _submitting || _compressing;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 20),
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
              const Text('Kirim Bukti Pembayaran', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text('${widget.tagihan.judul} • Sisa ${formatRupiah(widget.tagihan.sisa)}', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              const SizedBox(height: 14),
              TextField(
                controller: _nominalCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Nominal Bayar (Rp)',
                  helperText: parsed > 0 ? formatRupiah(parsed) : null,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _metode,
                      decoration: const InputDecoration(labelText: 'Metode'),
                      items: const [
                        DropdownMenuItem(value: 'transfer', child: Text('Transfer')),
                        DropdownMenuItem(value: 'qris', child: Text('QRIS')),
                        DropdownMenuItem(value: 'tunai', child: Text('Tunai')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _metode = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(formatTanggalIndo(formatTanggalIso(_tanggal)), style: const TextStyle(fontSize: 12.5)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _catatanCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Catatan (opsional)', hintText: 'Mis. Transfer Bank Jatim a.n. ...'),
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 4),
              const Text(
                'Otomatis dikompres agar hemat kuota (maks. 1 MB).',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              if (_compressing) ...[
                const SizedBox(height: 10),
                const Row(
                  children: [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('Mengompres gambar...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ],
              if (_bytes != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_bytes!, height: 150, width: double.infinity, fit: BoxFit.cover),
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
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: busy ? null : _submit,
                icon: _submitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.cloud_upload_outlined, size: 19),
                label: Text(_submitting ? 'Mengunggah...' : 'Kirim Bukti Pembayaran'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
