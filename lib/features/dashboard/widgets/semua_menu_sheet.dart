import 'package:flutter/material.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/user_profile.dart';
import '../role_menu_config.dart';

void showSemuaMenuSheet(
  BuildContext context, {
  required UserProfile profile,
  required ValueChanged<RoleMenuItem> onSelect,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => _SemuaMenuSheet(
      profile: profile,
      onSelect: (item) {
        Navigator.of(ctx).pop();
        onSelect(item);
      },
    ),
  );
}

class _MenuGroup {
  const _MenuGroup({required this.title, required this.items});
  final String title;
  final List<RoleMenuItem> items;
}

class _SemuaMenuSheet extends StatefulWidget {
  const _SemuaMenuSheet({
    required this.profile,
    required this.onSelect,
  });

  final UserProfile profile;
  final ValueChanged<RoleMenuItem> onSelect;

  @override
  State<_SemuaMenuSheet> createState() => _SemuaMenuSheetState();
}

class _SemuaMenuSheetState extends State<_SemuaMenuSheet> {
  final _searchCtrl = TextEditingController();
  late final List<_MenuGroup> _groups;

  @override
  void initState() {
    super.initState();
    _groups = _buildGroups(widget.profile.role);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  RoleMenuItem _find(
    Map<String, RoleMenuItem> map,
    String id,
    RoleMenuItem fallback,
  ) {
    return map[id] ?? fallback;
  }

  List<_MenuGroup> _buildGroups(AppRole role) {
    final all = menuItemsForRole(role);
    final byId = {for (final m in all) m.id: m};

    const pengumumanFallback = RoleMenuItem(
      id: 'pengumuman',
      title: 'Pengumuman',
      subtitle: 'Info kampus',
      icon: Icons.campaign_outlined,
      iconBg: AppColors.iceBlueBg,
      iconColor: AppColors.iceBlueIcon,
    );
    const profilItem = RoleMenuItem(
      id: 'profil',
      title: 'Profil',
      subtitle: 'Akun & sandi',
      icon: Icons.person_outline_rounded,
      iconBg: AppColors.iceBlueBg,
      iconColor: AppColors.iceBlueIcon,
    );

    RoleMenuItem? pick(String id) => byId[id];
    List<RoleMenuItem> compact(List<RoleMenuItem?> raw) =>
        raw.whereType<RoleMenuItem>().toList();

    switch (role) {
      case AppRole.mahasantri:
        return [
          _MenuGroup(
            title: 'AKADEMIK',
            items: compact([
              pick('krs'),
              pick('presensi'),
              pick('khs'),
              pick('transkrip'),
              pick('jadwal'),
            ]),
          ),
          _MenuGroup(
            title: 'LAYANAN',
            items: compact([
              pick('keuangan'),
              pick('surat'),
              const RoleMenuItem(
                id: 'kartu_mahasantri',
                title: 'Kartu Digital',
                subtitle: 'Identitas',
                icon: Icons.badge_outlined,
                iconBg: AppColors.goldSoftBg,
                iconColor: AppColors.goldSoftText,
              ),
              pick('kalender'),
            ]),
          ),
          _MenuGroup(
            title: 'LAINNYA',
            items: [
              _find(byId, 'pengumuman', pengumumanFallback),
              profilItem,
            ],
          ),
        ];
      case AppRole.dosen:
        return [
          _MenuGroup(
            title: 'AKADEMIK',
            items: compact([
              pick('jadwal_mengajar'),
              pick('presensi_dosen'),
              pick('nilai_dosen'),
            ]),
          ),
          _MenuGroup(
            title: 'LAYANAN',
            items: compact([
              pick('kalender'),
            ]),
          ),
          _MenuGroup(
            title: 'LAINNYA',
            items: [
              _find(byId, 'pengumuman', pengumumanFallback),
              profilItem,
            ],
          ),
        ];

      case AppRole.bendahara:
        return [
          _MenuGroup(
            title: 'KEUANGAN',
            items: compact([
              pick('verifikasi_bayar'),
              pick('tagihan'),
              pick('jenis_tagihan'),
              pick('laporan_keuangan'),
            ]),
          ),
          _MenuGroup(
            title: 'LAYANAN',
            items: compact([
              pick('kalender'),
            ]),
          ),
          _MenuGroup(
            title: 'LAINNYA',
            items: [
              _find(byId, 'pengumuman', pengumumanFallback),
              profilItem,
            ],
          ),
        ];

      case AppRole.admin:
        return [
          _MenuGroup(
            title: 'AKADEMIK',
            items: compact([
              pick('mata_kuliah'),
              pick('jadwal_kelas'),
              pick('tahun_akademik'),
              pick('kelola_krs'),
            ]),
          ),
          _MenuGroup(
            title: 'LAYANAN',
            items: compact([
              pick('pengguna'),
              pick('keuangan'),
              pick('kelola_surat'),
              pick('kalender'),
            ]),
          ),
          _MenuGroup(
            title: 'LAINNYA',
            items: [
              _find(byId, 'pengumuman', pengumumanFallback),
              profilItem,
            ],
          ),
        ];

      case AppRole.mudir:
        return [
          _MenuGroup(
            title: 'MONITORING',
            items: compact([
              pick('monitoring_akademik'),
              pick('laporan_nilai'),
              pick('laporan_keuangan'),
            ]),
          ),
          _MenuGroup(
            title: 'LAYANAN',
            items: compact([
              pick('persetujuan_surat'),
              pick('kalender'),
            ]),
          ),
          _MenuGroup(
            title: 'LAINNYA',
            items: [
              _find(byId, 'pengumuman', pengumumanFallback),
              profilItem,
            ],
          ),
        ];
    }
  }
  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredGroups = _groups
        .map((g) {
          if (query.isEmpty) return g;
          final items = g.items
              .where(
                (i) =>
                    i.title.toLowerCase().contains(query) ||
                    i.subtitle.toLowerCase().contains(query),
              )
              .toList();
          return _MenuGroup(title: g.title, items: items);
        })
        .where((g) => g.items.isNotEmpty)
        .toList();

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (_, controller) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Semua Menu',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.goldSoftBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.profile.role.label,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldSoftText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari menu',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textSecondary,
                  ),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredGroups.isEmpty
                  ? const Center(
                      child: Text(
                        'Menu tidak ditemukan.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : ListView(
                      controller: controller,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        for (final group in filteredGroups) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 10),
                            child: Text(
                              group.title,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: group.items.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 14,
                              mainAxisExtent: 92,
                            ),
                            itemBuilder: (_, idx) {
                              final item = group.items[idx];
                              return InkWell(
                                onTap: () => widget.onSelect(item),
                                borderRadius: BorderRadius.circular(14),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: item.id == 'kartu_mahasantri'
                                            ? AppColors.goldSoftBg
                                            : AppColors.iceBlueBg,
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      child: Icon(
                                        item.icon,
                                        size: 24,
                                        color: item.id == 'kartu_mahasantri'
                                            ? AppColors.goldSoftText
                                            : AppColors.oceanPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        height: 1.15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
