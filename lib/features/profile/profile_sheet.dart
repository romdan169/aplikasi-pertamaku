import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/user_profile.dart';
import 'widgets/notification_status_card.dart';
import 'widgets/profile_avatar.dart';

void showSanadProfileSheet(
  BuildContext context, {
  required UserProfile profile,
  required VoidCallback onEditProfile,
  required VoidCallback onChangePassword,
  required VoidCallback onLogout,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final maxH = MediaQuery.of(ctx).size.height * 0.88;
      final jk = profile.jenisKelamin == 'L'
          ? 'Laki-laki'
          : profile.jenisKelamin == 'P'
              ? 'Perempuan'
              : null;
      final ttlParts = <String>[
        if ((profile.tempatLahir ?? '').trim().isNotEmpty)
          profile.tempatLahir!.trim(),
        if ((profile.tanggalLahir ?? '').trim().isNotEmpty)
          formatTanggalIndo(profile.tanggalLahir),
      ];
      final ttl = ttlParts.isEmpty ? null : ttlParts.join(', ');

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 18),
                ProfileAvatar(
                  profile: profile,
                  radius: 38,
                  backgroundColor: profile.role.badgeBg,
                  textColor: profile.role.badgeFg,
                ),
                const SizedBox(height: 12),
                Text(
                  profile.namaLengkap,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: profile.role.badgeBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        profile.role.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: profile.role.badgeFg,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: profile.isActive
                            ? AppColors.softTealBg
                            : AppColors.softRoseBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        profile.isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: profile.isActive
                              ? AppColors.softTealIcon
                              : AppColors.softRoseIcon,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      if ((profile.email ?? '').isNotEmpty)
                        _DetailRow(label: 'Email', value: profile.email!),
                      if ((profile.nim ?? '').isNotEmpty)
                        _DetailRow(label: 'NIM', value: profile.nim!),
                      if ((profile.nidn ?? '').isNotEmpty)
                        _DetailRow(label: 'NIDN', value: profile.nidn!),
                      if ((profile.takhassusNama ?? '').isNotEmpty)
                        _DetailRow(
                          label: 'Takhassus',
                          value: profile.takhassusNama!,
                        ),
                      if (profile.angkatan != null ||
                          profile.semesterAktif != null)
                        _DetailRow(
                          label: 'Akademik',
                          value: [
                            if (profile.angkatan != null)
                              'Angkatan ${profile.angkatan}',
                            if (profile.semesterAktif != null)
                              'Sem ${profile.semesterAktif}',
                          ].join(' • '),
                        ),
                      if ((profile.jabatanAkademik ?? '').isNotEmpty)
                        _DetailRow(
                          label: 'Jabatan',
                          value: profile.jabatanAkademik!,
                        ),
                      _DetailRow(
                        label: 'No. HP',
                        value: (profile.noHp ?? '').trim().isNotEmpty
                            ? profile.noHp!.trim()
                            : '-',
                      ),
                      if (jk != null)
                        _DetailRow(label: 'Jenis Kelamin', value: jk),
                      if (ttl != null)
                        _DetailRow(label: 'Tempat, Tgl Lahir', value: ttl),
                      if ((profile.alamat ?? '').trim().isNotEmpty)
                        _DetailRow(
                          label: 'Alamat',
                          value: profile.alamat!.trim(),
                          isLast: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const NotificationStatusCard(),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onChangePassword();
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      side: const BorderSide(color: AppColors.indigoDark),
                    ),
                    icon: const Icon(
                      Icons.lock_reset_rounded,
                      size: 18,
                      color: AppColors.indigoDark,
                    ),
                    label: const Text(
                      'Ganti Password',
                      style: TextStyle(color: AppColors.indigoDark),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onLogout();
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          side: const BorderSide(
                            color: AppColors.softRoseIcon,
                          ),
                        ),
                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: AppColors.softRoseIcon,
                        ),
                        label: const Text(
                          'Keluar',
                          style: TextStyle(color: AppColors.softRoseIcon),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onEditProfile();
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit Profil'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
