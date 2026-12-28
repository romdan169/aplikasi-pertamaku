import 'package:supabase_flutter/supabase_flutter.dart';

int _asInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

class PaketSemesterPreview {
  const PaketSemesterPreview({
    required this.totalMahasantri,
    required this.sudahAktif,
    required this.totalKelas,
    required this.totalMk,
    required this.totalSks,
    required this.mkGanda,
  });

  final int totalMahasantri;
  final int sudahAktif;
  final int totalKelas;
  final int totalMk;
  final int totalSks;
  final int mkGanda;

  factory PaketSemesterPreview.fromMap(Map<String, dynamic> map) {
    return PaketSemesterPreview(
      totalMahasantri: _asInt(map['total_mahasantri']),
      sudahAktif: _asInt(map['sudah_aktif']),
      totalKelas: _asInt(map['total_kelas']),
      totalMk: _asInt(map['total_mk']),
      totalSks: _asInt(map['total_sks']),
      mkGanda: _asInt(map['mk_ganda']),
    );
  }
}

class PaketSemesterResult {
  const PaketSemesterResult({
    required this.tahunAkademikId,
    required this.semester,
    required this.totalMahasantri,
    required this.totalKelas,
    required this.krsBaru,
    required this.krsDiaktifkan,
    required this.detailBaru,
  });

  final String tahunAkademikId;
  final int semester;
  final int totalMahasantri;
  final int totalKelas;
  final int krsBaru;
  final int krsDiaktifkan;
  final int detailBaru;

  factory PaketSemesterResult.fromMap(Map<String, dynamic> map) {
    return PaketSemesterResult(
      tahunAkademikId: map['tahun_akademik_id']?.toString() ?? '',
      semester: _asInt(map['semester']),
      totalMahasantri: _asInt(map['total_mahasantri']),
      totalKelas: _asInt(map['total_kelas']),
      krsBaru: _asInt(map['krs_baru']),
      krsDiaktifkan: _asInt(map['krs_diaktifkan']),
      detailBaru: _asInt(map['detail_baru']),
    );
  }
}

class PaketSemesterService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<PaketSemesterPreview> preview({
    required String taId,
    required int semester,
  }) async {
    final res = await _client.rpc(
      'preview_paket_semester',
      params: {
        'p_tahun_akademik_id': taId,
        'p_semester': semester,
      },
    );
    if (res is Map) {
      return PaketSemesterPreview.fromMap(Map<String, dynamic>.from(res));
    }
    throw Exception('Respons preview paket tidak valid.');
  }

  Future<PaketSemesterResult> terapkan({
    required String taId,
    required int semester,
  }) async {
    final res = await _client.rpc(
      'terapkan_paket_semester',
      params: {
        'p_tahun_akademik_id': taId,
        'p_semester': semester,
      },
    );
    if (res is Map) {
      return PaketSemesterResult.fromMap(Map<String, dynamic>.from(res));
    }
    throw Exception('Respons penerapan paket tidak valid.');
  }
}
