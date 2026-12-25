import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/keuangan_models.dart';
import '../../../models/krs_models.dart';
import '../../../services/akademik_service.dart';
import '../../../services/keuangan_service.dart';

Future<bool?> showBuatTagihanSheet(
  BuildContext context, {
  required String creatorId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _BuatTagihanSheet(creatorId: creatorId),
  );
}

class _BuatTagihanSheet extends StatefulWidget {
  const _BuatTagihanSheet({required this.creatorId});
  final String creatorId;

  @override
  State<_BuatTagihanSheet> createState() => _BuatTagihanSheetState();
}

class _BuatTagihanSheetState extends State<_BuatTagihanSheet> {
  final _service = KeuanganService();
  final _akademik = AkademikService();
  final _judulCtrl = TextEditingController();
  final _nominalCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();

  bool _loading = true;
  bool _submitting = false;
  String? _error;

  TahunAkademikInfo? _ta;
  List<JenisTagihanItem> _jenisList = [];
  List<MahasantriOption> _mhsList = [];
  JenisTagihanItem? _selectedJenis;
  DateTime? _jatuhTempo = DateTime.now().add(const Duration(days: 14));
  bool _pilihSemua = true;
  final Set<String> _selectedMhs = {};

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _nominalCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    try {
      final fJenis = _service.fetchJenisTagihan();
      final fMhs = _service.fetchMahasantriOptions();
      final fTa = _akademik.fetchActiveTa();
      final jenisAll = await fJenis;
      final mhs = await fMhs;
      final ta = await fTa;
      final active = jenisAll.where((j) => j.isAktif).toList();
      if (!mounted) return;
      final first = active.isNotEmpty ? active.first : null;
      setState(() {
        _ta = ta;
        _jenisList = active;
        _mhsList = mhs;
        _selectedJenis = first;
        if (first != null) _applyJenis(first, ta);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat referensi jenis tagihan & mahasantri.';
        _loading = false;
      });
    }
  }

  void _applyJenis(JenisTagihanItem jenis, TahunAkademikInfo? ta) {
    _judulCtrl.text = ta == null ? jenis.nama : '${jenis.nama} - ${ta.nama}';
    _nominalCtrl.text = jenis.nominalDefault.round().toString();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _jatuhTempo ?? DateTime.now().add(const Duration(days: 14)),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) setState(() => _jatuhTempo = picked);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final jenis = _selectedJenis;
    final nominal = parseRupiahInput(_nominalCtrl.text);
    final targets = _pilihSemua
        ? _mhsList.map((m) => m.id).toList()
        : _selectedMhs.toList();

    if (jenis == null) {
      setState(() => _error = 'Tambahkan jenis tagihan aktif terlebih dahulu.');
      return;
    }
    if (_judulCtrl.text.trim().isEmpty || nominal <= 0) {
      setState(() => _error = 'Judul dan nominal tagihan wajib diisi benar.');
      return;
    }
    if (targets.isEmpty) {
      setState(() => _error = 'Pilih minimal 1 mahasantri penerima tagihan.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _service.createTagihanBatch(
        mahasantriIds: targets,
        jenisTagihanId: jenis.id,
        tahunAkademikId: _ta?.id,
        judul: _judulCtrl.text,
        nominal: nominal,
        dibuatOleh: widget.creatorId,
        jatuhTempo: _jatuhTempo == null ? null : formatTanggalIso(_jatuhTempo!),
        catatan: _catatanCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Gagal membuat tagihan: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.88;
    final parsed = parseRupiahInput(_nominalCtrl.text);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 18),
          child: _loading
              ? const SizedBox(height: 180, child: Center(child: CircularProgressIndicator()))
              : SingleChildScrollView(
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
                      const Text('Buat Tagihan Baru', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      Text(_ta == null ? 'Tahun akademik belum aktif' : 'Periode: ${_ta!.nama}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 14),
                      if (_jenisList.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text('Belum ada jenis tagihan aktif. Tambah dulu melalui menu Jenis Tagihan.', style: TextStyle(color: AppColors.softRoseIcon)),
                        )
                      else ...[
                        DropdownButtonFormField<JenisTagihanItem>(
                          value: _selectedJenis,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Jenis Tagihan'),
                          items: _jenisList
                              .map((j) => DropdownMenuItem(value: j, child: Text('${j.kode} — ${j.nama}', overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _selectedJenis = v;
                              _applyJenis(v, _ta);
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(controller: _judulCtrl, decoration: const InputDecoration(labelText: 'Judul Tagihan')),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nominalCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(labelText: 'Nominal (Rp)', helperText: parsed > 0 ? formatRupiah(parsed) : null),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 46)),
                          icon: const Icon(Icons.event_rounded, size: 18),
                          label: Text(_jatuhTempo == null ? 'Pilih Jatuh Tempo (opsional)' : 'Jatuh Tempo: ${formatTanggalIndo(formatTanggalIso(_jatuhTempo!))}'),
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('Semua Mahasantri Aktif (${_mhsList.length})', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                          value: _pilihSemua,
                          onChanged: (v) => setState(() => _pilihSemua = v),
                        ),
                        if (!_pilihSemua)
                          Container(
                            constraints: const BoxConstraints(maxHeight: 160),
                            decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
                            child: ListView(
                              shrinkWrap: true,
                              children: _mhsList.map((m) {
                                final checked = _selectedMhs.contains(m.id);
                                return CheckboxListTile(
                                  dense: true,
                                  value: checked,
                                  title: Text(m.namaLengkap, style: const TextStyle(fontSize: 13)),
                                  onChanged: (v) => setState(() {
                                    if (v == true) {
                                      _selectedMhs.add(m.id);
                                    } else {
                                      _selectedMhs.remove(m.id);
                                    }
                                  }),
                                );
                              }).toList(),
                            ),
                          ),
                        const SizedBox(height: 10),
                        TextField(controller: _catatanCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Catatan (opsional)')),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.softRoseIcon)),
                      ],
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: (_submitting || _jenisList.isEmpty) ? null : _submit,
                        child: Text(_submitting ? 'Menyimpan...' : 'Terbitkan Tagihan'),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
