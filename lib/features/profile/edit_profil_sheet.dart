import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_compressor.dart';
import '../../models/user_profile.dart';
import '../../services/profile_service.dart';
import 'widgets/profile_avatar.dart';

Future<bool?> showEditProfilSheet(
  BuildContext context, {
  required UserProfile profile,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _EditProfilSheet(profile: profile),
  );
}

class _EditProfilSheet extends StatefulWidget {
  const _EditProfilSheet({required this.profile});
  final UserProfile profile;

  @override
  State<_EditProfilSheet> createState() => _EditProfilSheetState();
}

class _EditProfilSheetState extends State<_EditProfilSheet> {
  final _service = ProfileService();
  final _picker = ImagePicker();

  late final TextEditingController _namaCtrl;
  late final TextEditingController _noHpCtrl;
  late final TextEditingController _tempatLahirCtrl;
  late final TextEditingController _tglLahirCtrl;
  late final TextEditingController _alamatCtrl;

  String? _jenisKelamin;
  String? _tanggalLahir;
  Uint8List? _newAvatarBytes;
  String? _newAvatarExt;
  String? _newAvatarContentType;
  String? _sizeSummary;
  bool _removeAvatar = false;
  bool _compressing = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _namaCtrl = TextEditingController(text: p.namaLengkap);
    _noHpCtrl = TextEditingController(text: p.noHp ?? '');
    _tempatLahirCtrl = TextEditingController(text: p.tempatLahir ?? '');
    _alamatCtrl = TextEditingController(text: p.alamat ?? '');

    final rawJk = p.jenisKelamin?.trim().toUpperCase();
    _jenisKelamin = (rawJk == 'L' || rawJk == 'P') ? rawJk : null;

    final rawTgl = p.tanggalLahir?.trim() ?? '';
    _tanggalLahir = rawTgl.isEmpty ? null : rawTgl;
    _tglLahirCtrl = TextEditingController(
      text: _tanggalLahir == null ? '' : formatTanggalIndo(_tanggalLahir),
    );
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _noHpCtrl.dispose();
    _tempatLahirCtrl.dispose();
    _tglLahirCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  bool get _hasVisiblePhoto {
    if (_newAvatarBytes != null) return true;
    if (_removeAvatar) return false;
    return (widget.profile.fotoUrl ?? '').trim().isNotEmpty;
  }

  Future<void> _pickPhoto() async {
    if (_saving || _compressing) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.indigoDark,
              ),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_camera_outlined,
                color: AppColors.tealDark,
              ),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      const preset = ImageCompressPreset.avatar;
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
        _newAvatarBytes = result.bytes;
        _newAvatarExt = result.ext;
        _newAvatarContentType = result.contentType;
        _sizeSummary = result.summaryLabel;
        _removeAvatar = false;
        _compressing = false;
        _error = null;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _compressing = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _compressing = false;
        _error = 'Gagal memproses foto: $e';
      });
    }
  }

  Future<void> _pickTanggalLahir() async {
    final now = DateTime.now();
    final minDate = DateTime(1940, 1, 1);
    var initial = DateTime(2002, 1, 1);
    if (_tanggalLahir != null) {
      final parsed = DateTime.tryParse(_tanggalLahir!);
      if (parsed != null) {
        initial = parsed.isAfter(now)
            ? now
            : (parsed.isBefore(minDate) ? minDate : parsed);
      }
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: now,
      helpText: 'Pilih Tanggal Lahir',
    );
    if (picked == null || !mounted) return;
    final iso = formatTanggalIso(picked);
    setState(() {
      _tanggalLahir = iso;
      _tglLahirCtrl.text = formatTanggalIndo(iso);
    });
  }

  Future<void> _save() async {
    if (_saving || _compressing) return;
    final nama = _namaCtrl.text.trim();
    if (nama.isEmpty) {
      setState(() => _error = 'Nama lengkap wajib diisi.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveProfile(
        userId: widget.profile.id,
        namaLengkap: nama,
        noHp: _noHpCtrl.text,
        jenisKelamin: _jenisKelamin,
        tempatLahir: _tempatLahirCtrl.text,
        tanggalLahir: _tanggalLahir,
        alamat: _alamatCtrl.text,
        oldFotoUrl: widget.profile.fotoUrl,
        newAvatarBytes: _newAvatarBytes,
        newAvatarExt: _newAvatarExt,
        newAvatarContentType: _newAvatarContentType,
        removeAvatar: _removeAvatar,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan profil: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.92;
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
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Edit Profil',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: busy ? null : _pickPhoto,
                        child: ProfileAvatar(
                          profile: widget.profile,
                          radius: 44,
                          backgroundColor: widget.profile.role.badgeBg,
                          textColor: widget.profile.role.badgeFg,
                          localBytes: _newAvatarBytes,
                          forceEmpty: _removeAvatar,
                          showEditBadge: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          TextButton.icon(
                            onPressed: busy ? null : _pickPhoto,
                            icon: const Icon(Icons.photo_camera_outlined, size: 16),
                            label: const Text('Ganti Foto'),
                          ),
                          if (_hasVisiblePhoto)
                            TextButton.icon(
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                        _newAvatarBytes = null;
                                        _newAvatarExt = null;
                                        _newAvatarContentType = null;
                                        _sizeSummary = null;
                                        _removeAvatar = true;
                                      }),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                                color: AppColors.softRoseIcon,
                              ),
                              label: const Text(
                                'Hapus',
                                style: TextStyle(
                                  color: AppColors.softRoseIcon,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (_compressing)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                              SizedBox(width: 6),
                              Text('Mengompres foto...', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            ],
                          ),
                        )
                      else if (_sizeSummary != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            'Siap unggah: $_sizeSummary',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.tealDark,
                            ),
                          ),
                        ),
                      const Text(
                        'Otomatis dikompres • Maksimal 512 KB',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _namaCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noHpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'No. HP / WhatsApp',
                    hintText: '08...',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  value: _jenisKelamin,
                  decoration: const InputDecoration(
                    labelText: 'Jenis Kelamin',
                  ),
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Belum diisi'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'L',
                      child: Text('Laki-laki'),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'P',
                      child: Text('Perempuan'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _jenisKelamin = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _tempatLahirCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Tempat Lahir',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _tglLahirCtrl,
                  readOnly: true,
                  onTap: _pickTanggalLahir,
                  decoration: InputDecoration(
                    labelText: 'Tanggal Lahir',
                    hintText: 'Ketuk untuk memilih tanggal',
                    suffixIcon: _tanggalLahir == null
                        ? const Icon(Icons.calendar_today_outlined, size: 18)
                        : IconButton(
                            onPressed: () => setState(() {
                              _tanggalLahir = null;
                              _tglLahirCtrl.clear();
                            }),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _alamatCtrl,
                  minLines: 2,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Alamat',
                    alignLabelWithHint: true,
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
                  onPressed: busy ? null : _save,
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
                    _saving ? 'Menyimpan...' : 'Simpan Profil',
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
