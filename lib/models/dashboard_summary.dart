import 'pengumuman_item.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.tahunAkademikNama,
    required this.highlightLabel,
    required this.highlightValue,
    required this.highlightSubtitle,
    required this.pengumuman,
  });

  final String tahunAkademikNama;
  final String highlightLabel;
  final String highlightValue;
  final String highlightSubtitle;
  final List<PengumumanItem> pengumuman;
}
