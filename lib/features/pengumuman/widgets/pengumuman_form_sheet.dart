import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/pengumuman_models.dart';
import '../../../services/pengumuman_service.dart';

Future<bool?> showPengumumanFormSheet(
  BuildContext context, {
  PengumumanItem? item,
  required String userId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _PengumumanFormSheet(item: item, userId: userId),
  );
}

class _PengumumanFormSheet extends StatefulWidget {
  const _PengumumanFormSheet({this.item, required this.userId});
  final PengumumanItem? item;
  final String userId;

  @override
  State<_PengumumanFormSheet> createState() => _PengumumanFormSheetState();
}

class _PengumumanFormSheetState extends State<_PengumumanFormSheet> {
  final _service = PengumumanService();
  late final TextEditingController _judulCtrl;
  late final TextEditingController _isiCtrl;
  late final TextEditingController _lampiranCtrl;
  late String _kategori;
  late Set<String> _selectedRoles;
  late bool _isPinned;
  late bool _isPublished;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _judulCtrl = TextEditingController(text: it?.judul ?? '');
    _isiCtrl = TextEditingController(text: it?.isi ?? '');
    _lampiranCtrl = TextEditingController(text: it?.lampiranUrl ?? '');
    _kategori = (it != null && kPengumumanKategori.contains(it.kategori))
        ? it.kategori
        : 'umum';
    _selectedRoles = (it != null && it.targetRoles.isNotEmpty)
        ? it.targetRoles.toSet()
        : kSemuaRoleSanad.toSet();
    _isPinned = it?.isPinned ?? false;
    _isPublished = it?.isPublished ?? true;
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _isiCtrl.dispose();
    _lampiranCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final judul = _judulCtrl.text.trim();
    final isi = _isiCtrl.text.trim();
    final url = _lampiranCtrl.text.trim();
    if (judul.isEmpty) {
      setState(() => _error = 'Judul pengumuman wajib diisi.');
      return;
    }
    if (isi.isEmpty) {
      setState(() => _error = 'Isi pengumuman wajib diisi.');
      return;
    }
    if (_selectedRoles.isEmpty) {
      setState(() => _error = 'Pilih minimal satu target peran.');
      return;
    }
    if (url.isNotEmpty &&
        !url.startsWith('https://') &&
        !url.startsWith('http://')) {
      setState(
        () => _error = 'Tautan lampiran harus diawali http:// atau https://.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.savePengumuman(
        id: widget.item?.id,
        judul: judul,
        isi: isi,
        kategori: _kategori,
        targetRoles: _selectedRoles.toList(),
        lampiranUrl: url,
        isPinned: _isPinned,
        isPublished: _isPublished,
        dibuatOleh: widget.userId,
        existingPublishedAt: widget.item?.publishedAt,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan pengumuman: $e';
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
                  isEdit ? 'Edit Pengumuman' : 'Buat Pengumuman',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _judulCtrl,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Judul Pengumuman',
                    hintText: 'Contoh: Jadwal UTS Semester Genap',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _kategori,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    for (final k in kPengumumanKategori)
                      DropdownMenuItem(
                        value: k,
                        child: Text(PengumumanItem.kategoriLabel(k)),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _kategori = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _isiCtrl,
                  minLines: 4,
                  maxLines: 8,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Isi Pengumuman',
                    alignLabelWithHint: true,
                    hintText: 'Tulis informasi lengkap di sini...',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _lampiranCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Tautan Lampiran (opsional)',
                    hintText: 'https://...',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Target Peran',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(
                        () => _selectedRoles = kSemuaRoleSanad.toSet(),
                      ),
                      child: const Text('Semua Peran'),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in kSemuaRoleSanad)
                      FilterChip(
                        label: Text(PengumumanItem.roleLabel(r)),
                        selected: _selectedRoles.contains(r),
                        onSelected: (on) {
                          setState(() {
                            if (on) {
                              _selectedRoles.add(r);
                            } else {
                              _selectedRoles.remove(r);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppColors.tealPrimary,
                  title: const Text(
                    'Sematkan di Atas',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Tampilkan selalu di urutan paling atas.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: _isPinned,
                  onChanged: (v) => setState(() => _isPinned = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppColors.tealPrimary,
                  title: const Text(
                    'Publikasikan Sekarang',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Jika nonaktif, disimpan sebagai Draft.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: _isPublished,
                  onChanged: (v) => setState(() => _isPublished = v),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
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
                  label: Text(
                    _saving
                        ? 'Menyimpan...'
                        : (isEdit ? 'Simpan Perubahan' : 'Simpan Pengumuman'),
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
