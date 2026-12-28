import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/kelas_jadwal_item.dart';
import '../../models/user_profile.dart';
import '../../services/akademik_service.dart';

class JadwalPage extends StatefulWidget {
  const JadwalPage({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<JadwalPage> createState() => _JadwalPageState();
}

class _JadwalPageState extends State<JadwalPage> {
  final _service = AkademikService();
  bool _loading = true;
  String? _error;
  String _taNama = '';
  List<KelasJadwalItem> _semuaKelas = [];
  Set<String> _diambilIds = {};
  String _hari = 'semua';
  bool _hanyaDiambil = true;

  static const _hariList = [
    ('semua', 'Semua'), ('senin', 'Senin'), ('selasa', 'Selasa'),
    ('rabu', 'Rabu'), ('kamis', 'Kamis'), ('jumat', 'Jumat'),
    ('sabtu', 'Sabtu'), ('ahad', 'Ahad'),
  ];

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
      final data = await _service.fetchJadwalAndKrs(widget.profile.id);
      if (!mounted) return;
      final taken = data.krs?.details.map((d) => d.kelasId).toSet() ?? <String>{};
      setState(() {
        _taNama = data.ta?.nama ?? 'Belum ada TA aktif';
        _semuaKelas = data.kelasList;
        _diambilIds = taken;
        if (taken.isEmpty) _hanyaDiambil = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat jadwal perkuliahan. Tarik layar atau coba lagi.';
        _loading = false;
      });
    }
  }

  List<KelasJadwalItem> get _filtered => _semuaKelas.where((k) {
        if (_hanyaDiambil && !_diambilIds.contains(k.id)) return false;
        if (_hari != 'semua' && k.hari != _hari) return false;
        return true;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Jadwal Kuliah')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorRetryView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.tealPrimary,
                  child: Column(
                    children: [
                      _buildFilters(),
                      Expanded(
                        child: items.isEmpty
                            ? const EmptyStateView(
                                icon: Icons.event_busy_outlined,
                                title: 'Jadwal Tidak Ditemukan',
                                message: 'Belum ada kelas pada filter hari atau kategori ini.',
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                itemCount: items.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (_, i) => _JadwalCard(
                                  item: items[i],
                                  isTaken: _diambilIds.contains(items[i].id),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildFilters() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _taNama,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Daftar Kuliah'),
                selected: _hanyaDiambil,
                onSelected: _diambilIds.isEmpty ? null : (_) => setState(() => _hanyaDiambil = true),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: const Text('Semua'),
                selected: !_hanyaDiambil,
                onSelected: (_) => setState(() => _hanyaDiambil = false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _hariList.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(entry.$2),
                    selected: _hari == entry.$1,
                    onSelected: (_) => setState(() => _hari = entry.$1),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _JadwalCard extends StatelessWidget {
  const _JadwalCard({required this.item, required this.isTaken});
  final KelasJadwalItem item;
  final bool isTaken;

  @override
  Widget build(BuildContext context) {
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
              StatusBadge(label: item.kodeMk, bgColor: AppColors.softBlueBg, fgColor: AppColors.softBlueIcon),
              const SizedBox(width: 6),
              StatusBadge(label: '${item.sks} SKS • Kls ${item.namaKelas}', bgColor: AppColors.softVioletBg, fgColor: AppColors.softVioletIcon),
              const Spacer(),
              if (isTaken)
                const StatusBadge(label: 'Aktif', bgColor: AppColors.softTealBg, fgColor: AppColors.softTealIcon),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.namaMk, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text('${item.hariLabel}, ${item.jamRentang}', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              if (item.ruangan != null && item.ruangan!.isNotEmpty) ...[
                const SizedBox(width: 12),
                const Icon(Icons.room_outlined, size: 15, color: AppColors.textSecondary),
                const SizedBox(width: 3),
                Flexible(child: Text(item.ruangan!, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.person_outline_rounded, size: 15, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(child: Text(item.dosenNama, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
            ],
          ),
          if (item.kitabRujukan != null && item.kitabRujukan!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Kitab: ${item.kitabRujukan}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.indigoLight)),
          ],
        ],
      ),
    );
  }
}
