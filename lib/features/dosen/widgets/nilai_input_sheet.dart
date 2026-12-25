import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/dosen_models.dart';
import '../../../services/dosen_service.dart';

Future<bool?> showNilaiInputSheet(
  BuildContext context, {
  required NilaiPesertaItem item,
  required String dosenId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _NilaiInputSheet(item: item, dosenId: dosenId),
  );
}

class _NilaiInputSheet extends StatefulWidget {
  const _NilaiInputSheet({required this.item, required this.dosenId});
  final NilaiPesertaItem item;
  final String dosenId;

  @override
  State<_NilaiInputSheet> createState() => _NilaiInputSheetState();
}

class _NilaiInputSheetState extends State<_NilaiInputSheet> {
  final _service = DosenService();
  late final TextEditingController _hadirCtrl;
  late final TextEditingController _tugasCtrl;
  late final TextEditingController _utsCtrl;
  late final TextEditingController _uasCtrl;
  late bool _isPublished;
  bool _saving = false;
  String? _error;

  String _fmtInit(double? v) {
    if (v == null) return '';
    return v == v.truncateToDouble()
        ? v.toInt().toString()
        : v.toStringAsFixed(2);
  }

  double? _parseNum(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _hadirCtrl = TextEditingController(text: _fmtInit(i.nilaiKehadiran));
    _tugasCtrl = TextEditingController(text: _fmtInit(i.nilaiTugas));
    _utsCtrl = TextEditingController(text: _fmtInit(i.nilaiUts));
    _uasCtrl = TextEditingController(text: _fmtInit(i.nilaiUas));
    _isPublished = i.isPublished;
  }

  @override
  void dispose() {
    _hadirCtrl.dispose();
    _tugasCtrl.dispose();
    _utsCtrl.dispose();
    _uasCtrl.dispose();
    super.dispose();
  }

  bool _isValidField(String raw) {
    if (raw.trim().isEmpty) return true;
    final v = _parseNum(raw);
    return v != null && v >= 0 && v <= 100;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_isValidField(_hadirCtrl.text) ||
        !_isValidField(_tugasCtrl.text) ||
        !_isValidField(_utsCtrl.text) ||
        !_isValidField(_uasCtrl.text)) {
      setState(() => _error = 'Setiap nilai harus berupa angka antara 0 sampai 100.');
      return;
    }

    final h = _parseNum(_hadirCtrl.text);
    final t = _parseNum(_tugasCtrl.text);
    final uts = _parseNum(_utsCtrl.text);
    final uas = _parseNum(_uasCtrl.text);
    if (h == null && t == null && uts == null && uas == null) {
      setState(() => _error = 'Isi minimal satu komponen nilai terlebih dahulu.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveNilai(
        krsDetailId: widget.item.krsDetailId,
        dosenId: widget.dosenId,
        kehadiran: h,
        tugas: t,
        uts: uts,
        uas: uas,
        isPublished: _isPublished,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan nilai: $e';
      });
    }
  }

  Widget _scoreField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(labelText: label, hintText: '0 – 100'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.9;
    final h = _parseNum(_hadirCtrl.text);
    final t = _parseNum(_tugasCtrl.text);
    final uts = _parseNum(_utsCtrl.text);
    final uas = _parseNum(_uasCtrl.text);
    final hasAny = h != null || t != null || uts != null || uas != null;
    final validPreview = _isValidField(_hadirCtrl.text) &&
        _isValidField(_tugasCtrl.text) &&
        _isValidField(_utsCtrl.text) &&
        _isValidField(_uasCtrl.text);
    final previewAkhir = hasAny && validPreview
        ? NilaiPesertaItem.hitungNilaiAkhir(h ?? 0, t ?? 0, uts ?? 0, uas ?? 0)
        : null;
    final pct = widget.item.persenKehadiran;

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
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  widget.item.namaLengkap,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'NIM: ${widget.item.nim}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softBlueBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'PRATINJAU NILAI AKHIR',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: AppColors.softBlueIcon,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              previewAkhir == null
                                  ? '-'
                                  : previewAkhir.toStringAsFixed(2),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.indigoDark,
                              ),
                            ),
                            const Text(
                              'Hadir 10% • Tugas 20% • UTS 30% • UAS 40%',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (previewAkhir != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.indigoDark,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Text(
                                NilaiPesertaItem.konversiHuruf(previewAkhir),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                NilaiPesertaItem.konversiBobot(previewAkhir)
                                    .toStringAsFixed(2),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xD9FFFFFF),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (pct != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        _hadirCtrl.text = _fmtInit(pct.clamp(0, 100).toDouble());
                        setState(() {});
                      },
                      icon: const Icon(Icons.sync_rounded, size: 16),
                      label: Text(
                        'Pakai Presensi (${_fmtInit(pct)}%)',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                ] else
                  const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _scoreField(_hadirCtrl, 'Kehadiran (10%)'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _scoreField(_tugasCtrl, 'Tugas (20%)')),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _scoreField(_utsCtrl, 'UTS (30%)')),
                    const SizedBox(width: 10),
                    Expanded(child: _scoreField(_uasCtrl, 'UAS (40%)')),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppColors.tealPrimary,
                  title: const Text(
                    'Publikasikan ke Mahasantri',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Jika aktif, nilai langsung tampil di KHS & Transkrip.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: _isPublished,
                  onChanged: (v) => setState(() => _isPublished = v),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.softRoseIcon,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton.icon(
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
                  label: Text(_saving ? 'Menyimpan...' : 'Simpan Nilai'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
