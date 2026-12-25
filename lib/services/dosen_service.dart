import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/dosen_models.dart';

class DosenService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<String?> fetchActiveTaId() async {
    final row = await _client
        .from('tahun_akademik')
        .select('id')
        .eq('is_aktif', true)
        .maybeSingle();
    return row?['id']?.toString();
  }

  Future<Map<String, ({String nama, String nim, int semester})>>
      _fetchMahasantriMeta(Iterable<String> rawIds) async {
    final ids = rawIds.where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) return const {};
    final results = await Future.wait<dynamic>([
      _client
          .from('profiles')
          .select('id, nama_lengkap')
          .inFilter('id', ids),
      _client
          .from('mahasantri_profiles')
          .select('id, nim, semester_aktif')
          .inFilter('id', ids),
    ]);
    final names = <String, String>{
      for (final r in results[0])
        r['id'].toString(): r['nama_lengkap']?.toString() ?? 'Mahasantri',
    };
    final mp = <String, Map<String, dynamic>>{
      for (final r in results[1]) r['id'].toString(): r,
    };
    return {
      for (final id in ids)
        id: (
          nama: names[id] ?? 'Mahasantri',
          nim: mp[id]?['nim']?.toString() ?? '-',
          semester: (mp[id]?['semester_aktif'] as num?)?.toInt() ?? 0,
        ),
    };
  }

  Future<List<KelasMengajarItem>> fetchKelasMengajar(String dosenId) async {
    final rows = await _client
        .from('kelas_jadwal')
        .select(
          'id, tahun_akademik_id, mata_kuliah_id, nama_kelas, hari, '
          'jam_mulai, jam_selesai, ruangan, kuota, '
          'mata_kuliah(kode_mk, nama_mk, sks, semester_paket), '
          'tahun_akademik(nama)',
        )
        .eq('dosen_id', dosenId);

    final kelasIds = rows.map((r) => r['id'].toString()).toList();
    final pesertaCount = <String, int>{};
    final pertemuanCount = <String, int>{};

    if (kelasIds.isNotEmpty) {
      final extra = await Future.wait<dynamic>([
        _client
            .from('krs_detail')
            .select('kelas_id, krs!inner(status)')
            .inFilter('kelas_id', kelasIds)
            .eq('krs.status', 'disetujui'),
        _client
            .from('pertemuan_presensi')
            .select('kelas_id')
            .inFilter('kelas_id', kelasIds),
      ]);
      for (final r in extra[0]) {
        final kid = r['kelas_id'].toString();
        pesertaCount[kid] = (pesertaCount[kid] ?? 0) + 1;
      }
      for (final r in extra[1]) {
        final kid = r['kelas_id'].toString();
        pertemuanCount[kid] = (pertemuanCount[kid] ?? 0) + 1;
      }
    }

    final list = rows.map((r) {
      final kid = r['id'].toString();
      return KelasMengajarItem.fromMap(
        r,
        jumlahPeserta: pesertaCount[kid] ?? 0,
        jumlahPertemuan: pertemuanCount[kid] ?? 0,
      );
    }).toList();

    list.sort((a, b) {
      final h = hariOrder(a.hari).compareTo(hariOrder(b.hari));
      return h != 0 ? h : a.jamMulai.compareTo(b.jamMulai);
    });
    return list;
  }

  Future<List<PesertaKelasItem>> fetchPesertaKelas(String kelasId) async {
    final rows = await _client
        .from('krs_detail')
        .select('id, krs!inner(mahasantri_id, status)')
        .eq('kelas_id', kelasId)
        .eq('krs.status', 'disetujui');

    final mIds = rows
        .map((r) => (r['krs'] as Map<String, dynamic>)['mahasantri_id'].toString())
        .toList();
    final meta = await _fetchMahasantriMeta(mIds);

    final list = rows.map((r) {
      final krs = r['krs'] as Map<String, dynamic>;
      final mid = krs['mahasantri_id'].toString();
      final info = meta[mid];
      return PesertaKelasItem(
        krsDetailId: r['id'].toString(),
        mahasantriId: mid,
        namaLengkap: info?.nama ?? 'Mahasantri',
        nim: info?.nim ?? '-',
        semesterAktif: info?.semester ?? 0,
      );
    }).toList();

    list.sort((a, b) => a.namaLengkap.toLowerCase().compareTo(b.namaLengkap.toLowerCase()));
    return list;
  }

  Future<List<PertemuanItem>> fetchPertemuanByKelas(String kelasId) async {
    final rows = await _client
        .from('pertemuan_presensi')
        .select('id, kelas_id, pertemuan_ke, tanggal, materi, catatan_dosen')
        .eq('kelas_id', kelasId)
        .order('pertemuan_ke', ascending: true);

    final ids = rows.map((r) => r['id'].toString()).toList();
    final counts = <String, Map<String, int>>{};
    if (ids.isNotEmpty) {
      final details = await _client
          .from('presensi_detail')
          .select('pertemuan_id, status')
          .inFilter('pertemuan_id', ids);
      for (final d in details) {
        final pid = d['pertemuan_id'].toString();
        final st = d['status']?.toString() ?? 'hadir';
        final bucket = counts.putIfAbsent(pid, () => {});
        bucket[st] = (bucket[st] ?? 0) + 1;
      }
    }

    return rows.map((r) {
      final pid = r['id'].toString();
      final c = counts[pid] ?? const {};
      return PertemuanItem.fromMap(
        r,
        hadir: c['hadir'] ?? 0,
        izin: c['izin'] ?? 0,
        sakit: c['sakit'] ?? 0,
        alpha: c['alpha'] ?? 0,
      );
    }).toList();
  }

  Future<String> savePertemuan({
    String? id,
    required String kelasId,
    required int pertemuanKe,
    required String tanggal,
    required String dosenId,
    String? materi,
    String? catatanDosen,
  }) async {
    final payload = <String, dynamic>{
      'kelas_id': kelasId,
      'pertemuan_ke': pertemuanKe,
      'tanggal': tanggal,
      'materi': (materi == null || materi.trim().isEmpty) ? null : materi.trim(),
      'catatan_dosen': (catatanDosen == null || catatanDosen.trim().isEmpty)
          ? null
          : catatanDosen.trim(),
      if (id == null) 'dibuka_oleh': dosenId,
    };
    if (id == null) {
      final res = await _client
          .from('pertemuan_presensi')
          .insert(payload)
          .select('id')
          .single();
      return res['id'].toString();
    }
    await _client.from('pertemuan_presensi').update(payload).eq('id', id);
    return id;
  }

  Future<List<PresensiInputRow>> fetchPresensiRows(
    String kelasId,
    String pertemuanId,
  ) async {
    final results = await Future.wait<dynamic>([
      fetchPesertaKelas(kelasId),
      _client
          .from('presensi_detail')
          .select('mahasantri_id, status, keterangan')
          .eq('pertemuan_id', pertemuanId),
    ]);
    final peserta = results[0] as List<PesertaKelasItem>;
    final existingRows = results[1] as List<dynamic>;
    final existingMap = <String, Map<String, dynamic>>{
      for (final r in existingRows)
        (r as Map<String, dynamic>)['mahasantri_id'].toString(): r,
    };

    return peserta.map((p) {
      final ex = existingMap[p.mahasantriId];
      return PresensiInputRow(
        mahasantriId: p.mahasantriId,
        namaLengkap: p.namaLengkap,
        nim: p.nim,
        status: ex?['status']?.toString() ?? 'hadir',
        keterangan: ex?['keterangan']?.toString() ?? '',
      );
    }).toList();
  }

  Future<void> savePresensiBatch(
    String pertemuanId,
    List<PresensiInputRow> rows,
  ) async {
    if (rows.isEmpty) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final payload = rows
        .map((r) => {
              'pertemuan_id': pertemuanId,
              'mahasantri_id': r.mahasantriId,
              'status': r.status,
              'keterangan':
                  r.keterangan.trim().isEmpty ? null : r.keterangan.trim(),
              'waktu_catat': nowIso,
            })
        .toList();
    await _client
        .from('presensi_detail')
        .upsert(payload, onConflict: 'pertemuan_id,mahasantri_id');
  }

  Future<List<NilaiPesertaItem>> fetchNilaiByKelas(String kelasId) async {
    final peserta = await fetchPesertaKelas(kelasId);
    if (peserta.isEmpty) return const [];

    final krsDetailIds = peserta.map((p) => p.krsDetailId).toList();
    final extra = await Future.wait<dynamic>([
      _client
          .from('nilai')
          .select(
            'id, krs_detail_id, nilai_kehadiran, nilai_tugas, nilai_uts, '
            'nilai_uas, nilai_akhir, nilai_huruf, bobot, is_published',
          )
          .inFilter('krs_detail_id', krsDetailIds),
      _client.from('pertemuan_presensi').select('id').eq('kelas_id', kelasId),
    ]);

    final nilaiMap = <String, Map<String, dynamic>>{
      for (final r in extra[0]) r['krs_detail_id'].toString(): r,
    };

    final pertemuanIds = extra[1].map((r) => r['id'].toString()).toList();
    final hadirMap = <String, int>{};
    if (pertemuanIds.isNotEmpty) {
      final presRows = await _client
          .from('presensi_detail')
          .select('mahasantri_id, status')
          .inFilter('pertemuan_id', pertemuanIds);
      for (final r in presRows) {
        if (r['status']?.toString() == 'hadir') {
          final mid = r['mahasantri_id'].toString();
          hadirMap[mid] = (hadirMap[mid] ?? 0) + 1;
        }
      }
    }

    final totalPertemuan = pertemuanIds.length;
    return peserta.map((p) {
      final n = nilaiMap[p.krsDetailId];
      final double? pctHadir = totalPertemuan > 0
          ? double.parse(
              (((hadirMap[p.mahasantriId] ?? 0) / totalPertemuan) * 100)
                  .toStringAsFixed(2),
            )
          : null;
      return NilaiPesertaItem(
        krsDetailId: p.krsDetailId,
        mahasantriId: p.mahasantriId,
        namaLengkap: p.namaLengkap,
        nim: p.nim,
        nilaiId: n?['id']?.toString(),
        nilaiKehadiran: toNullableDouble(n?['nilai_kehadiran']),
        nilaiTugas: toNullableDouble(n?['nilai_tugas']),
        nilaiUts: toNullableDouble(n?['nilai_uts']),
        nilaiUas: toNullableDouble(n?['nilai_uas']),
        nilaiAkhir: toNullableDouble(n?['nilai_akhir']),
        nilaiHuruf: n?['nilai_huruf']?.toString(),
        bobot: toNullableDouble(n?['bobot']),
        isPublished: n?['is_published'] == true,
        persenKehadiran: pctHadir,
      );
    }).toList();
  }

  Future<void> saveNilai({
    required String krsDetailId,
    required String dosenId,
    required double? kehadiran,
    required double? tugas,
    required double? uts,
    required double? uas,
    required bool isPublished,
  }) async {
    await _client.from('nilai').upsert(
      {
        'krs_detail_id': krsDetailId,
        'nilai_kehadiran': kehadiran,
        'nilai_tugas': tugas,
        'nilai_uts': uts,
        'nilai_uas': uas,
        'is_published': isPublished,
        'diinput_oleh': dosenId,
      },
      onConflict: 'krs_detail_id',
    );
  }

  Future<void> publishAllNilai(List<String> krsDetailIds) async {
    if (krsDetailIds.isEmpty) return;
    await _client
        .from('nilai')
        .update({'is_published': true})
        .inFilter('krs_detail_id', krsDetailIds);
  }

  Future<List<KrsValidasiItem>> fetchKrsForValidasi() async {
    final rows = await _client
        .from('krs')
        .select(
          'id, mahasantri_id, tahun_akademik_id, semester_ke, status, '
          'catatan_pembimbing, diajukan_at, disetujui_at, tahun_akademik(nama)',
        )
        .neq('status', 'draft')
        .order('created_at', ascending: false);

    if (rows.isEmpty) return const [];
    final krsIds = rows.map((r) => r['id'].toString()).toList();
    final mIds = rows.map((r) => r['mahasantri_id'].toString()).toList();

    final extra = await Future.wait<dynamic>([
      _fetchMahasantriMeta(mIds),
      _client
          .from('krs_detail')
          .select(
            'id, krs_id, kelas_id, '
            'kelas_jadwal(nama_kelas, hari, jam_mulai, jam_selesai, '
            'mata_kuliah(kode_mk, nama_mk, sks))',
          )
          .inFilter('krs_id', krsIds),
    ]);

    final meta =
        extra[0] as Map<String, ({String nama, String nim, int semester})>;
    final detailRows = extra[1] as List<dynamic>;
    final detailMap = <String, List<KrsValidasiDetailItem>>{};
    for (final raw in detailRows) {
      final d = raw as Map<String, dynamic>;
      final kid = d['krs_id'].toString();
      detailMap
          .putIfAbsent(kid, () => [])
          .add(KrsValidasiDetailItem.fromMap(d));
    }

    return rows.map((r) {
      final id = r['id'].toString();
      final mid = r['mahasantri_id'].toString();
      final info = meta[mid];
      final ta = r['tahun_akademik'] is Map<String, dynamic>
          ? r['tahun_akademik'] as Map<String, dynamic>
          : null;
      return KrsValidasiItem(
        id: id,
        mahasantriId: mid,
        mahasantriNama: info?.nama ?? 'Mahasantri',
        nim: info?.nim ?? '-',
        tahunAkademikId: r['tahun_akademik_id']?.toString() ?? '',
        tahunAkademikNama: ta?['nama']?.toString() ?? '-',
        semesterKe: (r['semester_ke'] as num?)?.toInt() ?? 1,
        status: r['status']?.toString() ?? 'diajukan',
        catatanPembimbing: r['catatan_pembimbing']?.toString(),
        diajukanAt: r['diajukan_at']?.toString(),
        disetujuiAt: r['disetujui_at']?.toString(),
        details: detailMap[id] ?? const [],
      );
    }).toList();
  }

  Future<void> validasiKrs({
    required String krsId,
    required String dosenId,
    required bool approve,
    String? catatanPembimbing,
  }) async {
    final cleanNote =
        (catatanPembimbing == null || catatanPembimbing.trim().isEmpty)
            ? null
            : catatanPembimbing.trim();
    await _client.from('krs').update({
      'status': approve ? 'disetujui' : 'ditolak',
      'catatan_pembimbing': cleanNote,
      'disetujui_oleh': dosenId,
      'disetujui_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', krsId);
  }
}
