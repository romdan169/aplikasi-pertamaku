import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/dosen_models.dart';
import '../../../services/dosen_service.dart';

Future<String?> showPresensiPertemuanSheet(
  BuildContext context, {
  required String kelasId,
  required String dosenId,
  required int nextPertemuanKe,
  PertemuanItem? existing,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PresensiPertemuanSheet(
      kelasId: kelasId,
      dosenId: dosenId,
      nextPertemuanKe: nextPertemuanKe,
      existing: existing,
    ),
  );
}

class _PresensiPertemuanSheet extends StatefulWidget {
  const _PresensiPertemuanSheet({
    required this.kelasId,
    required this.dosenId,
    required this.nextPertemuanKe,
    this.existing,
  });

  final String kelasId;
  final String dosenId;
  final int nextPertemuanKe;
  final PertemuanItem? existing;

  @override
  State<_PresensiPertemuanSheet> createState() =>
      _PresensiPertemuanSheetState();
}

class _PresensiPertemuanSheetState extends State<_PresensiPertemuanSheet> {
  final _service = DosenService();
  late final TextEditingController _keCtrl;
  late final TextEditingController _materiCtrl;
  late final TextEditingController _catatanCtrl;
  late DateTime _tanggal;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _keCtrl = TextEditingController(
      text: (e?.pertemuanKe ?? widget.nextPertemuanKe).toString(),
    );
    _materiCtrl = TextEditingController(text: e?.materi ?? '');
    _catatanCtrl = TextEditingController(text: e?.catatanDosen ?? '');
    _tanggal =
        (e == null ? null : DateTime.tryParse(e.tanggal)) ?? DateTime.now();
  }

  @override
  void dispose() {
    _keCtrl.dispose();
    _materiCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) setState(() => _tanggal = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    final ke = int.tryParse(_keCtrl.text.trim());
    if (ke == null || ke < 1) {
      setState(() => _error = 'Nomor pertemuan minimal 1.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final savedId = await _service.savePertemuan(
        id: widget.existing?.id,
        kelasId: widget.kelasId,
        pertemuanKe: ke,
        tanggal: formatTanggalIso(_tanggal),
        dosenId: widget.dosenId,
        materi: _materiCtrl.text,
        catatanDosen: _catatanCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(savedId);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.code == '23505'
            ? 'Pertemuan ke-$ke sudah terdaftar di kelas ini.'
            : 'Gagal menyimpan pertemuan: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan pertemuan: $e';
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
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isEdit ? 'Edit Sesi Pertemuan' : 'Buka Pertemuan Baru',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _keCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration:
                          const InputDecoration(labelText: 'Pertemuan Ke-'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 52),
                      ),
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(
                        formatTanggalIndo(formatTanggalIso(_tanggal)),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _materiCtrl,
                decoration: const InputDecoration(
                  labelText: 'Materi / Topik Bahasan (opsional)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _catatanCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan Dosen (opsional)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.softRoseIcon,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(
                  _saving
                      ? 'Menyimpan...'
                      : (isEdit ? 'Simpan Perubahan' : 'Buat & Isi Presensi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
