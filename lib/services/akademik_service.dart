import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/kelas_jadwal_item.dart';
import '../models/khs_models.dart';
import '../models/krs_models.dart';
import '../models/presensi_models.dart';

class AkademikService {
  SupabaseClient get _client => Supabase.instance.client;

  static const String _kelasSelect =
      'id, tahun_akademik_id, mata_kuliah_id, dosen_id, nama_kelas, hari, '
      'jam_mulai, jam_selesai, ruangan, kuota, '
      'mata_kuliah(kode_mk, nama_mk, sks, semester_paket, kitab_rujukan), '
      'profiles(nama_lengkap)';

  Future<TahunAkademikInfo?> fetchActiveTa() async {
    final row = await _client
        .from('tahun_akademik')
        .select('id, nama, semester')
        .eq('is_aktif', true)
        .maybeSingle();
    return row == null ? null : TahunAkademikInfo.fromMap(row);
  }

  Future<AkademikKrsBundle> fetchJadwalAndKrs(String userId) async {
    final ta = await fetchActiveTa();
    if (ta == null) {
      return const AkademikKrsBundle(ta: null, kelasList: [], krs: null);
    }

    final kelasRows = await _client
        .from('kelas_jadwal')
        .select(_kelasSelect)
        .eq('tahun_akademik_id', ta.id);

    final kelasList = kelasRows.map(KelasJadwalItem.fromMap).toList()
      ..sort((a, b) {
        final d = a.hariOrder.compareTo(b.hariOrder);
        return d != 0 ? d : a.jamMulai.compareTo(b.jamMulai);
      });

    final krsRow = await _client
        .from('krs')
        .select('id, semester_ke, status, catatan_pembimbing, krs_detail(id, kelas_id)')
        .eq('mahasantri_id', userId)
        .eq('tahun_akademik_id', ta.id)
        .maybeSingle();

    return AkademikKrsBundle(
      ta: ta,
      kelasList: kelasList,
      krs: krsRow == null ? null : KrsRecord.fromMap(krsRow),
    );
  }

  Future<String> ensureDraftKrs({
    required String userId,
    required String taId,
    required int semesterKe,
  }) async {
    final existing = await _client
        .from('krs')
        .select('id')
        .eq('mahasantri_id', userId)
        .eq('tahun_akademik_id', taId)
        .maybeSingle();
    if (existing != null) return existing['id'].toString();

    final created = await _client
        .from('krs')
        .insert({
          'mahasantri_id': userId,
          'tahun_akademik_id': taId,
          'semester_ke': semesterKe,
          'status': 'draft',
        })
        .select('id')
        .single();
    return created['id'].toString();
  }

  Future<void> addKelasToKrs(String krsId, String kelasId) async {
    await _client.from('krs_detail').insert({'krs_id': krsId, 'kelas_id': kelasId});
  }

  Future<void> removeKelasFromKrs(String krsDetailId) async {
    await _client.from('krs_detail').delete().eq('id', krsDetailId);
  }

  Future<void> submitKrs(String krsId) async {
    await _client.from('krs').update({
      'status': 'diajukan',
      'diajukan_at': DateTime.now().toUtc().toIso8601String(),
      'disetujui_oleh': null,
      'disetujui_at': null,
    }).eq('id', krsId);
  }

  Future<List<PresensiKelasItem>> fetchPresensiData(String userId) async {
    final ta = await fetchActiveTa();
    if (ta == null) return const [];

    final krsRow = await _client
        .from('krs')
        .select('id, krs_detail(kelas_jadwal($_kelasSelect))')
        .eq('mahasantri_id', userId)
        .eq('tahun_akademik_id', ta.id)
        .eq('status', 'disetujui')
        .maybeSingle();

    if (krsRow == null) return const [];
    final rawDetails = krsRow['krs_detail'] is List ? krsRow['krs_detail'] as List : const [];
    final kelasList = <KelasJadwalItem>[];
    for (final d in rawDetails) {
      if (d is Map<String, dynamic> && d['kelas_jadwal'] is Map<String, dynamic>) {
        kelasList.add(KelasJadwalItem.fromMap(d['kelas_jadwal'] as Map<String, dynamic>));
      }
    }
    if (kelasList.isEmpty) return const [];

    final kelasIds = kelasList.map((k) => k.id).toList();
    final pertemuanRows = await _client
        .from('pertemuan_presensi')
        .select('id, kelas_id, pertemuan_ke, tanggal, materi')
        .inFilter('kelas_id', kelasIds)
        .order('pertemuan_ke', ascending: true);

    final pertemuanIds = pertemuanRows.map((p) => p['id'].toString()).toList();
    final detailMap = <String, Map<String, dynamic>>{};
    if (pertemuanIds.isNotEmpty) {
      final presRows = await _client
          .from('presensi_detail')
          .select('pertemuan_id, status, keterangan')
          .eq('mahasantri_id', userId)
          .inFilter('pertemuan_id', pertemuanIds);
      for (final r in presRows) {
        detailMap[r['pertemuan_id'].toString()] = r;
      }
    }

    final result = <PresensiKelasItem>[];
    for (final k in kelasList) {
      final list = pertemuanRows
          .where((p) => p['kelas_id'].toString() == k.id)
          .map((p) {
        final id = p['id'].toString();
        final det = detailMap[id];
        final pKe = p['pertemuan_ke'];
        return PertemuanPresensiItem(
          id: id,
          pertemuanKe: pKe is int ? pKe : int.tryParse(pKe?.toString() ?? '') ?? 0,
          tanggal: p['tanggal']?.toString() ?? '',
          materi: p['materi']?.toString(),
          status: det?['status']?.toString(),
          keterangan: det?['keterangan']?.toString(),
        );
      }).toList();
      result.add(PresensiKelasItem(kelas: k, pertemuan: list));
    }
    return result;
  }

  Future<({List<KhsRekapItem> rekap, List<KhsDetailItem> details})> fetchKhsData(String userId) async {
    final rekapRows = await _client
        .from('v_khs_rekap')
        .select('tahun_akademik_id, tahun_akademik, semester_ke, total_sks, total_mutu, ips')
        .eq('mahasantri_id', userId)
        .order('semester_ke', ascending: false);
    final detailRows = await _client
        .from('v_khs_detail')
        .select('tahun_akademik_id, semester_ke, kode_mk, nama_mk, sks, nilai_kehadiran, nilai_tugas, nilai_uts, nilai_uas, nilai_akhir, nilai_huruf, bobot, mutu')
        .eq('mahasantri_id', userId)
        .order('kode_mk', ascending: true);
    return (
      rekap: rekapRows.map(KhsRekapItem.fromMap).toList(),
      details: detailRows.map(KhsDetailItem.fromMap).toList(),
    );
  }

  Future<({TranskripIpkItem? ipk, List<KhsDetailItem> items})> fetchTranskripData(String userId) async {
    final ipkRow = await _client
        .from('v_transkrip_ipk')
        .select('jumlah_mk, total_sks_tempuh, total_sks_lulus, total_mutu, ipk')
        .eq('mahasantri_id', userId)
        .maybeSingle();
    final rows = await _client
        .from('v_transkrip_terbaik')
        .select('semester_ke, kode_mk, nama_mk, sks, nilai_akhir, nilai_huruf, bobot, mutu')
        .eq('mahasantri_id', userId)
        .order('semester_ke', ascending: true)
        .order('kode_mk', ascending: true);
    return (
      ipk: ipkRow == null ? null : TranskripIpkItem.fromMap(ipkRow),
      items: rows.map(KhsDetailItem.fromMap).toList(),
    );
  }
}
