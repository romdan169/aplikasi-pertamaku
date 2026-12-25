import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_service.dart';

Future<bool?> showMataKuliahSheet(
  BuildContext context, {
  MataKuliahItem? item,
  required List<TakhassusItem> takhassusList,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _MataKuliahSheet(
      item: item,
      takhassusList: takhassusList,
    ),
  );
}

class _MataKuliahSheet extends StatefulWidget {
  const _MataKuliahSheet({this.item, required this.takhassusList});
  final MataKuliahItem? item;
  final List<TakhassusItem> takhassusList;

  @override
  State<_MataKuliahSheet> createState() => _MataKuliahSheetState();
}

class _MataKuliahSheetState extends State<_MataKuliahSheet> {
  final _service = AdminService();
  late final TextEditingController _kodeCtrl;
  late final TextEditingController _namaCtrl;
  late final TextEditingController _kitabCtrl;
  late final TextEditingController _deskripsiCtrl;
  late String _takhassusId;
  late int _sks;
  late int _semester;
  late bool _isWajib;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _kodeCtrl = TextEditingController(text: it?.kodeMk ?? '');
    _namaCtrl = TextEditingController(text: it?.namaMk ?? '');
    _kitabCtrl = TextEditingController(text: it?.kitabRujukan ?? '');
    _deskripsiCtrl = TextEditingController(text: it?.deskripsi ?? '');
    final validTk =
        it != null && widget.takhassusList.any((t) => t.id == it.takhassusId);
    _takhassusId = validTk
        ? it.takhassusId
        : (widget.takhassusList.isNotEmpty
            ? widget.takhassusList.first.id
            : '');
    _sks = (it?.sks ?? 2).clamp(1, 6);
    _semester = (it?.semesterPaket ?? 1).clamp(1, 8);
    _isWajib = it?.isWajib ?? true;
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _namaCtrl.dispose();
    _kitabCtrl.dispose();
    _deskripsiCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final kode = _kodeCtrl.text.trim().toUpperCase();
    final nama = _namaCtrl.text.trim();
    if (_takhassusId.isEmpty) {
      setState(() => _error = 'Pilih program Takhassus terlebih dahulu.');
      return;
    }
    if (kode.isEmpty) {
      setState(() => _error = 'Kode mata kuliah wajib diisi.');
      return;
    }
    if (nama.isEmpty) {
      setState(() => _error = 'Nama mata kuliah wajib diisi.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveMataKuliah(
        id: widget.item?.id,
        takhassusId: _takhassusId,
        kodeMk: kode,
        namaMk: nama,
        sks: _sks,
        semesterPaket: _semester,
        isWajib: _isWajib,
        kitabRujukan: _kitabCtrl.text,
        deskripsi: _deskripsiCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.code == '23505'
            ? 'Kode MK "$kode" sudah digunakan. Gunakan kode lain.'
            : 'Gagal menyimpan mata kuliah: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan mata kuliah: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.9;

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
                  isEdit ? 'Edit Mata Kuliah' : 'Tambah Mata Kuliah',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _takhassusId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Takhassus'),
                  items: [
                    for (final t in widget.takhassusList)
                      DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          '${t.kode} — ${t.nama}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _takhassusId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _kodeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Kode MK (unik)',
                    hintText: 'Contoh: TAF101',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _namaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Mata Kuliah',
                    hintText: 'Contoh: Ulumul Qur\'an',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _sks,
                        decoration: const InputDecoration(labelText: 'SKS'),
                        items: [
                          for (var s = 1; s <= 6; s++)
                            DropdownMenuItem(value: s, child: Text('$s SKS')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _sks = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _semester,
                        decoration: const InputDecoration(
                          labelText: 'Semester Paket',
                        ),
                        items: [
                          for (var sem = 1; sem <= 8; sem++)
                            DropdownMenuItem(
                              value: sem,
                              child: Text('Semester $sem'),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _semester = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppColors.tealPrimary,
                  title: const Text(
                    'Mata Kuliah Wajib',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Matikan jika termasuk mata kuliah pilihan.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: _isWajib,
                  onChanged: (v) => setState(() => _isWajib = v),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _kitabCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kitab Rujukan (opsional)',
                    hintText: 'Contoh: Al-Itqan fi Ulumil Qur\'an',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _deskripsiCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Singkat (opsional)',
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
                  label: Text(
                    _saving
                        ? 'Menyimpan...'
                        : (isEdit ? 'Simpan Perubahan' : 'Tambah Mata Kuliah'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
