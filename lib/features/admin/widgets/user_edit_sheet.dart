import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/admin_models.dart';
import '../../../services/admin_service.dart';

Future<bool?> showUserEditSheet(
  BuildContext context, {
  required AdminUserItem user,
  required List<TakhassusItem> takhassusList,
  required List<DosenOption> dosenOptions,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _UserEditSheet(
      user: user,
      takhassusList: takhassusList,
      dosenOptions: dosenOptions,
    ),
  );
}

class _UserEditSheet extends StatefulWidget {
  const _UserEditSheet({
    required this.user,
    required this.takhassusList,
    required this.dosenOptions,
  });

  final AdminUserItem user;
  final List<TakhassusItem> takhassusList;
  final List<DosenOption> dosenOptions;

  @override
  State<_UserEditSheet> createState() => _UserEditSheetState();
}

class _UserEditSheetState extends State<_UserEditSheet> {
  final _service = AdminService();
  late final TextEditingController _namaCtrl;
  late final TextEditingController _noHpCtrl;
  late final TextEditingController _tempatLahirCtrl;
  late final TextEditingController _alamatCtrl;

  late final TextEditingController _nimCtrl;
  late final TextEditingController _angkatanCtrl;
  late final TextEditingController _semesterCtrl;
  late final TextEditingController _namaWaliCtrl;
  late final TextEditingController _noHpWaliCtrl;

  late final TextEditingController _nidnCtrl;
  late final TextEditingController _gelarDepanCtrl;
  late final TextEditingController _gelarBelakangCtrl;
  late final TextEditingController _jabatanCtrl;
  late final TextEditingController _keahlianCtrl;

  late String _role;
  late bool _isActive;
  late String _jk;
  DateTime? _tglLahir;

  late String _mTakhassusId;
  late String _mStatus;
  late String _dosenWaliId;
  late String _dTakhassusId;

  bool _saving = false;
  String? _error;

  bool _hasTk(String? id) =>
      id != null && widget.takhassusList.any((t) => t.id == id);

  bool _hasDosen(String? id) =>
      id != null && widget.dosenOptions.any((d) => d.id == id);

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _namaCtrl = TextEditingController(text: u.namaLengkap);
    _noHpCtrl = TextEditingController(text: u.noHp ?? '');
    _tempatLahirCtrl = TextEditingController(text: u.tempatLahir ?? '');
    _alamatCtrl = TextEditingController(text: u.alamat ?? '');

    _nimCtrl = TextEditingController(text: u.nim ?? '');
    _angkatanCtrl = TextEditingController(
      text: (u.angkatan ?? DateTime.now().year).toString(),
    );
    _semesterCtrl = TextEditingController(
      text: (u.semesterAktif ?? 1).toString(),
    );
    _namaWaliCtrl = TextEditingController(text: u.namaWali ?? '');
    _noHpWaliCtrl = TextEditingController(text: u.noHpWali ?? '');

    _nidnCtrl = TextEditingController(text: u.nidn ?? '');
    _gelarDepanCtrl = TextEditingController(text: u.gelarDepan ?? '');
    _gelarBelakangCtrl = TextEditingController(text: u.gelarBelakang ?? '');
    _jabatanCtrl = TextEditingController(text: u.jabatanAkademik ?? '');
    _keahlianCtrl = TextEditingController(text: u.bidangKeahlian ?? '');

    _role = u.role;
    _isActive = u.isActive;
    _jk = (u.jenisKelamin == 'L' || u.jenisKelamin == 'P')
        ? u.jenisKelamin!
        : '';
    _tglLahir =
        u.tanggalLahir == null ? null : DateTime.tryParse(u.tanggalLahir!);

    _mTakhassusId = _hasTk(u.mahasantriTakhassusId)
        ? u.mahasantriTakhassusId!
        : (widget.takhassusList.isNotEmpty
            ? widget.takhassusList.first.id
            : '');
    _mStatus = const {'aktif', 'cuti', 'nonaktif', 'lulus', 'keluar'}
            .contains(u.statusMahasantri)
        ? u.statusMahasantri!
        : 'aktif';
    _dosenWaliId = _hasDosen(u.dosenWaliId) ? u.dosenWaliId! : '';
    _dTakhassusId = _hasTk(u.dosenTakhassusId) ? u.dosenTakhassusId! : '';
  }

  @override
  void dispose() {
    for (final c in [
      _namaCtrl,
      _noHpCtrl,
      _tempatLahirCtrl,
      _alamatCtrl,
      _nimCtrl,
      _angkatanCtrl,
      _semesterCtrl,
      _namaWaliCtrl,
      _noHpWaliCtrl,
      _nidnCtrl,
      _gelarDepanCtrl,
      _gelarBelakangCtrl,
      _jabatanCtrl,
      _keahlianCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTglLahir() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tglLahir ?? DateTime(2004, 1, 1),
      firstDate: DateTime(1940),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) setState(() => _tglLahir = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_namaCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nama lengkap wajib diisi.');
      return;
    }

    int? angkatan;
    int? semester;
    final saveMahasantri = _role == 'mahasantri';
    if (saveMahasantri) {
      if (_nimCtrl.text.trim().isEmpty) {
        setState(() => _error = 'NIM wajib diisi untuk peran Mahasantri.');
        return;
      }
      if (_mTakhassusId.isEmpty) {
        setState(() => _error = 'Pilih program Takhassus terlebih dahulu.');
        return;
      }
      angkatan = int.tryParse(_angkatanCtrl.text.trim());
      if (angkatan == null || angkatan < 2000) {
        setState(() => _error = 'Angkatan harus berupa tahun minimal 2000.');
        return;
      }
      semester = int.tryParse(_semesterCtrl.text.trim());
      if (semester == null || semester < 1 || semester > 8) {
        setState(() => _error = 'Semester aktif harus antara 1 sampai 8.');
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveUserProfile(
        userId: widget.user.id,
        namaLengkap: _namaCtrl.text,
        role: _role,
        isActive: _isActive,
        noHp: _noHpCtrl.text,
        jenisKelamin: _jk,
        tempatLahir: _tempatLahirCtrl.text,
        tanggalLahir: _tglLahir == null ? null : formatTanggalIso(_tglLahir!),
        alamat: _alamatCtrl.text,
        saveMahasantri: saveMahasantri,
        nim: _nimCtrl.text,
        mahasantriTakhassusId: _mTakhassusId,
        angkatan: angkatan,
        semesterAktif: semester,
        statusMahasantri: _mStatus,
        dosenWaliId: _dosenWaliId,
        namaWali: _namaWaliCtrl.text,
        noHpWali: _noHpWaliCtrl.text,
        saveDosen: _role == 'dosen',
        nidn: _nidnCtrl.text,
        gelarDepan: _gelarDepanCtrl.text,
        gelarBelakang: _gelarBelakangCtrl.text,
        jabatanAkademik: _jabatanCtrl.text,
        bidangKeahlian: _keahlianCtrl.text,
        dosenTakhassusId: _dTakhassusId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.code == '23505'
            ? 'NIM atau NIDN tersebut sudah digunakan pengguna lain.'
            : 'Gagal menyimpan data: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan data: $e';
      });
    }
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: AppColors.indigoLight,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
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
                const Text(
                  'Edit Data Pengguna',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                if ((widget.user.email ?? '').isNotEmpty)
                  Text(
                    widget.user.email!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                _sectionLabel('PROFIL UTAMA'),
                TextField(
                  controller: _namaCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _role,
                        decoration: const InputDecoration(labelText: 'Peran'),
                        items: const [
                          DropdownMenuItem(value: 'mahasantri', child: Text('Mahasantri')),
                          DropdownMenuItem(value: 'dosen', child: Text('Dosen')),
                          DropdownMenuItem(value: 'admin', child: Text('Admin')),
                          DropdownMenuItem(value: 'bendahara', child: Text('Bendahara')),
                          DropdownMenuItem(value: 'mudir', child: Text('Mudir')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _role = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _jk,
                        decoration: const InputDecoration(labelText: 'Gender'),
                        items: const [
                          DropdownMenuItem(value: '', child: Text('Belum diisi')),
                          DropdownMenuItem(value: 'L', child: Text('Laki-laki')),
                          DropdownMenuItem(value: 'P', child: Text('Perempuan')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _jk = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noHpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'No. HP / WhatsApp'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tempatLahirCtrl,
                        decoration: const InputDecoration(labelText: 'Tempat Lahir'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickTglLahir,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        icon: const Icon(Icons.cake_outlined, size: 17),
                        label: Text(
                          _tglLahir == null
                              ? 'Tgl Lahir'
                              : formatTanggalIndo(formatTanggalIso(_tglLahir!)),
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _alamatCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Alamat'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppColors.tealPrimary,
                  title: const Text(
                    'Akun Aktif',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
                if (_role == 'mahasantri') ...[
                  _sectionLabel('DATA MAHASANTRI'),
                  TextField(
                    controller: _nimCtrl,
                    decoration: const InputDecoration(labelText: 'NIM (wajib)'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _mTakhassusId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Takhassus'),
                    items: [
                      if (widget.takhassusList.isEmpty)
                        const DropdownMenuItem(value: '', child: Text('Belum ada data')),
                      for (final t in widget.takhassusList)
                        DropdownMenuItem(value: t.id, child: Text('${t.kode} — ${t.nama}')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _mTakhassusId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _angkatanCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'Angkatan'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _semesterCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(labelText: 'Semester (1-8)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _mStatus,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                            DropdownMenuItem(value: 'cuti', child: Text('Cuti')),
                            DropdownMenuItem(value: 'nonaktif', child: Text('Nonaktif')),
                            DropdownMenuItem(value: 'lulus', child: Text('Lulus')),
                            DropdownMenuItem(value: 'keluar', child: Text('Keluar')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _mStatus = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _dosenWaliId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Dosen Wali (opsional)'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Belum ditentukan')),
                      for (final d in widget.dosenOptions)
                        DropdownMenuItem(
                          value: d.id,
                          child: Text(d.namaGelar, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _dosenWaliId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _namaWaliCtrl,
                          decoration: const InputDecoration(labelText: 'Nama Wali'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _noHpWaliCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: 'No. HP Wali'),
                        ),
                      ),
                    ],
                  ),
                ],
                if (_role == 'dosen') ...[
                  _sectionLabel('DATA DOSEN'),
                  TextField(
                    controller: _nidnCtrl,
                    decoration: const InputDecoration(labelText: 'NIDN (opsional)'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _gelarDepanCtrl,
                          decoration: const InputDecoration(labelText: 'Gelar Depan'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _gelarBelakangCtrl,
                          decoration: const InputDecoration(labelText: 'Gelar Belakang'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _jabatanCtrl,
                    decoration: const InputDecoration(labelText: 'Jabatan Akademik'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _keahlianCtrl,
                    decoration: const InputDecoration(labelText: 'Bidang Keahlian'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _dTakhassusId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Homebase Takhassus'),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('Belum ditentukan')),
                      for (final t in widget.takhassusList)
                        DropdownMenuItem(value: t.id, child: Text('${t.kode} — ${t.nama}')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _dTakhassusId = v);
                    },
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.softRoseIcon),
                  ),
                ],
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_rounded, size: 18),
                  label: Text(_saving ? 'Menyimpan...' : 'Simpan Data Pengguna'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
