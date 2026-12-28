import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_models.dart';
import '../../models/dosen_models.dart';
import '../../services/admin_service.dart';
import 'widgets/kelas_jadwal_sheet.dart';

class KelasJadwalPage extends StatefulWidget {
  const KelasJadwalPage({super.key});

  @override
  State<KelasJadwalPage> createState() => _KelasJadwalPageState();
}

class _KelasJadwalPageState extends State<KelasJadwalPage> {
  final _service = AdminService();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  bool _deleting = false;
  bool _initialized = false;
  String? _error;
  String _selectedTaId = 'semua';
  String _hariFilter = 'semua';

  List<KelasJadwalAdminItem> _kelas = [];
  List<TahunAkademikItem> _taList = [];
  List<MataKuliahItem> _mkList = [];
  List<DosenOption> _dosenOptions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.fetchKelasJadwal(),
        _service.fetchTahunAkademik(),
        _service.fetchMataKuliah(),
        _service.fetchDosenOptions(),
      ]);
      if (!mounted) return;
      final taList = results[1] as List<TahunAkademikItem>;
      var selTa = _selectedTaId;
      if (!_initialized) {
        final active = taList.where((t) => t.isAktif).toList();
        selTa = active.isNotEmpty ? active.first.id : 'semua';
        _initialized = true;
      } else if (selTa != 'semua' && !taList.any((t) => t.id == selTa)) {
        selTa = 'semua';
      }
      setState(() {
        _kelas = results[0] as List<KelasJadwalAdminItem>;
        _taList = taList;
        _mkList = results[2] as List<MataKuliahItem>;
        _dosenOptions = results[3] as List<DosenOption>;
        _selectedTaId = selTa;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat jadwal & kelas: $e';
        _loading = false;
      });
    }
  }

  List<KelasJadwalAdminItem> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _kelas.where((k) {
      if (_selectedTaId != 'semua' && k.tahunAkademikId != _selectedTaId) {
        return false;
      }
      if (_hariFilter != 'semua' && k.hari != _hariFilter) return false;
      if (q.isEmpty) return true;
      return k.namaMk.toLowerCase().contains(q) ||
          k.kodeMk.toLowerCase().contains(q) ||
          k.namaKelas.toLowerCase().contains(q) ||
          (k.dosenNama ?? '').toLowerCase().contains(q) ||
          (k.ruangan ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openForm([KelasJadwalAdminItem? item]) async {
    if (_taList.isEmpty || _mkList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pastikan Tahun Akademik dan Mata Kuliah sudah tersedia sebelum membuat kelas.',
          ),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final ok = await showKelasJadwalSheet(
      context,
      item: item,
      initialTaId: _selectedTaId == 'semua' ? null : _selectedTaId,
      taList: _taList,
      mkList: _mkList,
      dosenOptions: _dosenOptions,
      existingKelas: _kelas,
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            item == null
                ? 'Kelas jadwal baru berhasil ditambahkan.'
                : 'Kelas ${item.namaMk} (${item.namaKelas}) diperbarui.',
          ),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    }
  }

  Future<void> _confirmDelete(KelasJadwalAdminItem item) async {
    if (_deleting) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kelas Jadwal?'),
        content: Text(
          'Hapus "${item.namaMk} — Kelas ${item.namaKelas}" '
          '(${item.jadwalText})? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 40),
              backgroundColor: AppColors.softRoseIcon,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await _service.deleteKelasJadwal(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kelas ${item.namaMk} (${item.namaKelas}) dihapus.'),
          backgroundColor: AppColors.tealDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _load();
    } on PostgrestException catch (e) {
      if (!mounted) return;
      final msg = e.code == '23503'
          ? 'Kelas ini masih dipakai di Daftar Kuliah atau Presensi mahasantri sehingga tidak dapat dihapus.'
          : 'Gagal menghapus kelas: ${e.message}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus kelas: $e'),
          backgroundColor: AppColors.softRoseIcon,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final totalSks = list.fold<int>(0, (s, k) => s + k.sks);
    final totalPeserta = list.fold<int>(0, (s, k) => s + k.jumlahPeserta);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Jadwal & Kelas')),
      floatingActionButton: _loading || _error != null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: AppColors.tealPrimary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah Kelas'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.tealPrimary,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.tealPrimary,
                              AppColors.tealDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'KELOLA JADWAL PERKULIAHAN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: Color(0xD9FFFFFF),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${list.length} Kelas • $totalSks SKS',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total peserta disetujui: $totalPeserta  •  Total DB: ${_kelas.length} kelas',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xEBFFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _selectedTaId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Filter Tahun Akademik',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: 'semua',
                            child: Text('Semua Tahun Akademik'),
                          ),
                          for (final t in _taList)
                            DropdownMenuItem(
                              value: t.id,
                              child: Text(
                                t.isAktif ? '${t.nama} (Aktif)' : t.nama,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedTaId = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Cari MK, dosen, kelas, atau ruangan...',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: const Text('Semua Hari'),
                                selected: _hariFilter == 'semua',
                                onSelected: (_) =>
                                    setState(() => _hariFilter = 'semua'),
                              ),
                            ),
                            for (final h in kDaftarHari)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(formatHariLabel(h)),
                                  selected: _hariFilter == h,
                                  onSelected: (_) =>
                                      setState(() => _hariFilter = h),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (list.isEmpty)
                        const EmptyStateView(
                          icon: Icons.event_note_outlined,
                          title: 'Belum Ada Jadwal Kelas',
                          message:
                              'Tidak ada kelas pada filter ini. Ketuk Tambah Kelas untuk membuat jadwal baru.',
                        )
                      else
                        for (final item in list) ...[
                          _KelasJadwalCard(
                            item: item,
                            onEdit: () => _openForm(item),
                            onDelete: () => _confirmDelete(item),
                          ),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
    );
  }
}

class _KelasJadwalCard extends StatelessWidget {
  const _KelasJadwalCard({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final KelasJadwalAdminItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ruang = (item.ruangan ?? '').isEmpty
        ? 'Ruangan menyusul'
        : item.ruangan!;
    final dosen = (item.dosenNama ?? '').isEmpty
        ? 'Dosen belum diatur'
        : item.dosenNama!;

    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x121D243B),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      StatusBadge(
                        label: '${item.kodeMk} • ${item.sks} SKS',
                        bgColor: AppColors.softBlueBg,
                        fgColor: AppColors.softBlueIcon,
                      ),
                      StatusBadge(
                        label: 'Kelas ${item.namaKelas}',
                        bgColor: AppColors.softVioletBg,
                        fgColor: AppColors.softVioletIcon,
                      ),
                      StatusBadge(
                        label: item.jadwalText,
                        bgColor: AppColors.softTealBg,
                        fgColor: AppColors.softTealIcon,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.namaMk,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dosen • $ruang',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.tahunAkademikNama} • Peserta: ${item.jumlahPeserta}/${item.kuota}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.indigoLight,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.indigoLight,
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.softRoseIcon,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
