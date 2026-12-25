import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/dosen_models.dart';
import '../models/mudir_admin_models.dart';

class MudirAdminService {
  SupabaseClient get _client => Supabase.instance.client;

  double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  Future<T> _guard<T>(String label, Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      throw Exception('[$label] ${e.code ?? '-'}: ${e.message}');
    } catch (e) {
      throw Exception('[$label] $e');
    }
  }

  Future<List<AdminKrsItem>> fetchAllKrs({String? taId}) async {
    final krsRows = await _guard('krs', () async {
      var q = _client.from('krs').select(
            'id, mahasantri_id, tahun_akademik_id, semester_ke, status, '
            'catatan_pembimbing, diajukan_at, disetujui_oleh, disetujui_at, '
            'tahun_akademik(nama)',
          );
      if (taId != null && taId != 'semua') {
        q = q.eq('tahun_akademik_id', taId);
      }
      return await q.order('updated_at', ascending: false);
    });

    if (krsRows.isEmpty) return [];

    final krsIds = krsRows.map((r) => r['id'].toString()).toList();
    final mhsIds = krsRows
        .map((r) => r['mahasantri_id']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    final approverIds = krsRows
        .map((r) => r['disetujui_oleh']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    final profileIds = {...mhsIds, ...approverIds}.toList();

    final profileNames = <String, String>{};
    if (profileIds.isNotEmpty) {
      final pRows = await _guard(
        'profiles_krs',
        () async => await _client
            .from('profiles')
            .select('id, nama_lengkap')
            .inFilter('id', profileIds),
      );
      for (final r in pRows) {
        profileNames[r['id'].toString()] =
            r['nama_lengkap']?.toString() ?? 'Pengguna';
      }
    }

    final nimMap = <String, String>{};
    if (mhsIds.isNotEmpty) {
      final mRows = await _guard(
        'mahasantri_profiles_krs',
        () async => await _client
            .from('mahasantri_profiles')
            .select('id, nim')
            .inFilter('id', mhsIds),
      );
      for (final r in mRows) {
        nimMap[r['id'].toString()] = r['nim']?.toString() ?? '-';
      }
    }

    final detailRows = await _guard(
      'krs_detail',
      () async => await _client
          .from('krs_detail')
          .select(
            'krs_id, kelas_id, '
            'kelas_jadwal(nama_kelas, hari, jam_mulai, jam_selesai, '
            'mata_kuliah(kode_mk, nama_mk, sks))',
          )
          .inFilter('krs_id', krsIds),
    );

    final detailsByKrs = <String, List<AdminKrsDetailItem>>{};
    for (final d in detailRows) {
      final kId = d['krs_id']?.toString() ?? '';
      final kj = d['kelas_jadwal'] is Map<String, dynamic>
          ? d['kelas_jadwal'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final mk = kj['mata_kuliah'] is Map<String, dynamic>
          ? kj['mata_kuliah'] as Map<String, dynamic>
          : const <String, dynamic>{};
      detailsByKrs.putIfAbsent(kId, () => []).add(
            AdminKrsDetailItem(
              kelasId: d['kelas_id']?.toString() ?? '',
              kodeMk: mk['kode_mk']?.toString() ?? '-',
              namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
              sks: (mk['sks'] as num?)?.toInt() ?? 0,
              namaKelas: kj['nama_kelas']?.toString() ?? 'A',
              hari: kj['hari']?.toString() ?? 'senin',
              jamMulai: kj['jam_mulai']?.toString() ?? '08:00:00',
              jamSelesai: kj['jam_selesai']?.toString() ?? '09:40:00',
            ),
          );
    }

    return krsRows.map((r) {
      final id = r['id'].toString();
      final mId = r['mahasantri_id']?.toString() ?? '';
      final appId = r['disetujui_oleh']?.toString();
      final ta = r['tahun_akademik'] is Map<String, dynamic>
          ? r['tahun_akademik'] as Map<String, dynamic>
          : null;
      return AdminKrsItem(
        id: id,
        mahasantriId: mId,
        mahasantriNama: profileNames[mId] ?? 'Mahasantri',
        nim: nimMap[mId] ?? '-',
        tahunAkademikId: r['tahun_akademik_id']?.toString() ?? '',
        tahunAkademikNama: ta?['nama']?.toString() ?? '-',
        semesterKe: (r['semester_ke'] as num?)?.toInt() ?? 1,
        status: r['status']?.toString() ?? 'draft',
        catatanPembimbing: r['catatan_pembimbing']?.toString(),
        diajukanAt: r['diajukan_at']?.toString(),
        disetujuiOlehNama:
            (appId != null && appId.isNotEmpty) ? profileNames[appId] : null,
        disetujuiAt: r['disetujui_at']?.toString(),
        details: detailsByKrs[id] ?? const [],
      );
    }).toList();
  }

  Future<void> updateKrsStatus({
    required String krsId,
    required String status,
    required String adminId,
    String? catatanPembimbing,
  }) =>
      _guard('krs_update', () async {
        final note = (catatanPembimbing ?? '').trim();
        final payload = <String, dynamic>{
          'status': status,
          'catatan_pembimbing': note.isEmpty ? null : note,
        };
        if (status == 'disetujui') {
          payload['disetujui_oleh'] = adminId;
          payload['disetujui_at'] = DateTime.now().toIso8601String();
        } else {
          payload['disetujui_oleh'] = null;
          payload['disetujui_at'] = null;
        }
        await _client.from('krs').update(payload).eq('id', krsId);
      });

  Future<void> deleteKrs(String krsId) async {
    await _client.from('krs').delete().eq('id', krsId);
  }

  Future<MonitoringAkademikData> fetchMonitoringAkademik({String? taId}) async {
    final mhsRows = await _guard(
      'mahasantri_profiles',
      () async => await _client.from('mahasantri_profiles').select('status'),
    );
    var mhsAktif = 0, mhsCuti = 0, mhsNon = 0, mhsLulus = 0, mhsKeluar = 0;
    for (final r in mhsRows) {
      switch (r['status']?.toString()) {
        case 'aktif':
          mhsAktif++;
        case 'cuti':
          mhsCuti++;
        case 'nonaktif':
          mhsNon++;
        case 'lulus':
          mhsLulus++;
        case 'keluar':
          mhsKeluar++;
      }
    }

    final dosenRows = await _guard(
      'profiles_dosen',
      () async => await _client
          .from('profiles')
          .select('id')
          .eq('role', 'dosen')
          .eq('is_active', true),
    );
    final mkRows = await _guard(
      'mata_kuliah',
      () async => await _client.from('mata_kuliah').select('id'),
    );

    final krsRows = await _guard('krs_rekap', () async {
      var q = _client.from('krs').select('status');
      if (taId != null && taId != 'semua') {
        q = q.eq('tahun_akademik_id', taId);
      }
      return await q;
    });
    var kDraft = 0, kDiajukan = 0, kSetuju = 0, kTolak = 0;
    for (final r in krsRows) {
      switch (r['status']?.toString()) {
        case 'draft':
          kDraft++;
        case 'diajukan':
          kDiajukan++;
        case 'disetujui':
          kSetuju++;
        case 'ditolak':
          kTolak++;
      }
    }

    final kelasRows = await _guard('kelas_jadwal', () async {
      var q = _client.from('kelas_jadwal').select(
            'id, tahun_akademik_id, dosen_id, nama_kelas, hari, '
            'jam_mulai, jam_selesai, ruangan, kuota, '
            'mata_kuliah(kode_mk, nama_mk, sks)',
          );
      if (taId != null && taId != 'semua') {
        q = q.eq('tahun_akademik_id', taId);
      }
      return await q;
    });

    final kelasIds = kelasRows.map((r) => r['id'].toString()).toList();
    final dosenIds = kelasRows
        .map((r) => r['dosen_id']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    final dosenNames = <String, String>{};
    if (dosenIds.isNotEmpty) {
      final dRows = await _guard(
        'profiles_pengampu',
        () async => await _client
            .from('profiles')
            .select('id, nama_lengkap')
            .inFilter('id', dosenIds),
      );
      for (final r in dRows) {
        dosenNames[r['id'].toString()] =
            r['nama_lengkap']?.toString() ?? 'Dosen';
      }
    }

    final pesertaCount = <String, int>{};
    final pertCount = <String, int>{};
    final pertToKelas = <String, String>{};
    final hadirByKelas = <String, int>{};
    final totalByKelas = <String, int>{};
    var hadirAll = 0, izinAll = 0, sakitAll = 0, alphaAll = 0;

    if (kelasIds.isNotEmpty) {
      final kdRows = await _guard(
        'krs_detail_monitoring',
        () async => await _client
            .from('krs_detail')
            .select('kelas_id, krs!inner(status)')
            .inFilter('kelas_id', kelasIds)
            .eq('krs.status', 'disetujui'),
      );
      for (final r in kdRows) {
        final kid = r['kelas_id'].toString();
        pesertaCount[kid] = (pesertaCount[kid] ?? 0) + 1;
      }

      final pertRows = await _guard(
        'pertemuan_presensi',
        () async => await _client
            .from('pertemuan_presensi')
            .select('id, kelas_id')
            .inFilter('kelas_id', kelasIds),
      );
      final pertIds = <String>[];
      for (final r in pertRows) {
        final pid = r['id'].toString();
        final kid = r['kelas_id'].toString();
        pertIds.add(pid);
        pertToKelas[pid] = kid;
        pertCount[kid] = (pertCount[kid] ?? 0) + 1;
      }

      if (pertIds.isNotEmpty) {
        final pdRows = await _guard(
          'presensi_detail',
          () async => await _client
              .from('presensi_detail')
              .select('pertemuan_id, status')
              .inFilter('pertemuan_id', pertIds),
        );
        for (final r in pdRows) {
          final pid = r['pertemuan_id']?.toString() ?? '';
          final kid = pertToKelas[pid] ?? '';
          final st = r['status']?.toString() ?? '';
          if (kid.isNotEmpty) {
            totalByKelas[kid] = (totalByKelas[kid] ?? 0) + 1;
          }
          if (st == 'hadir') {
            hadirAll++;
            if (kid.isNotEmpty) {
              hadirByKelas[kid] = (hadirByKelas[kid] ?? 0) + 1;
            }
          } else if (st == 'izin') {
            izinAll++;
          } else if (st == 'sakit') {
            sakitAll++;
          } else if (st == 'alpha') {
            alphaAll++;
          }
        }
      }
    }

    final kelasList = kelasRows.map((r) {
      final kid = r['id'].toString();
      final mk = r['mata_kuliah'] is Map<String, dynamic>
          ? r['mata_kuliah'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final did = r['dosen_id']?.toString();
      return KelasMonitoringItem(
        id: kid,
        tahunAkademikId: r['tahun_akademik_id']?.toString() ?? '',
        kodeMk: mk['kode_mk']?.toString() ?? '-',
        namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
        sks: (mk['sks'] as num?)?.toInt() ?? 0,
        namaKelas: r['nama_kelas']?.toString() ?? 'A',
        hari: r['hari']?.toString() ?? 'senin',
        jamMulai: r['jam_mulai']?.toString() ?? '08:00:00',
        jamSelesai: r['jam_selesai']?.toString() ?? '09:40:00',
        ruangan: r['ruangan']?.toString(),
        dosenNama: (did != null && did.isNotEmpty) ? dosenNames[did] : null,
        kuota: (r['kuota'] as num?)?.toInt() ?? 40,
        jumlahPeserta: pesertaCount[kid] ?? 0,
        jumlahPertemuan: pertCount[kid] ?? 0,
        totalHadir: hadirByKelas[kid] ?? 0,
        totalPresensi: totalByKelas[kid] ?? 0,
      );
    }).toList();

    kelasList.sort((a, b) {
      final h = hariOrder(a.hari).compareTo(hariOrder(b.hari));
      if (h != 0) return h;
      final j = a.jamMulai.compareTo(b.jamMulai);
      return j != 0 ? j : a.namaMk.compareTo(b.namaMk);
    });

    return MonitoringAkademikData(
      totalMahasantri: mhsRows.length,
      mhsAktif: mhsAktif,
      mhsCuti: mhsCuti,
      mhsNonaktif: mhsNon,
      mhsLulus: mhsLulus,
      mhsKeluar: mhsKeluar,
      totalDosen: dosenRows.length,
      totalMataKuliah: mkRows.length,
      krsDraft: kDraft,
      krsDiajukan: kDiajukan,
      krsDisetujui: kSetuju,
      krsDitolak: kTolak,
      totalPertemuan: pertToKelas.length,
      hadirCount: hadirAll,
      izinCount: izinAll,
      sakitCount: sakitAll,
      alphaCount: alphaAll,
      kelasList: kelasList,
    );
  }

  Future<LaporanNilaiData> fetchLaporanNilai({String? taId}) async {
    final kelasRows = await _guard('kelas_jadwal_nilai', () async {
      var q = _client.from('kelas_jadwal').select(
            'id, dosen_id, nama_kelas, mata_kuliah(kode_mk, nama_mk, sks)',
          );
      if (taId != null && taId != 'semua') {
        q = q.eq('tahun_akademik_id', taId);
      }
      return await q;
    });

    if (kelasRows.isEmpty) {
      return const LaporanNilaiData(kelasList: [], distribusiHuruf: {});
    }

    final kelasIds = kelasRows.map((r) => r['id'].toString()).toList();
    final dosenIds = kelasRows
        .map((r) => r['dosen_id']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    final kdRows = await _guard(
      'krs_detail_nilai',
      () async => await _client
          .from('krs_detail')
          .select('id, kelas_id, krs!inner(mahasantri_id, status)')
          .inFilter('kelas_id', kelasIds)
          .eq('krs.status', 'disetujui'),
    );

    final kdIds = kdRows.map((r) => r['id'].toString()).toList();
    final mhsIds = kdRows
        .map((r) {
          final krs = r['krs'];
          return krs is Map<String, dynamic>
              ? (krs['mahasantri_id']?.toString() ?? '')
              : '';
        })
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    final allProfileIds = {...dosenIds, ...mhsIds}.toList();
    final profileNames = <String, String>{};
    if (allProfileIds.isNotEmpty) {
      final pRows = await _guard(
        'profiles_nilai',
        () async => await _client
            .from('profiles')
            .select('id, nama_lengkap')
            .inFilter('id', allProfileIds),
      );
      for (final r in pRows) {
        profileNames[r['id'].toString()] =
            r['nama_lengkap']?.toString() ?? 'Pengguna';
      }
    }

    final nimMap = <String, String>{};
    if (mhsIds.isNotEmpty) {
      final mRows = await _guard(
        'mahasantri_nim_nilai',
        () async => await _client
            .from('mahasantri_profiles')
            .select('id, nim')
            .inFilter('id', mhsIds),
      );
      for (final r in mRows) {
        nimMap[r['id'].toString()] = r['nim']?.toString() ?? '-';
      }
    }

    final nilaiByKd = <String, Map<String, dynamic>>{};
    final distribusi = <String, int>{};
    if (kdIds.isNotEmpty) {
      final nRows = await _guard(
        'nilai',
        () async => await _client
            .from('nilai')
            .select(
              'krs_detail_id, nilai_kehadiran, nilai_tugas, nilai_uts, '
              'nilai_uas, nilai_akhir, nilai_huruf, bobot, is_published',
            )
            .inFilter('krs_detail_id', kdIds),
      );
      for (final r in nRows) {
        final kdid = r['krs_detail_id']?.toString() ?? '';
        nilaiByKd[kdid] = r;
        final huruf = (r['nilai_huruf']?.toString() ?? '').trim();
        if (huruf.isNotEmpty) {
          distribusi[huruf] = (distribusi[huruf] ?? 0) + 1;
        }
      }
    }

    final pesertaByKelas = <String, List<NilaiPesertaLaporan>>{};
    for (final r in kdRows) {
      final kdid = r['id'].toString();
      final kid = r['kelas_id'].toString();
      final krs = r['krs'] is Map<String, dynamic>
          ? r['krs'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final mid = krs['mahasantri_id']?.toString() ?? '';
      final n = nilaiByKd[kdid];
      pesertaByKelas.putIfAbsent(kid, () => []).add(
            NilaiPesertaLaporan(
              namaLengkap: profileNames[mid] ?? 'Mahasantri',
              nim: nimMap[mid] ?? '-',
              sudahDinilai: n != null,
              isPublished: n?['is_published'] == true,
              nilaiKehadiran: _toDouble(n?['nilai_kehadiran']),
              nilaiTugas: _toDouble(n?['nilai_tugas']),
              nilaiUts: _toDouble(n?['nilai_uts']),
              nilaiUas: _toDouble(n?['nilai_uas']),
              nilaiAkhir: _toDouble(n?['nilai_akhir']),
              nilaiHuruf: n?['nilai_huruf']?.toString(),
              bobot: _toDouble(n?['bobot']),
            ),
          );
    }

    final list = kelasRows.map((r) {
      final kid = r['id'].toString();
      final did = r['dosen_id']?.toString();
      final mk = r['mata_kuliah'] is Map<String, dynamic>
          ? r['mata_kuliah'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final peserta = pesertaByKelas[kid] ?? [];
      peserta.sort((a, b) => a.namaLengkap.compareTo(b.namaLengkap));
      return KelasLaporanNilai(
        kelasId: kid,
        kodeMk: mk['kode_mk']?.toString() ?? '-',
        namaMk: mk['nama_mk']?.toString() ?? 'Mata Kuliah',
        sks: (mk['sks'] as num?)?.toInt() ?? 0,
        namaKelas: r['nama_kelas']?.toString() ?? 'A',
        dosenNama: (did != null && did.isNotEmpty)
            ? (profileNames[did] ?? 'Dosen')
            : 'Belum diatur',
        peserta: peserta,
      );
    }).toList();

    list.sort((a, b) {
      final c = a.namaMk.compareTo(b.namaMk);
      return c != 0 ? c : a.namaKelas.compareTo(b.namaKelas);
    });

    return LaporanNilaiData(kelasList: list, distribusiHuruf: distribusi);
  }
}
