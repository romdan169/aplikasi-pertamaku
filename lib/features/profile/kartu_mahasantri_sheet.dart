import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/mahad_aly_emblem.dart';
import '../../models/user_profile.dart';
import 'widgets/profile_avatar.dart';

void showKartuMahasantriSheet(
  BuildContext context, {
  required UserProfile profile,
  String? tahunAkademikNama,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => _KartuMahasantriSheet(
      profile: profile,
      tahunAkademikNama: tahunAkademikNama,
    ),
  );
}

class _KartuMahasantriSheet extends StatelessWidget {
  const _KartuMahasantriSheet({
    required this.profile,
    this.tahunAkademikNama,
  });

  final UserProfile profile;
  final String? tahunAkademikNama;

  String _formatStatus(String? raw) {
    final v = (raw ?? 'aktif').trim().toLowerCase();
    if (v.isEmpty) return 'AKTIF';
    return v.toUpperCase();
  }

  void _copyNim(BuildContext context, String nim) {
    Clipboard.setData(ClipboardData(text: nim));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('NIM $nim berhasil disalin.'),
        backgroundColor: AppColors.oceanPrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nim = (profile.nim ?? '').trim();
    final hasNim = nim.isNotEmpty;
    final semester =
        profile.semesterAktif != null ? 'Semester ${profile.semesterAktif}' : '-';
    final takhassus = (profile.takhassusNama ?? '').trim().isNotEmpty
        ? profile.takhassusNama!.trim()
        : '-';
    final statusLabel = _formatStatus(profile.statusMahasantri);
    final isAktif = statusLabel == 'AKTIF';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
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
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kartu Mahasantri Digital',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.goldSoftBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'SANAD',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.goldSoftText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Kartu identitas digital polos biru laut + emas (tanpa siluet/pola)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.headerGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2B0A334E),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const MahadAlyEmblem(
                          size: 46,
                          borderColor: Color(0x55FFFFFF),
                          showShadow: false,
                        ),
                        const SizedBox(width: 11),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "MA'HAD ALY AL-KARIMIYYAH",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 1),
                              Text(
                                'Kartu Identitas Mahasantri',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xD4FFFFFF),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isAktif
                                ? AppColors.goldAccent
                                : const Color(0x33FFFFFF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color:
                                  isAktif ? AppColors.textPrimary : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 1,
                      color: const Color(0x26FFFFFF),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ProfileAvatar(
                          profile: profile,
                          radius: 28,
                          backgroundColor: const Color(0x2BFFFFFF),
                          textColor: Colors.white,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'NAMA LENGKAP',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                  color: Color(0xB8FFFFFF),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                profile.namaLengkap,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: hasNim
                                    ? () => _copyNim(context, nim)
                                    : null,
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x24FFFFFF),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        hasNim ? 'NIM $nim' : 'NIM belum diisi',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.4,
                                          color: AppColors.goldAccent,
                                        ),
                                      ),
                                      if (hasNim) ...[
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.copy_rounded,
                                          size: 13,
                                          color: AppColors.goldAccent,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x1EFFFFFF),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _CardMeta(
                              label: 'SEMESTER',
                              value: semester,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 30,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            color: const Color(0x2BFFFFFF),
                          ),
                          Expanded(
                            flex: 2,
                            child: _CardMeta(
                              label: 'TAKHASSUS',
                              value: takhassus,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _DetailRow(label: 'Nama', value: profile.namaLengkap),
                    _DetailRow(label: 'NIM', value: hasNim ? nim : '-'),
                    _DetailRow(label: 'Semester Aktif', value: semester),
                    _DetailRow(label: 'Takhassus', value: takhassus),
                    if (profile.angkatan != null)
                      _DetailRow(
                        label: 'Angkatan',
                        value: '${profile.angkatan}',
                      ),
                    if (tahunAkademikNama != null &&
                        tahunAkademikNama!.trim().isNotEmpty)
                      _DetailRow(
                        label: 'Tahun Akademik',
                        value: tahunAkademikNama!,
                        isLast: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (hasNim) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _copyNim(context, nim),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Salin NIM'),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Tutup'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardMeta extends StatelessWidget {
  const _CardMeta({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: Color(0xB8FFFFFF),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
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
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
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
