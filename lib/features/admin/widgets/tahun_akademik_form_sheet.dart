import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/tahun_akademik_models.dart';
import '../../../services/tahun_akademik_service.dart';

Future<bool?> showTahunAkademikFormSheet(
  BuildContext context, {
  TahunAkademikDetailItem? item,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _TahunAkademikFormSheet(item: item),
  );
}

class _TahunAkademikFormSheet extends StatefulWidget {
  const _TahunAkademikFormSheet({this.item});
  final TahunAkademikDetailItem? item;

  @override
  State<_TahunAkademikFormSheet> createState() =>
      _TahunAkademikFormSheetState();
}

class _TahunAkademikFormSheetState extends State<_TahunAkademikFormSheet> {
  final _service = TahunAkademikService();

  late final TextEditingController _kodeCtrl;
  late final TextEditingController _namaCtrl;
  late final TextEditingController _tahunCtrl;
  late final TextEditingController _tglMulaiCtrl;
  late final TextEditingController _tglSelesaiCtrl;
  late final TextEditingController _krsMulaiCtrl;
  late final TextEditingController _krsSelesaiCtrl;

  late String _semester;
  String? _tanggalMulai;
  String? _tanggalSelesai;
  String? _krsMulai;
  String? _krsSelesai;
  late bool _isAktif;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    final defaultYear = DateTime.now().year;

    _semester = it?.semester ?? 'ganjil';
    _isAktif = it?.isAktif ?? false;
    _kodeCtrl = TextEditingController(text: it?.kode ?? '');
    _namaCtrl = TextEditingController(text: it?.nama ?? '');
    _tahunCtrl = TextEditingController(
      text: (it?.tahunMulai ?? defaultYear).toString(),
    );

    _tanggalMulai = it?.tanggalMulai;
    _tanggalSelesai = it?.tanggalSelesai;
    _krsMulai = it?.krsMulai;
    _krsSelesai = it?.krsSelesai;

    _tglMulaiCtrl = TextEditingController(
      text: (_tanggalMulai ?? '').isEmpty
          ? ''
          : formatTanggalIndo(_tanggalMulai),
    );
    _tglSelesaiCtrl = TextEditingController(
      text: (_tanggalSelesai ?? '').isEmpty
          ? ''
          : formatTanggalIndo(_tanggalSelesai),
    );
    _krsMulaiCtrl = TextEditingController(
      text: (_krsMulai ?? '').isEmpty ? '' : formatTanggalIndo(_krsMulai),
    );
    _krsSelesaiCtrl = TextEditingController(
      text: (_krsSelesai ?? '').isEmpty ? '' : formatTanggalIndo(_krsSelesai),
    );

    if (it == null) {
      _applyPreset(includeDates: true, updateState: false);
    }
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _namaCtrl.dispose();
    _tahunCtrl.dispose();
    _tglMulaiCtrl.dispose();
    _tglSelesaiCtrl.dispose();
    _krsMulaiCtrl.dispose();
    _krsSelesaiCtrl.dispose();
    super.dispose();
  }

  void _applyPreset({bool includeDates = true, bool updateState = true}) {
    final year = int.tryParse(_tahunCtrl.text.trim()) ?? DateTime.now().year;
    final isGenap = _semester == 'genap';
    final kode = '$year/${year + 1}-${isGenap ? '2' : '1'}';
    final nama = '$year/${year + 1} ${isGenap ? 'Genap' : 'Ganjil'}';
    final mulai = isGenap ? '${year + 1}-02-01' : '$year-09-01';
    final selesai = isGenap ? '${year + 1}-07-31' : '${year + 1}-01-31';

    void apply() {
      _kodeCtrl.text = kode;
      _namaCtrl.text = nama;
      if (includeDates) {
        _tanggalMulai = mulai;
        _tanggalSelesai = selesai;
        _tglMulaiCtrl.text = formatTanggalIndo(mulai);
        _tglSelesaiCtrl.text = formatTanggalIndo(selesai);
      }
      _error = null;
    }

    if (updateState) {
      setState(apply);
    } else {
      apply();
    }
  }

  Future<void> _pickDate({
    required String? current,
    required String helpText,
    required ValueChanged<String> onPicked,
  }) async {
    final now = DateTime.now();
    final minDate = DateTime(2000, 1, 1);
    final maxDate = DateTime(now.year + 10, 12, 31);
    var initial = now;
    if (current != null && current.isNotEmpty) {
      final parsed = DateTime.tryParse(current);
      if (parsed != null) {
        initial = parsed.isBefore(minDate)
            ? minDate
            : (parsed.isAfter(maxDate) ? maxDate : parsed);
      }
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: maxDate,
      helpText: helpText,
    );
    if (picked == null || !mounted) return;
    onPicked(formatTanggalIso(picked));
  }

  Future<void> _save() async {
    if (_saving) return;
    final kode = _kodeCtrl.text.trim();
    final nama = _namaCtrl.text.trim();
    final tahun = int.tryParse(_tahunCtrl.text.trim());

    if (kode.isEmpty) {
      setState(() => _error = 'Kode tahun akademik wajib diisi.');
      return;
    }
    if (nama.isEmpty) {
      setState(() => _error = 'Nama tahun akademik wajib diisi.');
      return;
    }
    if (tahun == null || tahun < 2000 || tahun > 2100) {
      setState(() => _error = 'Tahun mulai harus berupa angka 2000–2100.');
      return;
    }
    if ((_tanggalMulai ?? '').isEmpty || (_tanggalSelesai ?? '').isEmpty) {
      setState(
        () => _error = 'Tanggal mulai dan tanggal selesai wajib dipilih.',
      );
      return;
    }
    if (_tanggalSelesai!.compareTo(_tanggalMulai!) < 0) {
      setState(
        () => _error = 'Tanggal selesai tidak boleh sebelum tanggal mulai.',
      );
      return;
    }
    final hasKrsMulai = (_krsMulai ?? '').isNotEmpty;
    final hasKrsSelesai = (_krsSelesai ?? '').isNotEmpty;
    if (hasKrsMulai != hasKrsSelesai) {
      setState(
        () => _error =
            'Isi kedua tanggal Daftar Kuliah (mulai & selesai), atau kosongkan keduanya.',
      );
      return;
    }
    if (hasKrsMulai &&
        hasKrsSelesai &&
        _krsSelesai!.compareTo(_krsMulai!) < 0) {
      setState(
        () => _error = 'Tanggal selesai Daftar Kuliah tidak boleh sebelum tanggal mulai.',
      );
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveTahunAkademik(
        id: widget.item?.id,
        wasAktif: widget.item?.isAktif ?? false,
        kode: kode,
        nama: nama,
        tahunMulai: tahun,
        semester: _semester,
        tanggalMulai: _tanggalMulai!,
        tanggalSelesai: _tanggalSelesai!,
        krsMulai: _krsMulai,
        krsSelesai: _krsSelesai,
        isAktif: _isAktif,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Gagal menyimpan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.92;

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
                  isEdit ? 'Edit Tahun Akademik' : 'Tambah Tahun Akademik',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    SizedBox(
                      width: 112,
                      child: TextField(
                        controller: _tahunCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Tahun Mulai',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Ganjil'),
                            selected: _semester == 'ganjil',
                            onSelected: (_) =>
                                setState(() => _semester = 'ganjil'),
                          ),
                          ChoiceChip(
                            label: const Text('Genap'),
                            selected: _semester == 'genap',
                            onSelected: (_) =>
                                setState(() => _semester = 'genap'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _saving ? null : () => _applyPreset(includeDates: true),
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                    label: const Text('Isi Kode, Nama & Tanggal Otomatis'),
                  ),
                ),
                TextField(
                  controller: _kodeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kode (unik)',
                    hintText: 'Contoh: 2026/2027-1',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _namaCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Periode',
                    hintText: 'Contoh: 2026/2027 Ganjil',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Rentang Perkuliahan (Wajib)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _tglMulaiCtrl,
                        readOnly: true,
                        onTap: () => _pickDate(
                          current: _tanggalMulai,
                          helpText: 'Tanggal Mulai Perkuliahan',
                          onPicked: (iso) => setState(() {
                            _tanggalMulai = iso;
                            _tglMulaiCtrl.text = formatTanggalIndo(iso);
                          }),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Mulai',
                          suffixIcon: Icon(Icons.calendar_today_outlined, size: 17),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _tglSelesaiCtrl,
                        readOnly: true,
                        onTap: () => _pickDate(
                          current: _tanggalSelesai ?? _tanggalMulai,
                          helpText: 'Tanggal Selesai Perkuliahan',
                          onPicked: (iso) => setState(() {
                            _tanggalSelesai = iso;
                            _tglSelesaiCtrl.text = formatTanggalIndo(iso);
                          }),
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Selesai',
                          suffixIcon: Icon(Icons.calendar_today_outlined, size: 17),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Periode Daftar Kuliah (Opsional)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _krsMulaiCtrl,
                        readOnly: true,
                        onTap: () => _pickDate(
                          current: _krsMulai ?? _tanggalMulai,
                          helpText: 'Mulai Daftar Kuliah',
                          onPicked: (iso) => setState(() {
                            _krsMulai = iso;
                            _krsMulaiCtrl.text = formatTanggalIndo(iso);
                          }),
                        ),
                        decoration: InputDecoration(
                          labelText: 'Mulai Daftar Kuliah',
                          suffixIcon: (_krsMulai ?? '').isEmpty
                              ? const Icon(Icons.event_available_outlined, size: 17)
                              : IconButton(
                                  onPressed: () => setState(() {
                                    _krsMulai = null;
                                    _krsMulaiCtrl.clear();
                                  }),
                                  icon: const Icon(Icons.close_rounded, size: 17),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _krsSelesaiCtrl,
                        readOnly: true,
                        onTap: () => _pickDate(
                          current: _krsSelesai ?? _krsMulai ?? _tanggalMulai,
                          helpText: 'Selesai Daftar Kuliah',
                          onPicked: (iso) => setState(() {
                            _krsSelesai = iso;
                            _krsSelesaiCtrl.text = formatTanggalIndo(iso);
                          }),
                        ),
                        decoration: InputDecoration(
                          labelText: 'Selesai Daftar Kuliah',
                          suffixIcon: (_krsSelesai ?? '').isEmpty
                              ? const Icon(Icons.event_busy_outlined, size: 17)
                              : IconButton(
                                  onPressed: () => setState(() {
                                    _krsSelesai = null;
                                    _krsSelesaiCtrl.clear();
                                  }),
                                  icon: const Icon(Icons.close_rounded, size: 17),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppColors.tealPrimary,
                  title: const Text(
                    'Jadikan Periode Aktif',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Otomatis menonaktifkan periode aktif sebelumnya.',
                    style: TextStyle(fontSize: 11.5),
                  ),
                  value: _isAktif,
                  onChanged: (v) => setState(() => _isAktif = v),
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
                  label: Text(
                    _saving
                        ? 'Menyimpan...'
                        : (isEdit
                            ? 'Simpan Perubahan'
                            : 'Simpan Tahun Akademik'),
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
