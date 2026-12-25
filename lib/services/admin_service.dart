import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/admin_models.dart';
import '../models/dosen_models.dart';

class AdminService {
  SupabaseClient get _client => Supabase.instance.client;

  String? _nullIfEmpty(String? s) {
    if (s == null) return null;
    final t = s.trim();
    return t.isEmpty ? null : t;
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

  Future<List<TakhassusItem>> fetchTakhassus() => _guard('takhassus', () async {
        final rows = await _client
            .from('takhassus')
            .select('id, kode, nama')
            .order('nama', ascending: true);
        return rows.map(TakhassusItem.fromMap).toList();
      });

  Future<List<TahunAkademikItem>> fetchTahunAkademik() =>
      _guard('tahun_akademik', () async {
        final rows = await _client
            .from('tahun_akademik')
            .select('id, kode, nama, semester, tahun_mulai, is_aktif')
            .order('tahun_mulai', ascending: false);
        final list = rows.map(TahunAkademikItem.fromMap).toList();
        list.sort((a, b) {
          if (a.isAktif != b.isAktif) return a.isAktif ? -1 : 1;
          final t = b.tahunMulai.compareTo(a.tahunMulai);
          return t != 0 ? t : b.semester.compareTo(a.semester);
        });
        return list;
      });

  Future<List<DosenOption>> fetchDosenOptions() async {
    final results = await Future.wait<List>>([
      _guard(
        'profiles_dosen',
        () async => await _client
            .from('profiles')
            .select('id, nama_lengkap')
            .eq('role', 'dosen')
            .order('nama_lengkap', ascending: true),
      ),
      _guard(
        'dosen_profiles',
        () async => await _client
            .from('dosen_profiles')
            .select('id, nidn, gelar_depan, gelar_belakang'),
      ),
    ]);
    final dpMap = <String, Map<String, dynamic>>{
      for (final r in results[1]) r['id'].toString(): r,
    };
    return results[0].map((r) {
      final id = r['id'].toString();
      final dp = dpMap[id];
      return DosenOption(
        id: id,
        namaLengkap: r['nama_lengkap']?.toString() ?? 'Dosen',
        nidn: dp?['nidn']?.toString(),
        gelarDepan: dp?['gelar_depan']?.toString(),
        gelarBelakang: dp?['gelar_belakang']?.toString(),
      );
    }).toList();
  }

  Future<List<AdminUserItem>> fetchAllUsers() async {
    final results = await Future.wait<List>>([
      _guard(
        'profiles',
        () async => await _client
            .from('profiles')
            .select(
              'id, nama_lengkap, email, role, no_hp, jenis_kelamin, '
              'tempat_lahir, tanggal_lahir, alamat, foto_url, is_active',
            )
            .order('nama_lengkap', ascending: true),
      ),
      _guard(
        'mahasantri_profiles',
        () async => await _client.from('mahasantri_profiles').select(
              'id, nim, takhassus_id, angkatan, semester_aktif, status, '
              'dosen_wali_id, nama_wali, no_hp_wali',
            ),
      ),
      _guard(
        'dosen_profiles',
        () async => await _client.from('dosen_profiles').select(
              'id, nidn, gelar_depan, gelar_belakang, jabatan_akademik, '
              'bidang_keahlian, takhassus_id',
            ),
      ),
      _guard(
        'takhassus_map',
        () async => await _client.from('takhassus').select('id, nama'),
      ),
    ]);

    final mMap = <String, Map<String, dynamic>>{
      for (final r in results[1]) r['id'].toString(): r,
    };
    final dMap = <String, Map<String, dynamic>>{
      for (final r in results[2]) r['id'].toString(): r,
    };
    final tkMap = <String, String>{
      for (final r in results[3])
        r['id'].toString(): r['nama']?.toString() ?? '-',
    };

    return results[0].map((r) {
      final id = r['id'].toString();
      final mp = mMap[id];
      final dp = dMap[id];
      final mTkId = mp?['takhassus_id']?.toString();
      final dTkId = dp?['takhassus_id']?.toString();
      return AdminUserItem(
        id: id,
        namaLengkap: r['nama_lengkap']?.toString() ?? 'Pengguna',
        email: r['email']?.toString(),
        role: r['role']?.toString() ?? 'mahasantri',
        isActive: r['is_active'] != false,
        noHp: r['no_hp']?.toString(),
        jenisKelamin: r['jenis_kelamin']?.toString(),
        tempatLahir: r['tempat_lahir']?.toString(),
        tanggalLahir: r['tanggal_lahir']?.toString(),
        alamat: r['alamat']?.toString(),
        fotoUrl: r['foto_url']?.toString(),
        hasMahasantriProfile: mp != null,
        nim: mp?['nim']?.toString(),
        mahasantriTakhassusId: mTkId,
        mahasantriTakhassusNama: mTkId != null ? tkMap[mTkId] : null,
        angkatan: (mp?['angkatan'] as num?)?.toInt(),
        semesterAktif: (mp?['semester_aktif'] as num?)?.toInt(),
        statusMahasantri: mp?['status']?.toString(),
        dosenWaliId: mp?['dosen_wali_id']?.toString(),
        namaWali: mp?['nama_wali']?.toString(),
        noHpWali: mp?['no_hp_wali']?.toString(),
        hasDosenProfile: dp != null,
        nidn: dp?['nidn']?.toString(),
        gelarDepan: dp?['gelar_depan']?.toString(),
        gelarBelakang: dp?['gelar_belakang']?.toString(),
        jabatanAkademik: dp?['jabatan_akademik']?.toString(),
        bidangKeahlian: dp?['bidang_keahlian']?.toString(),
        dosenTakhassusId: dTkId,
        dosenTakhassusNama: dTkId != null ? tkMap[dTkId] : null,
      );
    }).toList();
  }

  Future<void> saveUserProfile({
    required String userId,
    required String namaLengkap,
    required String role,
    required bool isActive,
    String? noHp,
    String? jenisKelamin,
    String? tempatLahir,
    String? tanggalLahir,
    String? alamat,
    bool saveMahasantri = false,
    String? nim,
    String? mahasantriTakhassusId,
    int? angkatan,
    int? semesterAktif,
    String? statusMahasantri,
    String? dosenWaliId,
    String? namaWali,
    String? noHpWali,
    bool saveDosen = false,
    String? nidn,
    String? gelarDepan,
    String? gelarBelakang,
    String? jabatanAkademik,
    String? bidangKeahlian,
    String? dosenTakhassusId,
  }) async {
    await _client.from('profiles').update({
      'nama_lengkap': namaLengkap.trim(),
      'role': role,
      'is_active': isActive,
      'no_hp': _nullIfEmpty(noHp),
      'jenis_kelamin': _nullIfEmpty(jenisKelamin),
      'tempat_lahir': _nullIfEmpty(tempatLahir),
      'tanggal_lahir': _nullIfEmpty(tanggalLahir),
      'alamat': _nullIfEmpty(alamat),
    }).eq('id', userId);

    if (role == 'mahasantri' && saveMahasantri) {
      await _client.from('mahasantri_profiles').upsert(
        {
          'id': userId,
          'nim': nim!.trim(),
          'takhassus_id': mahasantriTakhassusId,
          'angkatan': angkatan,
          'semester_aktif': semesterAktif,
          'status': statusMahasantri ?? 'aktif',
          'dosen_wali_id': _nullIfEmpty(dosenWaliId),
          'nama_wali': _nullIfEmpty(namaWali),
          'no_hp_wali': _nullIfEmpty(noHpWali),
        },
        onConflict: 'id',
      );
    }

    if (role == 'dosen' && saveDosen) {
      await _client.from('dosen_profiles').upsert(
        {
          'id': userId,
          'nidn': _nullIfEmpty(nidn),
          'gelar_depan': _nullIfEmpty(gelarDepan),
          'gelar_belakang': _nullIfEmpty(gelarBelakang),
          'jabatan_akademik': _nullIfEmpty(jabatanAkademik),
          'bidang_keahlian': _nullIfEmpty(bidangKeahlian),
          'takhassus_id': _nullIfEmpty(dosenTakhassusId),
        },
        onConflict: 'id',
      );
    }
  }

  Future<List<MataKuliahItem>> fetchMataKuliah() =>
      _guard('mata_kuliah', () async {
        final rows = await _client
            .from('mata_kuliah')
            .select(
              'id, takhassus_id, kode_mk, nama_mk, sks, semester_paket, '
              'is_wajib, kitab_rujukan, deskripsi, takhassus(nama)',
            )
            .order('semester_paket', ascending: true)
            .order('kode_mk', ascending: true);
        return rows.map(MataKuliahItem.fromMap).toList();
      });

  Future<void> saveMataKuliah({
    String? id,
    required String takhassusId,
    required String kodeMk,
    required String namaMk,
    required int sks,
    required int semesterPaket,
    required bool isWajib,
    String? kitabRujukan,
    String? deskripsi,
  }) async {
    final payload = {
      'takhassus_id': takhassusId,
      'kode_mk': kodeMk.trim().toUpperCase(),
      'nama_mk': namaMk.trim(),
      'sks': sks,
      'semester_paket': semesterPaket,
      'is_wajib': isWajib,
      'kitab_rujukan': _nullIfEmpty(kitabRujukan),
      'deskripsi': _nullIfEmpty(deskripsi),
    };
    if (id == null) {
      await _client.from('mata_kuliah').insert(payload);
    } else {
      await _client.from('mata_kuliah').update(payload).eq('id', id);
    }
  }

  Future<void> deleteMataKuliah(String id) async {
    await _client.from('mata_kuliah').delete().eq('id', id);
  }

  Future<List<KelasJadwalAdminItem>> fetchKelasJadwal() async {
    final rows = await _guard(
      'kelas_jadwal',
      () async => await _client.from('kelas_jadwal').select(
            'id, tahun_akademik_id, mata_kuliah_id, dosen_id, nama_kelas, '
            'hari, jam_mulai, jam_selesai, ruangan, kuota, '
            'mata_kuliah(kode_mk, nama_mk, sks), tahun_akademik(nama)',
          ),
    );
    final dosenIds = rows
        .map((r) => r['dosen_id']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    final kelasIds = rows.map((r) => r['id'].toString()).toList();

    final dosenNames = <String, String>{};
    final pesertaCount = <String, int>{};

    if (dosenIds.isNotEmpty) {
      final dRows = await _guard(
        'profiles_kelas',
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
    if (kelasIds.isNotEmpty) {
      final kRows = await _guard(
        'krs_detail',
        () async => await _client
            .from('krs_detail')
            .select('kelas_id, krs!inner(status)')
            .inFilter('kelas_id', kelasIds)
            .eq('krs.status', 'disetujui'),
      );
      for (final r in kRows) {
        final kid = r['kelas_id'].toString();
        pesertaCount[kid] = (pesertaCount[kid] ?? 0) + 1;
      }
    }

    final list = rows.map((r) {
      final kid = r['id'].toString();
      return KelasJadwalAdminItem.fromMap(
        r,
        dosenNames: dosenNames,
        jumlahPeserta: pesertaCount[kid] ?? 0,
      );
    }).toList();

    list.sort((a, b) {
      final h = hariOrder(a.hari).compareTo(hariOrder(b.hari));
      if (h != 0) return h;
      final j = a.jamMulai.compareTo(b.jamMulai);
      return j != 0 ? j : a.namaMk.compareTo(b.namaMk);
    });
    return list;
  }

  Future<void> saveKelasJadwal({
    String? id,
    required String tahunAkademikId,
    required String mataKuliahId,
    required String? dosenId,
    required String namaKelas,
    required String hari,
    required String jamMulai,
    required String jamSelesai,
    required int kuota,
    String? ruangan,
  }) async {
    final payload = {
      'tahun_akademik_id': tahunAkademikId,
      'mata_kuliah_id': mataKuliahId,
      'dosen_id': _nullIfEmpty(dosenId),
      'nama_kelas': namaKelas.trim().toUpperCase(),
      'hari': hari,
      'jam_mulai': jamMulai,
      'jam_selesai': jamSelesai,
      'ruangan': _nullIfEmpty(ruangan),
      'kuota': kuota,
    };
    if (id == null) {
      await _client.from('kelas_jadwal').insert(payload);
    } else {
      await _client.from('kelas_jadwal').update(payload).eq('id', id);
    }
  }

  Future<void> deleteKelasJadwal(String id) async {
    await _client.from('kelas_jadwal').delete().eq('id', id);
  }
}
