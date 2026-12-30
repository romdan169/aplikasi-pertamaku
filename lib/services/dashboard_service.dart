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

  String _shortTime(dynamic raw) {
    final s = raw?.toString() ?? '00:00';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  String _todayHariKey() {
    switch (DateTime.now().weekday) {
      case DateTime.monday:
        return 'senin';
      case DateTime.tuesday:
        return 'selasa';
      case DateTime.wednesday:
        return 'rabu';
      case DateTime.thursday:
        return 'kamis';
      case DateTime.friday:
        return 'jumat';
      case DateTime.saturday:
        return 'sabtu';
      case DateTime.sunday:
        return 'ahad';
      default:
        return 'senin';
    }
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

  ({
    double total,
    double terbayar,
    double sisa,
    int belumLunas,
  }) _aggregateTagihan(List<dynamic> rows) {
    double total = 0;
    double terbayar = 0;
    double sisa = 0;
    int belumLunas = 0;
    for (final raw in rows) {
      if (raw is! Map) continue;
      final nominal = _toDouble(raw['nominal']);
      final bayar = _toDouble(raw['nominal_terbayar']);
      final status = raw['status']?.toString() ?? '';
      total += nominal;
      terbayar += bayar;
      if (status != 'lunas') {
        belumLunas++;
        final diff = nominal - bayar;
        if (diff > 0) sisa += diff;
      }
    }
    return (
      total: total,
      terbayar: terbayar,
      sisa: sisa,
      belumLunas: belumLunas,
    );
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

    double ipk = 0;
    int sksLulus = 0;
    String? krsStatus;
    int krsJumlahMk = 0;
    int krsTotalSks = 0;

    double totalTagihan = 0;
    double sudahDibayar = 0;
    double sisaTagihan = 0;
    int jumlahBelumLunas = 0;

    int pembayaranMenunggu = 0;
    double nominalMenunggu = 0;
    int suratMenunggu = 0;
    int totalMhsAktif = 0;
    int totalKelasAktif = 0;

    List<DosenJadwalPreviewItem> dosenJadwal = const [];
    bool isHariIni = false;
    int dosenTotalKelas = 0;

    switch (profile.role) {
      case AppRole.mahasantri:
        final ipkRow = await _client
            .from('v_transkrip_ipk')
            .select('ipk, total_sks_lulus')
            .eq('mahasantri_id', profile.id)
            .maybeSingle();
        ipk = _toDouble(ipkRow?['ipk']);
        sksLulus = _toInt(ipkRow?['total_sks_lulus']);

        final tagihanRows = await _client
            .from('tagihan')
            .select('nominal, nominal_terbayar, status')
            .eq('mahasantri_id', profile.id);
        final agg = _aggregateTagihan(tagihanRows);
        totalTagihan = agg.total;
        sudahDibayar = agg.terbayar;
        sisaTagihan = agg.sisa;
        jumlahBelumLunas = agg.belumLunas;

        if (taId != null) {
          try {
            final krsRow = await _client
                .from('krs')
                .select('id, status')
                .eq('mahasantri_id', profile.id)
                .eq('tahun_akademik_id', taId)
                .maybeSingle();
            if (krsRow != null) {
              krsStatus = krsRow['status']?.toString();
              final krsId = krsRow['id']?.toString();
              if (krsId != null && krsId.isNotEmpty) {
                final detailRows = await _client
                    .from('krs_detail')
                    .select('kelas_id')
                    .eq('krs_id', krsId);
                final kelasIds = detailRows
                    .map((r) => r['kelas_id']?.toString() ?? '')
                    .where((id) => id.isNotEmpty)
                    .toSet()
                    .toList();
                krsJumlahMk = kelasIds.length;
                if (kelasIds.isNotEmpty) {
                  final kelasRows = await _client
                      .from('kelas_jadwal')
                      .select('id, mata_kuliah_id')
                      .inFilter('id', kelasIds);
                  final mkIds = kelasRows
                      .map((r) => r['mata_kuliah_id']?.toString() ?? '')
                      .where((id) => id.isNotEmpty)
                      .toSet()
                      .toList();
                  if (mkIds.isNotEmpty) {
                    final mkRows = await _client
                        .from('mata_kuliah')
                        .select('id, sks')
                        .inFilter('id', mkIds);
                    final sksMap = <String, int>{};
                    for (final m in mkRows) {
                      final id = m['id']?.toString() ?? '';
                      if (id.isNotEmpty) sksMap[id] = _toInt(m['sks']);
                    }
                    int sumSks = 0;
                    for (final k in kelasRows) {
                      final mid = k['mata_kuliah_id']?.toString() ?? '';
                      sumSks += sksMap[mid] ?? 0;
                    }
                    krsTotalSks = sumSks;
                  }
                }
              }
            }
          } catch (_) {}
        }

        label = 'Ringkasan Akademik';
        value = 'IPK ${ipk.toStringAsFixed(2)}';
        subtitle = jumlahBelumLunas == 0
            ? '$sksLulus SKS Lulus • Semua tagihan lunas'
            : '$sksLulus SKS Lulus • Tagihan ${_formatRupiah(sisaTagihan)}';

      case AppRole.dosen:
        if (taId != null) {
          final kelasRows = await _client
              .from('kelas_jadwal')
              .select(
                'id, mata_kuliah_id, nama_kelas, hari, jam_mulai, jam_selesai, ruangan',
              )
              .eq('tahun_akademik_id', taId)
              .eq('dosen_id', profile.id);
          dosenTotalKelas = kelasRows.length;

          if (kelasRows.isNotEmpty) {
            try {
              final mkIds = kelasRows
                  .map((r) => r['mata_kuliah_id']?.toString() ?? '')
                  .where((id) => id.isNotEmpty)
                  .toSet()
                  .toList();
              final mkMap = <String, Map<String, dynamic>>{};
              if (mkIds.isNotEmpty) {
                final mkRows = await _client
                    .from('mata_kuliah')
                    .select('id, kode_mk, nama_mk')
                    .inFilter('id', mkIds);
                for (final m in mkRows) {
                  final id = m['id']?.toString() ?? '';
                  if (id.isNotEmpty) {
                    mkMap[id] = Map<String, dynamic>.from(m);
                  }
                }
              }

              final allItems = kelasRows.map((row) {
                final mkId = row['mata_kuliah_id']?.toString() ?? '';
                final mk = mkMap[mkId] ?? const <String, dynamic>{};
                return DosenJadwalPreviewItem(
                  id: row['id']?.toString() ?? '',
                  kodeMk: mk['kode_mk']?.toString() ?? '-',
                  namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
                  namaKelas: row['nama_kelas']?.toString() ?? 'A',
                  hari: row['hari']?.toString().toLowerCase() ?? 'senin',
                  jamMulai: _shortTime(row['jam_mulai']),
                  jamSelesai: _shortTime(row['jam_selesai']),
                  ruangan: row['ruangan']?.toString(),
                );
              }).toList()
                ..sort((a, b) {
                  final h = a.hariOrder.compareTo(b.hariOrder);
                  return h != 0 ? h : a.jamMulai.compareTo(b.jamMulai);
                });

              final todayKey = _todayHariKey();
              final todayList =
                  allItems.where((k) => k.hari == todayKey).toList();
              if (todayList.isNotEmpty) {
                isHariIni = true;
                dosenJadwal = todayList.take(4).toList();
              } else {
                isHariIni = false;
                dosenJadwal = allItems.take(4).toList();
              }
            } catch (_) {}
          }
        }
        label = 'Jadwal Mengajar';
        value = '$dosenTotalKelas Kelas Aktif';
        subtitle = isHariIni
            ? '${dosenJadwal.length} kelas dijadwalkan hari ini'
            : 'Tidak ada kelas hari ini • $taNama';

      case AppRole.bendahara:
        final menungguRows = await _client
            .from('pembayaran')
            .select('id, nominal_bayar')
            .eq('status', 'menunggu');
        pembayaranMenunggu = menungguRows.length;
        for (final row in menungguRows) {
          nominalMenunggu += _toDouble(row['nominal_bayar']);
        }

        final tagihanRows = await _client
            .from('tagihan')
            .select('nominal, nominal_terbayar, status');
        final agg = _aggregateTagihan(tagihanRows);
        totalTagihan = agg.total;
        sudahDibayar = agg.terbayar;
        sisaTagihan = agg.sisa;
        jumlahBelumLunas = agg.belumLunas;

        label = 'Keuangan Kampus';
        value = '$pembayaranMenunggu Bukti Menunggu';
        subtitle = 'Sisa belum lunas ${_formatRupiah(sisaTagihan)}';

      case AppRole.admin:
        final mhsRows = await _client
            .from('mahasantri_profiles')
            .select('id')
            .eq('status', 'aktif');
        totalMhsAktif = mhsRows.length;

        final suratRows = await _client
            .from('pengajuan_surat')
            .select('id')
            .inFilter('status', ['diajukan', 'diproses']);
        suratMenunggu = suratRows.length;

        final bayarRows = await _client
            .from('pembayaran')
            .select('id, nominal_bayar')
            .eq('status', 'menunggu');
        pembayaranMenunggu = bayarRows.length;
        for (final row in bayarRows) {
          nominalMenunggu += _toDouble(row['nominal_bayar']);
        }

        try {
          final tagihanRows = await _client
              .from('tagihan')
              .select('nominal, nominal_terbayar, status');
          final agg = _aggregateTagihan(tagihanRows);
          totalTagihan = agg.total;
          sudahDibayar = agg.terbayar;
          sisaTagihan = agg.sisa;
          jumlahBelumLunas = agg.belumLunas;
        } catch (_) {}

        if (taId != null) {
          try {
            final kelasRows = await _client
                .from('kelas_jadwal')
                .select('id')
                .eq('tahun_akademik_id', taId);
            totalKelasAktif = kelasRows.length;
          } catch (_) {}
        }

        label = 'Ringkasan Sistem';
        value = '$totalMhsAktif Mahasantri Aktif';
        subtitle =
            '$suratMenunggu surat aktif • $pembayaranMenunggu bukti bayar';

      case AppRole.mudir:
        final mhsRows = await _client
            .from('mahasantri_profiles')
            .select('id')
            .eq('status', 'aktif');
        totalMhsAktif = mhsRows.length;

        final suratRows = await _client
            .from('pengajuan_surat')
            .select('id')
            .inFilter('status', ['diajukan', 'diproses']);
        suratMenunggu = suratRows.length;

        if (taId != null) {
          final kelasRows = await _client
              .from('kelas_jadwal')
              .select('id')
              .eq('tahun_akademik_id', taId);
          totalKelasAktif = kelasRows.length;
        }

        try {
          final tagihanRows = await _client
              .from('tagihan')
              .select('nominal, nominal_terbayar, status');
          final agg = _aggregateTagihan(tagihanRows);
          totalTagihan = agg.total;
          sudahDibayar = agg.terbayar;
          sisaTagihan = agg.sisa;
          jumlahBelumLunas = agg.belumLunas;
        } catch (_) {}

        label = 'Ikhtisar Pimpinan';
        value = '$totalMhsAktif Mahasantri Aktif';
        subtitle = '$totalKelasAktif kelas aktif • $suratMenunggu surat menunggu';
    }

    return DashboardSummary(
      tahunAkademikNama: taNama,
      highlightLabel: label,
      highlightValue: value,
      highlightSubtitle: subtitle,
      pengumuman: pengumuman,
      ipk: ipk,
      sksLulus: sksLulus,
      krsStatus: krsStatus,
      krsJumlahMk: krsJumlahMk,
      krsTotalSks: krsTotalSks,
      totalTagihan: totalTagihan,
      sudahDibayar: sudahDibayar,
      sisaTagihan: sisaTagihan,
      jumlahTagihanBelumLunas: jumlahBelumLunas,
      pembayaranMenunggu: pembayaranMenunggu,
      nominalMenunggu: nominalMenunggu,
      suratMenunggu: suratMenunggu,
      totalMahasantriAktif: totalMhsAktif,
      totalKelasAktif: totalKelasAktif,
      dosenJadwal: dosenJadwal,
      isDosenJadwalHariIni: isHariIni,
      dosenTotalKelas: dosenTotalKelas,
    );
  }
}
