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
  final _service = AkademikService();

  bool _loading = true;
  String? _error;
  TahunAkademikInfo? _ta;
  KrsRecord? _krs;
  List<KelasJadwalItem> _kelasList = [];

  List<KelasJadwalItem> get _kelasPaket {
    final takenIds = _krs?.details.map((d) => d.kelasId).toSet() ?? <String>{};
    if (takenIds.isEmpty) return const [];
    final list = _kelasList.where((k) => takenIds.contains(k.id)).toList();
    list.sort((a, b) {
      final h = a.hariOrder.compareTo(b.hariOrder);
      if (h != 0) return h;
      final j = a.jamMulai.compareTo(b.jamMulai);
      return j != 0 ? j : a.kodeMk.compareTo(b.kodeMk);
    });
    return list;
  }

  int get _totalSks => _kelasPaket.fold<int>(0, (sum, k) => sum + k.sks);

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
      setState(() {
        _ta = bundle.ta;
        _krs = bundle.krs;
        _kelasList = bundle.kelasList;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'Gagal memuat Daftar Kuliah. Periksa koneksi lalu coba lagi.';
        _loading = false;
      });
    }
  }

  Widget _buildStatusBadge(String? status) {
    switch (status) {
      case 'disetujui':
        return const StatusBadge(
          label: 'Aktif',
          bgColor: AppColors.softTealBg,
          fgColor: AppColors.softTealIcon,
        );
      case 'diajukan':
        return const StatusBadge(
          label: 'Diproses',
          bgColor: AppColors.softBlueBg,
          fgColor: AppColors.softBlueIcon,
        );
      case 'ditolak':
        return const StatusBadge(
          label: 'Perlu Cek',
          bgColor: AppColors.softRoseBg,
          fgColor: AppColors.softRoseIcon,
        );
      case 'draft':
        return const StatusBadge(
          label: 'Draft',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
      default:
        return const StatusBadge(
          label: 'Belum Aktif',
          bgColor: AppColors.softAmberBg,
          fgColor: AppColors.softAmberIcon,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final paket = _kelasPaket;
    final semesterAktif = _krs?.semesterKe ?? widget.profile.semesterAktif ?? 1;
    final isAktif = _krs?.status == 'disetujui';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Daftar Kuliah')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : _ta == null
                  ? const EmptyStateView(
                      icon: Icons.calendar_today_outlined,
                      title: 'Belum Ada Tahun Akademik Aktif',
                      message:
                          'Hubungi bagian Akademik untuk mengaktifkan semester.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.tealPrimary,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                        children: [
                          _buildSummaryCard(semesterAktif, paket.length),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: AppColors.softBlueIcon,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Mata kuliah, dosen pengampu, dan jadwal ditetapkan otomatis oleh bagian Akademik sesuai paket semester Ma\'had Aly.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: AppColors.softBlueIcon,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (paket.isEmpty)
                            EmptyStateView(
                              icon: Icons.menu_book_outlined,
                              title: 'Daftar Kuliah Belum Diterapkan',
                              message:
                                  'Paket mata kuliah Semester $semesterAktif belum diaktifkan oleh bagian Akademik. Jadwal dan daftar mata kuliah akan tampil otomatis setelah diterapkan.',
                            )
                          else ...[
                            Text(
                              'MATA KULIAH PAKET SEMESTER $semesterAktif',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            for (final kelas in paket) ...[
                              _DaftarKuliahKelasCard(
                                kelas: kelas,
                                isAktif: isAktif,
                              ),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ],
                      ),
                    ),
    );
  }

  Widget _buildSummaryCard(int semesterAktif, int jumlahMk) {
    final krs = _krs;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x121D243B),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _ta!.nama,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(krs?.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Semester $semesterAktif • $_totalSks SKS • $jumlahMk Mata Kuliah',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          if (krs?.catatanPembimbing != null &&
              krs!.catatanPembimbing!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.softAmberBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Catatan Akademik: ${krs.catatanPembimbing}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.softAmberIcon,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DaftarKuliahKelasCard extends StatelessWidget {
  const _DaftarKuliahKelasCard({
    required this.kelas,
    required this.isAktif,
  });

  final KelasJadwalItem kelas;
  final bool isAktif;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                label: kelas.kodeMk,
                bgColor: AppColors.softBlueBg,
                fgColor: AppColors.softBlueIcon,
              ),
              const SizedBox(width: 6),
              StatusBadge(
                label: '${kelas.sks} SKS • Kls ${kelas.namaKelas}',
                bgColor: AppColors.softVioletBg,
                fgColor: AppColors.softVioletIcon,
              ),
              const Spacer(),
              StatusBadge(
                label: isAktif ? 'Aktif' : 'Terjadwal',
                bgColor: isAktif
                    ? AppColors.softTealBg
                    : AppColors.softAmberBg,
                fgColor: isAktif
                    ? AppColors.softTealIcon
                    : AppColors.softAmberIcon,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            kelas.namaMk,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Dosen: ${kelas.dosenNama}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                '${kelas.hariLabel}, ${kelas.jamRentang}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              if (kelas.ruangan != null && kelas.ruangan!.isNotEmpty) ...[
                const SizedBox(width: 10),
                const Icon(
                  Icons.room_outlined,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    kelas.ruangan!,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (kelas.kitabRujukan != null &&
              kelas.kitabRujukan!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Kitab: ${kelas.kitabRujukan}',
              style: const TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppColors.indigoLight,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
