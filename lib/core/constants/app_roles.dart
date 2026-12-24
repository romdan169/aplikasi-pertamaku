import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum AppRole {
  admin('admin', 'Admin Akademik', AppColors.softVioletBg, AppColors.softVioletIcon),
  dosen('dosen', 'Dosen', AppColors.softBlueBg, AppColors.softBlueIcon),
  mahasantri('mahasantri', 'Mahasantri', AppColors.softTealBg, AppColors.softTealIcon),
  bendahara('bendahara', 'Bendahara', AppColors.softAmberBg, AppColors.softAmberIcon),
  mudir('mudir', 'Mudir', AppColors.softRoseBg, AppColors.softRoseIcon);

  const AppRole(this.dbValue, this.label, this.badgeBg, this.badgeFg);

  final String dbValue;
  final String label;
  final Color badgeBg;
  final Color badgeFg;

  static AppRole fromDb(String? value) {
    for (final role in AppRole.values) {
      if (role.dbValue == value) return role;
    }
    return AppRole.mahasantri;
  }
}
