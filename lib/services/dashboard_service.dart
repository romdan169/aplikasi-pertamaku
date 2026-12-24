import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/app_roles.dart';
import '../models/dashboard_summary.dart';
import '../models/pengumuman_item.dart';
import '../models/user_profile.dart';

class DashboardService {
  SupabaseClient get _client => Supabase.instance.client;

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatRupiah(double value) {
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

  Future<DashboardSummary> fetchSummary(UserProfile profile) async {
    final taRow = await _client
        .from('tahun_akademik')
        .select('id, nama')
        .eq('is_aktif', true)
        .maybeSingle();

    final taId = taRow?['id']?.toString();
    final taNama = taRow?['nama']?.toString() ?? 'Belum ada TA aktif';

    final pengumumanRows = await _client
        .from('pengumuman')
        .select('id, judul, isi, kategori, is_pinned, published_at')
        .eq('is_published', true)
        .order('is_pinned', ascending: false)
        .order('published_at', ascending: false)
        .limit(5);

    final pengumuman = pengumumanRows
        .map((row) => PengumumanItem.fromMap(row))
        .toList();

    String label = 'Ringkasan';
    String value = taNama;
    String subtitle = 'Selamat bertugas di SANAD';

    switch (profile.role) {
      case AppRole.mahasantri:
        final ipkRow = await _client
            .from('v_transkrip_ipk')
            .select('ipk, total_sks_lulus')
            .eq('mahasantri_id', profile.id)
            .maybeSingle();
        final ipk = _toDouble(ipkRow?['ipk']);
        final sksLulus = _toInt(ipkRow?['total_sks_lulus']);

        final tagihanRows = await _client
            .from('tagihan')
            .select('nominal, nominal_terbayar, status')
            .eq('mahasantri_id', profile.id)
            .neq('status', 'lunas');
        double sisa = 0;
        for (final row in tagihanRows) {
          final diff =
              _toDouble(row['nominal']) - _toDouble(row['nominal_terbayar']);
          if (diff > 0) sisa += diff;
        }
        label = 'Ringkasan Akademik';
        value = 'IPK ${ipk.toStringAsFixed(2)}';
        subtitle = tagihanRows.isEmpty
            ? '$sksLulus SKS Lulus • Semua tagihan lunas'
            : '$sksLulus SKS Lulus • Tagihan ${_formatRupiah(sisa)}';

      case AppRole.dosen:
        int kelasCount = 0;
        if (taId != null) {
          final kelasRows = await _client
              .from('kelas_jadwal')
              .select('id')
              .eq('tahun_akademik_id', taId)
              .eq('dosen_id', profile.id);
          kelasCount = kelasRows.length;
        }
        final waliRows = await _client
            .from('mahasantri_profiles')
            .select('id')
            .eq('dosen_wali_id', profile.id)
            .eq('status', 'aktif');
        label = 'Beban Mengajar';
        value = '$kelasCount Kelas Aktif';
        subtitle = '${waliRows.length} Mahasantri bimbingan wali';

      case AppRole.bendahara:
        final menungguRows = await _client
            .from('pembayaran')
            .select('id')
            .eq('status', 'menunggu');
        final tagihanRows = await _client
            .from('tagihan')
            .select('nominal, nominal_terbayar')
            .neq('status', 'lunas');
        double tunggakan = 0;
        for (final row in tagihanRows) {
          final diff =
              _toDouble(row['nominal']) - _toDouble(row['nominal_terbayar']);
          if (diff > 0) tunggakan += diff;
        }
        label = 'Antrean Keuangan';
        value = '${menungguRows.length} Bukti Menunggu';
        subtitle = 'Total belum lunas ${_formatRupiah(tunggakan)}';

      case AppRole.admin:
        final mhsRows = await _client
            .from('mahasantri_profiles')
            .select('id')
            .eq('status', 'aktif');
        final suratRows = await _client
            .from('pengajuan_surat')
            .select('id')
            .inFilter('status', ['diajukan', 'diproses']);
        final bayarRows = await _client
            .from('pembayaran')
            .select('id')
            .eq('status', 'menunggu');
        label = 'Ringkasan Sistem';
        value = '${mhsRows.length} Mahasantri Aktif';
        subtitle =
            '${suratRows.length} surat aktif • ${bayarRows.length} bukti bayar';

      case AppRole.mudir:
        final mhsRows = await _client
            .from('mahasantri_profiles')
            .select('id')
            .eq('status', 'aktif');
        final suratRows = await _client
            .from('pengajuan_surat')
            .select('id')
            .inFilter('status', ['diajukan', 'diproses']);
        int kelasCount = 0;
        if (taId != null) {
          final kelasRows = await _client
              .from('kelas_jadwal')
              .select('id')
              .eq('tahun_akademik_id', taId);
          kelasCount = kelasRows.length;
        }
        label = 'Ikhtisar Pimpinan';
        value = '${mhsRows.length} Mahasantri Aktif';
        subtitle =
            '$kelasCount kelas aktif • ${suratRows.length} surat menunggu';
    }

    return DashboardSummary(
      tahunAkademikNama: taNama,
      highlightLabel: label,
      highlightValue: value,
      highlightSubtitle: subtitle,
      pengumuman: pengumuman,
    );
  }
}
