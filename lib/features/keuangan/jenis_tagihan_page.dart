import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/keuangan_badge.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/keuangan_models.dart';
import '../../services/keuangan_service.dart';

class JenisTagihanPage extends StatefulWidget {
  const JenisTagihanPage({super.key});

  @override
  State<JenisTagihanPage> createState() => _JenisTagihanPageState();
}

class _JenisTagihanPageState extends State<JenisTagihanPage> {
  final _service = KeuanganService();
  bool _loading = true;
  String? _error;
  List<JenisTagihanItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _service.fetchJenisTagihan();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat jenis tagihan. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  Future<void> _openForm([JenisTagihanItem? item]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _JenisTagihanFormSheet(existing: item),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(item == null ? 'Jenis tagihan ditambahkan.' : 'Jenis tagihan diperbarui.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Jenis Tagihan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.tealPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : _items.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.category_outlined,
                      title: 'Belum Ada Jenis Tagihan',
                      message: 'Tambahkan kategori seperti SPP, Daftar Ulang, atau Ujian.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.tealPrimary,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final item = _items[i];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 12, offset: Offset(0, 4))],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          StatusBadge(label: item.kode, bgColor: AppColors.softBlueBg, fgColor: AppColors.softBlueIcon),
                                          const SizedBox(width: 6),
                                          StatusBadge(
                                            label: item.isAktif ? 'Aktif' : 'Nonaktif',
                                            bgColor: item.isAktif ? AppColors.softTealBg : const Color(0xFFEEF0F6),
                                            fgColor: item.isAktif ? AppColors.softTealIcon : AppColors.textSecondary,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(item.nama, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                      const SizedBox(height: 2),
                                      Text('${formatRupiah(item.nominalDefault)} • ${KeuanganBadge.periodeLabel(item.periode)}', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                      if (item.deskripsi != null && item.deskripsi!.isNotEmpty)
                                        Text(item.deskripsi!, style: const TextStyle(fontSize: 11.5, color: AppColors.indigoLight)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _openForm(item),
                                  icon: const Icon(Icons.edit_outlined, color: AppColors.indigoLight),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class _JenisTagihanFormSheet extends StatefulWidget {
  const _JenisTagihanFormSheet({this.existing});
  final JenisTagihanItem? existing;

  @override
  State<_JenisTagihanFormSheet> createState() => _JenisTagihanFormSheetState();
}

class _JenisTagihanFormSheetState extends State<_JenisTagihanFormSheet> {
  final _service = KeuanganService();
  late final TextEditingController _kodeCtrl;
  late final TextEditingController _namaCtrl;
  late final TextEditingController _nominalCtrl;
  late final TextEditingController _deskCtrl;
  late String _periode;
  late bool _aktif;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _kodeCtrl = TextEditingController(text: e?.kode ?? '');
    _namaCtrl = TextEditingController(text: e?.nama ?? '');
    _nominalCtrl = TextEditingController(text: e == null ? '' : e.nominalDefault.round().toString());
    _deskCtrl = TextEditingController(text: e?.deskripsi ?? '');
    _periode = e?.periode ?? 'semester';
    _aktif = e?.isAktif ?? true;
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _namaCtrl.dispose();
    _nominalCtrl.dispose();
    _deskCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final kode = _kodeCtrl.text.trim();
    final nama = _namaCtrl.text.trim();
    final nominal = parseRupiahInput(_nominalCtrl.text);
    if (kode.isEmpty || nama.isEmpty || nominal < 0) {
      setState(() => _error = 'Kode, nama, dan nominal default wajib valid.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveJenisTagihan(
        id: widget.existing?.id,
        kode: kode,
        nama: nama,
        nominalDefault: nominal,
        periode: _periode,
        isAktif: _aktif,
        deskripsi: _deskCtrl.text,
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
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final parsed = parseRupiahInput(_nominalCtrl.text);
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
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 14),
              Text(widget.existing == null ? 'Tambah Jenis Tagihan' : 'Edit Jenis Tagihan', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              TextField(controller: _kodeCtrl, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Kode (mis. SPP, UAS)')),
              const SizedBox(height: 10),
              TextField(controller: _namaCtrl, decoration: const InputDecoration(labelText: 'Nama Tagihan')),
              const SizedBox(height: 10),
              TextField(
                controller: _nominalCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: 'Nominal Default (Rp)', helperText: parsed > 0 ? formatRupiah(parsed) : null),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _periode,
                decoration: const InputDecoration(labelText: 'Periode'),
                items: const [
                  DropdownMenuItem(value: 'semester', child: Text('Semester')),
                  DropdownMenuItem(value: 'bulanan', child: Text('Bulanan')),
                  DropdownMenuItem(value: 'tahunan', child: Text('Tahunan')),
                  DropdownMenuItem(value: 'sekali', child: Text('Sekali Bayar')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _periode = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(controller: _deskCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi (opsional)')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktif digunakan', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                value: _aktif,
                onChanged: (v) => setState(() => _aktif = v),
              ),
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.softRoseIcon)),
                const SizedBox(height: 8),
              ],
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
