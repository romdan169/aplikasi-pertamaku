import 'kelas_jadwal_item.dart';

class TahunAkademikInfo {
  const TahunAkademikInfo({
    required this.id,
    required this.nama,
    required this.semester,
  });

  final String id;
  final String nama;
  final String semester;

  factory TahunAkademikInfo.fromMap(Map<String, dynamic> map) => TahunAkademikInfo(
        id: map['id']?.toString() ?? '',
        nama: map['nama']?.toString() ?? '-',
        semester: map['semester']?.toString() ?? '',
      );
}

class KrsDetailItem {
  const KrsDetailItem({required this.id, required this.kelasId});

  final String id;
  final String kelasId;

  factory KrsDetailItem.fromMap(Map<String, dynamic> map) => KrsDetailItem(
        id: map['id']?.toString() ?? '',
        kelasId: map['kelas_id']?.toString() ?? '',
      );
}

class KrsRecord {
  const KrsRecord({
    required this.id,
    required this.semesterKe,
    required this.status,
    required this.details,
    this.catatanPembimbing,
  });

  final String id;
  final int semesterKe;
  final String status;
  final List<KrsDetailItem> details;
  final String? catatanPembimbing;

  bool get canEdit => status == 'draft' || status == 'ditolak';

  factory KrsRecord.fromMap(Map<String, dynamic> map) {
    final rawDetails = map['krs_detail'] is List ? map['krs_detail'] as List : const [];
    final sem = map['semester_ke'];
    return KrsRecord(
      id: map['id']?.toString() ?? '',
      semesterKe: sem is int ? sem : int.tryParse(sem?.toString() ?? '') ?? 1,
      status: map['status']?.toString() ?? 'draft',
      catatanPembimbing: map['catatan_pembimbing']?.toString(),
      details: rawDetails
          .whereType<Map<String, dynamic>>()
          .map(KrsDetailItem.fromMap)
          .toList(),
    );
  }
}

class AkademikKrsBundle {
  const AkademikKrsBundle({
    required this.ta,
    required this.kelasList,
    required this.krs,
  });

  final TahunAkademikInfo? ta;
  final List<KelasJadwalItem> kelasList;
  final KrsRecord? krs;
}
