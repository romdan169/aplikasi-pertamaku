import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/kelas_jadwal_item.dart';
import '../../models/krs_models.dart';
import '../../models/user_profile.dart';
import '../../services/akademik_service.dart';

class KrsPage extends StatefulWidget {
  const KrsPage({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<KrsPage> createState() => _KrsPageState();
}

class _KrsPageState extends State<KrsPage> {
  static const int _maxSks = 24;
  final _service = AkademikService();

  bool _loading = true;
  bool _busy = false;
  String? _error;
  TahunAkademikInfo? _ta;
  KrsRecord? _krs;
  List<KelasJadwalItem> _kelasList = [];

  bool get _canEdit => _krs == null || _krs!.canEdit;
  Map<String, String> get _detailIdByKelas => {
        for (final d in _krs?.details ?? const <KrsDetailItem>[]) d.kelasId: d.id,
      };
  int get _totalSks {
    final map = _detailIdByKelas;
    var sum = 0;
    for (final k in _kelasList) {
      if (map.containsKey(k.id)) sum += k.sks;
    }
    return sum;
  }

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
      final bundle = await _service.fetchJadwalAndKrs(widget.profile.id);
      if (!mounted) return;
      final sorted = [...bundle.kelasList]
        ..sort((a, b) {
          final s = a.semesterPaket.compareTo(b.semesterPaket);
          return s != 0 ? s : a.kodeMk.compareTo(b.kodeMk);
        });
      setState(() {
        _ta = bundle.ta;
        _krs = bundle.krs;
        _kelasList = sorted;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat data KRS. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  void _toast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.softRoseIcon : AppColors.tealDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _toggleKelas(KelasJadwalItem kelas) async {
    if (_busy || !_canEdit || _ta == null) return;
    final takenMap = _detailIdByKelas;
    final existingDetailId = takenMap[kelas.id];

    if (existingDetailId == null) {
      final dupMk = _kelasList.any(
        (k) => takenMap.containsKey(k.id) && k.mataKuliahId == kelas.mataKuliahId,
      );
      if (dupMk) {
        _toast('Mata kuliah ini sudah diambil di kelas lain.', isError: true);
        return;
      }
      if (_totalSks + kelas.sks > _maxSks) {
        _toast('Total SKS melebihi batas $_maxSks SKS.', isError: true);
        return;
      }
    }

    setState(() => _busy = true);
    try {
      if (existingDetailId != null) {
        await _service.removeKelasFromKrs(existingDetailId);
        if (mounted) _toast('${kelas.namaMk} dihapus dari KRS.');
      } else {
        final krsId = _krs?.id ??
            await _service.ensureDraftKrs(
              userId: widget.profile.id,
              taId: _ta!.id,
              semesterKe: widget.profile.semesterAktif ?? 1,
            );
        await _service.addKelasToKrs(krsId, kelas.id);
        if (mounted) _toast('${kelas.namaMk} ditambahkan ke KRS.');
      }
      await _load();
    } catch (_) {
      if (mounted) _toast('Gagal memperbarui KRS. Coba ulangi.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ajukanKrs() async {
    final krs = _krs;
    if (_busy || !_canEdit || krs == null || krs.details.isEmpty) {
      _toast('Pilih minimal 1 mata kuliah terlebih dahulu.', isError: true);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajukan KRS?'),
        content: Text('Total $_totalSks SKS akan dikirim ke dosen wali untuk divalidasi.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
            child: const Text('Ajukan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await _service.submitKrs(krs.id);
      await _load();
      if (mounted) _toast('KRS berhasil diajukan ke dosen wali.');
    } catch (_) {
      if (mounted) _toast('Gagal mengajukan KRS. Coba ulangi.', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final takenMap = _detailIdByKelas;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('KRS Online')),
      bottomNavigationBar: (!_loading && _error == null && _ta != null && _canEdit)
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  boxShadow: [BoxShadow(color: Color(0x181D243B), blurRadius: 12, offset: Offset(0, -4))],
                ),
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Beban', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        Text('$_totalSks / $_maxSks SKS', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: (_busy || takenMap.isEmpty) ? null : _ajukanKrs,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Ajukan KRS'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : _ta == null
                  ? const EmptyStateView(icon: Icons.calendar_today_outlined, title: 'Belum Ada Tahun Akademik Aktif', message: 'Hubungi Admin Akademik untuk mengaktifkan semester.')
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.tealPrimary,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                        children: [
                          _buildSummaryCard(),
                          const SizedBox(height: 16),
                          for (final kelas in _kelasList) ...[
                            _KrsKelasCard(
                              kelas: kelas,
                              isTaken: takenMap.containsKey(kelas.id),
                              canEdit: _canEdit && !_busy,
                              onToggle: () => _toggleKelas(kelas),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
    );
  }

  Widget _buildSummaryCard() {
    final krs = _krs;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x121D243B), blurRadius: 14, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(_ta!.nama, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary))),
              StatusBadge.krsStatus(krs?.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Semester ${krs?.semesterKe ?? widget.profile.semesterAktif ?? 1} • $_totalSks / $_maxSks SKS',
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          if (krs?.catatanPembimbing != null && krs!.catatanPembimbing!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.softBlueBg, borderRadius: BorderRadius.circular(12)),
              child: Text('Catatan Dosen Wali: ${krs.catatanPembimbing}', style: const TextStyle(fontSize: 12.5, color: AppColors.softBlueIcon)),
            ),
          ],
        ],
      ),
    );
  }
}

class _KrsKelasCard extends StatelessWidget {
  const _KrsKelasCard({required this.kelas, required this.isTaken, required this.canEdit, required this.onToggle});
  final KelasJadwalItem kelas;
  final bool isTaken;
  final bool canEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isTaken ? AppColors.tealPrimary : AppColors.border, width: isTaken ? 1.4 : 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${kelas.kodeMk} • ${kelas.sks} SKS • Kls ${kelas.namaKelas}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.indigoLight)),
                const SizedBox(height: 3),
                Text(kelas.namaMk, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text('${kelas.hariLabel}, ${kelas.jamRentang} • ${kelas.dosenNama}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (canEdit)
            isTaken
                ? OutlinedButton(
                    onPressed: onToggle,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(74, 38), side: const BorderSide(color: AppColors.softRoseIcon)),
                    child: const Text('Hapus', style: TextStyle(fontSize: 12.5, color: AppColors.softRoseIcon)),
                  )
                : ElevatedButton(
                    onPressed: onToggle,
                    style: ElevatedButton.styleFrom(minimumSize: const Size(74, 38)),
                    child: const Text('Ambil', style: TextStyle(fontSize: 12.5)),
                  )
          else if (isTaken)
            const StatusBadge(label: 'Diambil', bgColor: AppColors.softTealBg, fgColor: AppColors.softTealIcon),
        ],
      ),
    );
  }
}
