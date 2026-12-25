import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/admin_models.dart';
import '../../../models/dosen_models.dart';
import '../../../services/admin_service.dart';

const List<String> kDaftarHari = [
  'senin',
  'selasa',
  'rabu',
  'kamis',
  'jumat',
  'sabtu',
  'ahad',
];

Future<bool?> showKelasJadwalSheet(
  BuildContext context, {
  KelasJadwalAdminItem? item,
  String? initialTaId,
  required List<TahunAkademikItem> taList,
  required List<MataKuliahItem> mkList,
  required List<DosenOption> dosenOptions,
  required List<KelasJadwalAdminItem> existingKelas,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _KelasJadwalSheet(
      item: item,
      initialTaId: initialTaId,
      taList: taList,
      mkList: mkList,
      dosenOptions: dosenOptions,
      existingKelas: existingKelas,
    ),
  );
}

class _KelasJadwalSheet extends StatefulWidget {
  const _KelasJadwalSheet({
    this.item,
    this.initialTaId,
    required this.taList,
    required this.mkList,
    required this.dosenOptions,
    required this.existingKelas,
  });

  final KelasJadwalAdminItem? item;
  final String? initialTaId;
  final List<TahunAkademikItem> taList;
  final List<MataKuliahItem> mkList;
  final List<DosenOption> dosenOptions;
  final List<KelasJadwalAdminItem> existingKelas;

  @override
  State<_KelasJadwalSheet> createState() => _KelasJadwalSheetState();
}

class _KelasJadwalSheetState extends State<_KelasJadwalSheet> {
  final _service = AdminService();
  late final TextEditingController _kelasCtrl;
  late final TextEditingController _ruanganCtrl;
  late final TextEditingController _kuotaCtrl;

  late String _taId;
  late String _mkId;
  late String _dosenId;
  late String _hari;
  late TimeOfDay _jamMulai;
  late TimeOfDay _jamSelesai;
  bool _saving = false;
  String? _error;

  TimeOfDay _parseTime(String raw, TimeOfDay fallback) {
    final parts = raw.split(':');
    if (parts.length < 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return fallback;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  int _parseDbMinutes(String raw) {
    final t = _parseTime(raw, const TimeOfDay(hour: 0, minute: 0));
    return _toMinutes(t);
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _toDbTime(TimeOfDay t) => '${_fmtTime(t)}:00';

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _kelasCtrl = TextEditingController(text: it?.namaKelas ?? 'A');
    _ruanganCtrl = TextEditingController(text: it?.ruangan ?? '');
    _kuotaCtrl = TextEditingController(text: (it?.kuota ?? 40).toString());

    if (it != null && widget.taList.any((t) => t.id == it.tahunAkademikId)) {
      _taId = it.tahunAkademikId;
    } else if (widget.initialTaId != null &&
        widget.taList.any((t) => t.id == widget.initialTaId)) {
      _taId = widget.initialTaId!;
    } else if (widget.taList.isNotEmpty) {
      _taId = widget.taList
          .firstWhere((t) => t.isAktif, orElse: () => widget.taList.first)
          .id;
    } else {
      _taId = '';
    }

    if (it != null && widget.mkList.any((m) => m.id == it.mataKuliahId)) {
      _mkId = it.mataKuliahId;
    } else {
      _mkId = widget.mkList.isNotEmpty ? widget.mkList.first.id : '';
    }

    if (it?.dosenId != null &&
        widget.dosenOptions.any((d) => d.id == it!.dosenId)) {
      _dosenId = it!.dosenId!;
    } else {
      _dosenId = '';
    }

    _hari = it != null && kDaftarHari.contains(it.hari) ? it.hari : 'senin';
    _jamMulai = it != null
        ? _parseTime(it.jamMulai, const TimeOfDay(hour: 8, minute: 0))
        : const TimeOfDay(hour: 8, minute: 0);
    _jamSelesai = it != null
        ? _parseTime(it.jamSelesai, const TimeOfDay(hour: 9, minute: 40))
        : const TimeOfDay(hour: 9, minute: 40);
  }

  @override
  void dispose() {
    _kelasCtrl.dispose();
    _ruanganCtrl.dispose();
    _kuotaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isMulai) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isMulai ? _jamMulai : _jamSelesai,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isMulai) {
        _jamMulai = picked;
      } else {
        _jamSelesai = picked;
      }
    });
  }

  List<String> _findConflicts(String ruangan) {
    final start = _toMinutes(_jamMulai);
    final end = _toMinutes(_jamSelesai);
    final rLower = ruangan.trim().toLowerCase();
    final hits = <String>[];
    for (final k in widget.existingKelas) {
      if (k.id == widget.item?.id) continue;
      if (k.tahunAkademikId != _taId || k.hari != _hari) continue;
      final ks = _parseDbMinutes(k.jamMulai);
      final ke = _parseDbMinutes(k.jamSelesai);
      final overlap = start < ke && ks < end;
      if (!overlap) continue;
      if (_dosenId.isNotEmpty && k.dosenId == _dosenId) {
        hits.add('Dosen bentrok dengan ${k.namaMk} (${k.namaKelas}) ${k.jadwalText}');
      }
      if (rLower.isNotEmpty && (k.ruangan ?? '').trim().toLowerCase() == rLower) {
        hits.add('Ruangan "${k.ruangan}" dipakai ${k.namaMk} (${k.namaKelas}) ${k.jadwalText}');
      }
    }
    return hits;
  }

  Future<bool> _confirmConflicts(List<String> conflicts) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terdeteksi Jadwal Bentrok'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Jadwal ini bertabrakan dengan kelas lain pada TA & hari yang sama:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            for (final c in conflicts)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $c',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.softRoseIcon,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Ubah Jadwal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(110, 40),
              backgroundColor: AppColors.indigoDark,
            ),
            child: const Text('Tetap Simpan'),
          ),
        ],
      ),
    );
    return res == true;
  }

  Future<void> _save() async {
    if (_saving) return;
    final kelas = _kelasCtrl.text.trim().toUpperCase();
    final kuota = int.tryParse(_kuotaCtrl.text.trim());
    if (_taId.isEmpty || _mkId.isEmpty) {
      setState(() => _error = 'Pilih Tahun Akademik dan Mata Kuliah terlebih dahulu.');
      return;
    }
    if (kelas.isEmpty) {
      setState(() => _error = 'Nama kelas wajib diisi (contoh: A atau B).');
      return;
    }
    if (_toMinutes(_jamSelesai) <= _toMinutes(_jamMulai)) {
      setState(() => _error = 'Jam selesai harus lebih akhir dari jam mulai.');
      return;
    }
    if (kuota == null || kuota < 1 || kuota > 500) {
      setState(() => _error = 'Kuota harus berupa angka antara 1 sampai 500.');
      return;
    }

    final duplicate = widget.existingKelas.any(
      (k) =>
          k.id != widget.item?.id &&
          k.tahunAkademikId == _taId &&
          k.mataKuliahId == _mkId &&
          k.namaKelas.trim().toUpperCase() == kelas,
    );
    if (duplicate) {
      final mkNama = widget.mkList.firstWhere((m) => m.id == _mkId).namaMk;
      setState(
        () => _error = 'Kelas $mkNama ($kelas) sudah ada pada Tahun Akademik ini.',
      );
      return;
    }

    final conflicts = _findConflicts(_ruanganCtrl.text);
    if (conflicts.isNotEmpty) {
      final proceed = await _confirmConflicts(conflicts);
      if (!proceed || !mounted) return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveKelasJadwal(
        id: widget.item?.id,
        tahunAkademikId: _taId,
        mataKuliahId: _mkId,
        dosenId: _dosenId,
        namaKelas: kelas,
        hari: _hari,
        jamMulai: _toDbTime(_jamMulai),
        jamSelesai: _toDbTime(_jamSelesai),
        kuota: kuota,
        ruangan: _ruanganCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.code == '23505'
            ? 'Kombinasi TA, Mata Kuliah, dan Nama Kelas sudah ada.'
            : 'Gagal menyimpan jadwal kelas: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan jadwal kelas: $e';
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
                  isEdit ? 'Edit Jadwal & Kelas' : 'Tambah Jadwal & Kelas',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _taId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Tahun Akademik'),
                  items: [
                    for (final t in widget.taList)
                      DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          t.isAktif ? '${t.nama} (Aktif)' : t.nama,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _taId = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _mkId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Mata Kuliah'),
                  items: [
                    for (final m in widget.mkList)
                      DropdownMenuItem(
                        value: m.id,
                        child: Text(
                          '${m.kodeMk} — ${m.namaMk} (${m.sks} SKS)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _mkId = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _dosenId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Dosen Pengampu (opsional)',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Belum ditentukan'),
                    ),
                    for (final d in widget.dosenOptions)
                      DropdownMenuItem(
                        value: d.id,
                        child: Text(
                          d.namaGelar,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _dosenId = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _kelasCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Nama Kelas',
                          hintText: 'A / B',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _hari,
                        decoration: const InputDecoration(labelText: 'Hari'),
                        items: [
                          for (final h in kDaftarHari)
                            DropdownMenuItem(
                              value: h,
                              child: Text(formatHariLabel(h)),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _hari = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickTime(true),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 50),
                        ),
                        icon: const Icon(Icons.schedule_rounded, size: 17),
                        label: Text('Mulai: ${_fmtTime(_jamMulai)}'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickTime(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 50),
                        ),
                        icon: const Icon(Icons.schedule_rounded, size: 17),
                        label: Text('Selesai: ${_fmtTime(_jamSelesai)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _ruanganCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Ruangan (opsional)',
                          hintText: 'Contoh: Ruang 201',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _kuotaCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(labelText: 'Kuota'),
                      ),
                    ),
                  ],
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
                        : (isEdit ? 'Simpan Perubahan' : 'Tambah Kelas'),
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
