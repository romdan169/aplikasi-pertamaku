import 'package:flutter/material.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/dashboard_summary.dart';
import '../../../models/user_profile.dart';

String _rp(double value) {
  final digits = value.round().abs().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    final posFromEnd = digits.length - i;
    buffer.write(digits[i]);
    if (posFromEnd > 1 && posFromEnd % 3 == 1) {
      buffer.write('.');
    }
  }
  return 'Rp ${buffer.toString()}';
}

class HomeRoleCards extends StatelessWidget {
  const HomeRoleCards({
    super.key,
    required this.profile,
    required this.summary,
    required this.onOpenMenuId,
  });

  final UserProfile profile;
  final DashboardSummary summary;
  final ValueChanged<String> onOpenMenuId;

  @override
  Widget build(BuildContext context) {
    switch (profile.role) {
      case AppRole.mahasantri:
        return Column(
          children: [
            _MahasantriAkademikCard(
              summary: summary,
              onTap: () => onOpenMenuId('krs'),
            ),
            const SizedBox(height: 14),
            _MahasantriKeuanganCard(
              summary: summary,
              onTap: () => onOpenMenuId('keuangan'),
            ),
          ],
        );

      case AppRole.dosen:
        return _DosenJadwalCard(
          summary: summary,
          onOpenJadwal: () => onOpenMenuId('jadwal_mengajar'),
          onOpenPresensi: () => onOpenMenuId('presensi_dosen'),
          onOpenNilai: () => onOpenMenuId('nilai_dosen'),
        );

      case AppRole.bendahara:
        return Column(
          children: [
            _KeuanganRingkasanCard(
              title: 'Keuangan',
              summary: summary,
              onTap: () => onOpenMenuId('laporan_keuangan'),
            ),
            const SizedBox(height: 14),
            _ActionQueueCard(
              title: 'Perlu Diverifikasi',
              items: [
                _QueueItem(
                  icon: Icons.verified_outlined,
                  iconBg: AppColors.goldSoftBg,
                  iconColor: AppColors.goldSoftText,
                  title: 'Verifikasi Pembayaran',
                  subtitle: summary.pembayaranMenunggu == 0
                      ? 'Tidak ada bukti menunggu'
                      : '${summary.pembayaranMenunggu} bukti • ${_rp(summary.nominalMenunggu)}',
                  onTap: () => onOpenMenuId('verifikasi_bayar'),
                ),
                _QueueItem(
                  icon: Icons.receipt_long_outlined,
                  iconBg: AppColors.iceBlueBg,
                  iconColor: AppColors.oceanPrimary,
                  title: 'Kelola Tagihan',
                  subtitle: summary.jumlahTagihanBelumLunas == 0
                      ? 'Semua tagihan tercatat lunas'
                      : '${summary.jumlahTagihanBelumLunas} tagihan belum lunas',
                  onTap: () => onOpenMenuId('tagihan'),
                ),
              ],
            ),
          ],
        );
      case AppRole.admin:
        return Column(
          children: [
            _KeuanganRingkasanCard(
              title: 'Keuangan',
              summary: summary,
              onTap: () => onOpenMenuId('keuangan'),
            ),
            const SizedBox(height: 14),
            _ActionQueueCard(
              title: 'Perlu Ditindaklanjuti',
              items: [
                _QueueItem(
                  icon: Icons.verified_outlined,
                  iconBg: AppColors.goldSoftBg,
                  iconColor: AppColors.goldSoftText,
                  title: 'Bukti Pembayaran',
                  subtitle: summary.pembayaranMenunggu == 0
                      ? 'Tidak ada yang menunggu'
                      : '${summary.pembayaranMenunggu} bukti • ${_rp(summary.nominalMenunggu)}',
                  onTap: () => onOpenMenuId('verifikasi_bayar'),
                ),
                _QueueItem(
                  icon: Icons.description_outlined,
                  iconBg: AppColors.iceBlueBg,
                  iconColor: AppColors.oceanPrimary,
                  title: 'Layanan Surat',
                  subtitle: summary.suratMenunggu == 0
                      ? 'Tidak ada surat menunggu'
                      : '${summary.suratMenunggu} surat perlu diproses',
                  onTap: () => onOpenMenuId('kelola_surat'),
                ),
                _QueueItem(
                  icon: Icons.people_outline_rounded,
                  iconBg: AppColors.softTealBg,
                  iconColor: AppColors.softTealIcon,
                  title: 'Mahasantri & Kelas',
                  subtitle:
                      '${summary.totalMahasantriAktif} mahasantri aktif • ${summary.totalKelasAktif} kelas berjalan',
                  onTap: () => onOpenMenuId('pengguna'),
                ),
              ],
            ),
          ],
        );

      case AppRole.mudir:
        return Column(
          children: [
            _MudirIkhtisarCard(
              summary: summary,
              onTap: () => onOpenMenuId('monitoring_akademik'),
            ),
            const SizedBox(height: 14),
            _KeuanganRingkasanCard(
              title: 'Keuangan',
              summary: summary,
              onTap: () => onOpenMenuId('laporan_keuangan'),
            ),
            const SizedBox(height: 14),
            _ActionQueueCard(
              title: 'Perlu Otorisasi',
              items: [
                _QueueItem(
                  icon: Icons.task_alt_rounded,
                  iconBg: AppColors.goldSoftBg,
                  iconColor: AppColors.goldSoftText,
                  title: 'Otorisasi Surat',
                  subtitle: summary.suratMenunggu == 0
                      ? 'Tidak ada surat menunggu'
                      : '${summary.suratMenunggu} surat menunggu persetujuan',
                  onTap: () => onOpenMenuId('persetujuan_surat'),
                ),
              ],
            ),
          ],
        );
    }
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
    this.onHeaderTap,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;
  final VoidCallback? onHeaderTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7EFF6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0A334E),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onHeaderTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.iceBlueBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 17, color: AppColors.oceanPrimary),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (trailing != null)
                    trailing!
                  else if (onHeaderTap != null)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                      size: 22,
                    ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.bgColor,
    this.caption,
  });

  final String label;
  final String value;
  final Color bgColor;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MahasantriAkademikCard extends StatelessWidget {
  const _MahasantriAkademikCard({
    required this.summary,
    required this.onTap,
  });

  final DashboardSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = summary.krsStatus;
    double progress;
    String statusText;
    Color barColor;
    switch (status) {
      case 'disetujui':
        progress = 1.0;
        statusText =
            'Daftar Kuliah aktif • ${summary.krsTotalSks} SKS (${summary.krsJumlahMk} MK)';
        barColor = AppColors.oceanMid;
      case 'diajukan':
        progress = 0.6;
        statusText = 'Daftar Kuliah sedang diproses bagian Akademik';
        barColor = AppColors.oceanLight;
      case 'draft':
        progress = 0.35;
        statusText = 'Paket semester masih berstatus draft';
        barColor = AppColors.goldDark;
      case 'ditolak':
        progress = 0.25;
        statusText = 'Daftar Kuliah perlu diperiksa bagian Akademik';
        barColor = AppColors.softRoseIcon;
      default:
        progress = 0.0;
        statusText = 'Daftar Kuliah semester ini belum diaktifkan';
        barColor = AppColors.oceanMid;
    }

    return _SectionCard(
      icon: Icons.menu_book_rounded,
      title: 'Daftar Kuliah',
      onHeaderTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Mata Kuliah',
                  value: '${summary.krsJumlahMk}',
                  bgColor: AppColors.iceBlueBg,
                  caption: '${summary.krsTotalSks} SKS semester ini',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Capaian IPK',
                  value: summary.ipk.toStringAsFixed(2),
                  bgColor: AppColors.goldSoftBg,
                  caption: '${summary.sksLulus} SKS lulus',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: const Color(0xFFE7EFF6),
              color: barColor,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            statusText,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MahasantriKeuanganCard extends StatelessWidget {
  const _MahasantriKeuanganCard({
    required this.summary,
    required this.onTap,
  });

  final DashboardSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lunas = summary.sisaTagihan <= 0 && summary.jumlahTagihanBelumLunas == 0;
    final ratio = summary.totalTagihan > 0
        ? (summary.sudahDibayar / summary.totalTagihan).clamp(0.0, 1.0)
        : 0.0;
    return _SectionCard(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Keuangan',
      onHeaderTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SISA TAGIHAN',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _rp(summary.sisaTagihan),
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: lunas ? AppColors.softTealIcon : AppColors.oceanDeep,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            lunas
                ? (summary.totalTagihan > 0
                    ? 'Semua tagihan sudah lunas'
                    : 'Belum ada tagihan tercatat')
                : '${summary.jumlahTagihanBelumLunas} tagihan belum lunas',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (summary.totalTagihan > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: const Color(0xFFE7EFF6),
                color: lunas ? AppColors.softTealIcon : AppColors.oceanMid,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Total Tagihan',
                  value: _rp(summary.totalTagihan),
                  bgColor: AppColors.iceBlueBg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Sudah Dibayar',
                  value: _rp(summary.sudahDibayar),
                  bgColor: AppColors.goldSoftBg,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DosenJadwalCard extends StatelessWidget {
  const _DosenJadwalCard({
    required this.summary,
    required this.onOpenJadwal,
    required this.onOpenPresensi,
    required this.onOpenNilai,
  });

  final DashboardSummary summary;
  final VoidCallback onOpenJadwal;
  final VoidCallback onOpenPresensi;
  final VoidCallback onOpenNilai;

  @override
  Widget build(BuildContext context) {
    final items = summary.dosenJadwal;
    return _SectionCard(
      icon: Icons.calendar_today_outlined,
      title: summary.isDosenJadwalHariIni ? 'Jadwal Hari Ini' : 'Jadwal Mengajar',
      trailing: TextButton(
        onPressed: onOpenJadwal,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          minimumSize: const Size(0, 30),
        ),
        child: const Text('Jadwal', style: TextStyle(fontSize: 12.5)),
      ),
      child: items.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Belum ada jadwal mengajar pada tahun akademik aktif.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            )
          : Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  _DosenClassRow(
                    item: items[i],
                    showDay: !summary.isDosenJadwalHariIni,
                    onPresensi: onOpenPresensi,
                    onNilai: onOpenNilai,
                  ),
                  if (i < items.length - 1)
                    const Divider(height: 20, color: Color(0xFFE7EFF6)),
                ],
              ],
            ),
    );
  }
}

class _DosenClassRow extends StatelessWidget {
  const _DosenClassRow({
    required this.item,
    required this.showDay,
    required this.onPresensi,
    required this.onNilai,
  });

  final DosenJadwalPreviewItem item;
  final bool showDay;
  final VoidCallback onPresensi;
  final VoidCallback onNilai;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.jamMulai,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    item.jamSelesai,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.namaMk,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (showDay) item.hariLabel,
                      'Kls ${item.namaKelas}',
                      if ((item.ruangan ?? '').trim().isNotEmpty) item.ruangan!,
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _SoftActionButton(
                label: 'Input Presensi',
                onTap: onPresensi,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SoftActionButton(
                label: 'Input Nilai',
                onTap: onNilai,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SoftActionButton extends StatelessWidget {
  const _SoftActionButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.goldSoftBg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.goldSoftText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeuanganRingkasanCard extends StatelessWidget {
  const _KeuanganRingkasanCard({
    required this.title,
    required this.summary,
    required this.onTap,
  });

  final String title;
  final DashboardSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      icon: Icons.account_balance_outlined,
      title: title,
      onHeaderTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Sudah Terbayar',
                  value: _rp(summary.sudahDibayar),
                  bgColor: AppColors.iceBlueBg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Sisa Tunggakan',
                  value: _rp(summary.sisaTagihan),
                  bgColor: AppColors.goldSoftBg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SummaryLine(
            label: 'Total Tagihan Tercatat',
            value: _rp(summary.totalTagihan),
          ),
          const SizedBox(height: 6),
          _SummaryLine(
            label: 'Tagihan Belum Lunas',
            value: '${summary.jumlahTagihanBelumLunas} item',
          ),
          const SizedBox(height: 6),
          _SummaryLine(
            label: 'Bukti Menunggu Verifikasi',
            value: '${summary.pembayaranMenunggu} bukti',
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _MudirIkhtisarCard extends StatelessWidget {
  const _MudirIkhtisarCard({
    required this.summary,
    required this.onTap,
  });

  final DashboardSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      icon: Icons.school_outlined,
      title: 'Ikhtisar Akademik',
      onHeaderTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: _StatBox(
              label: 'Mahasantri Aktif',
              value: '${summary.totalMahasantriAktif}',
              bgColor: AppColors.iceBlueBg,
              caption: 'Terdaftar aktif',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatBox(
              label: 'Kelas Aktif',
              value: '${summary.totalKelasAktif}',
              bgColor: AppColors.goldSoftBg,
              caption: 'TA berjalan',
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _QueueItem {
  const _QueueItem({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _ActionQueueCard extends StatelessWidget {
  const _ActionQueueCard({
    required this.title,
    required this.items,
  });

  final String title;
  final List<_QueueItem> items;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      icon: Icons.task_alt_rounded,
      title: title,
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            InkWell(
              onTap: items[i].onTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: items[i].iconBg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        items[i].icon,
                        size: 20,
                        color: items[i].iconColor,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            items[i].title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            items[i].subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            if (i < items.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
