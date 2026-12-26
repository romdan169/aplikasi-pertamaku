import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/image_compressor.dart';
import '../../../models/krs_models.dart';
import '../../../models/surat_models.dart';
import '../../../services/akademik_service.dart';
import '../../../services/surat_service.dart';

Future<bool?> showAjukanSuratSheet(
  BuildContext context, {
  required String mahasantriId,
  PengajuanSuratItem? existing,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AjukanSuratSheet(
      mahasantriId: mahasantriId,
      existing: existing,
    ),
  );
}

class _AjukanSuratSheet extends StatefulWidget {
  const _AjukanSuratSheet({required this.mahasantriId, this.existing});
  final String mahasantriId;
  final PengajuanSuratItem? existing;

  @override
  State<_AjukanSuratSheet> createState() => _AjukanSuratSheetState();
}

class _AjukanSuratSheetState extends State<_AjukanSuratSheet> {
  final _service = SuratService();
  final _akademik = AkademikService();
  final _picker = ImagePicker();
  late final TextEditingController _judulCtrl;
  late final TextEditingController _keperluanCtrl;

  TahunAkademikInfo? _ta;
  late String _jenis;
  DateTime? _tglMulai;
  DateTime? _tglSelesai;
  Uint8List? _bytes;
  String _ext = 'jpg';
  String? _sizeSummary;
  bool _compressing = false;
  bool _saving = false;
  String? _error;

  bool get _isIzinOrCuti => _jenis == 'izin' || _jenis == 'cuti';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _jenis = e?.jenis ?? 'aktif_kuliah';
    _judulCtrl = TextEditingController(text: e?.judulCustom ?? '');
    _keperluanCtrl = TextEditingController(text: e?.keperluan ?? '');
    _tglMulai = e?.tanggalMulaiIzin == null ? null : DateTime.tryParse(e!.tanggalMulaiIzin!);
    _tglSelesai = e?.tanggalSelesaiIzin == null ? null : DateTime.tryParse(e!.tanggalSelesaiIzin!);
    _akademik.fetchActiveTa().then((ta) {
      if (mounted) setState(() => _ta = ta);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _keperluanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final init = (isStart ? _tglMulai : (_tglSelesai ?? _tglMulai)) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _tglMulai = picked;
        if (_tglSelesai != null && _tglSelesai!.isBefore(picked)) {
          _tglSelesai = picked;
        }
      } else {
        _tglSelesai = picked;
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_compressing || _saving) return;
    try {
      const preset = ImageCompressPreset.lampiranSurat;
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
        _error = 'Gagal memproses lampiran. Pastikan izin akses aktif.';
      });
    }
  }

  Future<void> _submit() async {
    if (_saving || _compressing) return;
    if (_jenis == 'lainnya' && _judulCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Isi judul surat untuk kategori Lainnya.');
      return;
    }
    if (_keperluanCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Jelaskan keperluan pengajuan surat.');
      return;
    }
    if (_isIzinOrCuti &&
        _tglMulai != null &&
        _tglSelesai != null &&
        _tglSelesai!.isBefore(_tglMulai!)) {
      setState(() => _error = 'Tanggal selesai izin tidak boleh sebelum tanggal mulai.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      String? lampiranPath;
      if (_bytes != null) {
        lampiranPath = await _service.uploadLampiran(
          mahasantriId: widget.mahasantriId,
          bytes: _bytes!,
          ext: _ext,
        );
      }
      final tglMulaiStr = _isIzinOrCuti && _tglMulai != null ? formatTanggalIso(_tglMulai!) : null;
      final tglSelesaiStr = _isIzinOrCuti && _tglSelesai != null
          ? formatTanggalIso(_tglSelesai!)
          : tglMulaiStr;

      if (widget.existing == null) {
        await _service.createSurat(
          mahasantriId: widget.mahasantriId,
          tahunAkademikId: _ta?.id,
          jenis: _jenis,
          judulCustom: _judulCtrl.text,
          keperluan: _keperluanCtrl.text,
          tanggalMulaiIzin: tglMulaiStr,
          tanggalSelesaiIzin: tglSelesaiStr,
          lampiranUrl: lampiranPath,
        );
      } else {
        await _service.updateSuratMahasantri(
          suratId: widget.existing!.id,
          jenis: _jenis,
          judulCustom: _judulCtrl.text,
          keperluan: _keperluanCtrl.text,
          tanggalMulaiIzin: tglMulaiStr,
          tanggalSelesaiIzin: tglSelesaiStr,
          newLampiranUrl: lampiranPath,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan pengajuan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.88;
    final isEdit = widget.existing != null;
    final hasOldLampiran =
        isEdit && (widget.existing!.lampiranUrl?.isNotEmpty ?? false);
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
                Text(
                  isEdit ? 'Edit Pengajuan Surat' : 'Ajukan Surat Baru',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _jenis,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Jenis Surat'),
                  items: const [
                    DropdownMenuItem(value: 'aktif_kuliah', child: Text('Keterangan Aktif Kuliah')),
                    DropdownMenuItem(value: 'izin', child: Text('Surat Izin')),
                    DropdownMenuItem(value: 'cuti', child: Text('Permohonan Cuti')),
                    DropdownMenuItem(value: 'rekomendasi', child: Text('Surat Rekomendasi')),
                    DropdownMenuItem(value: 'keterangan_lulus', child: Text('Keterangan Lulus')),
                    DropdownMenuItem(value: 'lainnya', child: Text('Lainnya')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _jenis = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _judulCtrl,
                  decoration: InputDecoration(
                    labelText: _jenis == 'lainnya' ? 'Judul Surat (wajib)' : 'Judul Khusus (opsional)',
                  ),
                ),
                if (_isIzinOrCuti) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(true),
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                          icon: const Icon(Icons.event_rounded, size: 17),
                          label: Text(
                            _tglMulai == null ? 'Tgl Mulai' : formatTanggalIndo(formatTanggalIso(_tglMulai!)),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickDate(false),
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                          icon: const Icon(Icons.event_available_rounded, size: 17),
                          label: Text(
                            _tglSelesai == null ? 'Tgl Selesai' : formatTanggalIndo(formatTanggalIso(_tglSelesai!)),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: _keperluanCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Keperluan / Keterangan',
                    hintText: 'Tuliskan tujuan penggunaan surat secara jelas...',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  hasOldLampiran
                      ? 'Ganti Lampiran Pendukung (opsional — lampiran lama tetap tersimpan jika tidak diganti)'
                      : 'Lampiran Pendukung (opsional, otomatis dikompres)',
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
                      Text('Mengompres lampiran...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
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
                ElevatedButton.icon(
                  onPressed: busy ? null : _submit,
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(_saving ? 'Mengirim...' : (isEdit ? 'Simpan Perubahan' : 'Kirim Pengajuan')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
