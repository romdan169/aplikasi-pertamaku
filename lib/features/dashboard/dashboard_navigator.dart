import 'package:flutter/material.dart';
import '../../models/user_profile.dart';
import '../akademik/jadwal_page.dart';
import '../akademik/khs_page.dart';
import '../akademik/krs_page.dart';
import '../akademik/presensi_page.dart';
import '../akademik/transkrip_page.dart';
import 'role_menu_config.dart';

bool handleAkademikNavigation(
  BuildContext context,
  UserProfile profile,
  RoleMenuItem item, {
  VoidCallback? onReturn,
}) {
  Widget? page;
  switch (item.id) {
    case 'jadwal':
      page = JadwalPage(profile: profile);
    case 'krs':
      page = KrsPage(profile: profile);
    case 'presensi':
      page = PresensiPage(profile: profile);
    case 'khs':
      page = KhsPage(profile: profile);
    case 'transkrip':
      page = TranskripPage(profile: profile);
    default:
      return false;
  }

  Navigator.of(context)
      .push<void>(MaterialPageRoute<void>(builder: (_) => page!))
      .then((_) {
    if (context.mounted) onReturn?.call();
  });
  return true;
}
