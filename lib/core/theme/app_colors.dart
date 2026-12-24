import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Gradasi biru-indigo (layar Login)
  static const Color indigoDark = Color(0xFF1F3585);
  static const Color indigoLight = Color(0xFF475DC4);

  // Gradasi ungu-violet (layar Dashboard)
  static const Color violetDark = Color(0xFF5A38AD);
  static const Color violetLight = Color(0xFF8C69CC);

  // Tombol aksi utama (emerald-teal)
  static const Color tealPrimary = Color(0xFF00897B);
  static const Color tealDark = Color(0xFF00695C);

  // Latar & permukaan
  static const Color background = Color(0xFFF4F5FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDCE1F0);
  static const Color textPrimary = Color(0xFF1D243B);
  static const Color textSecondary = Color(0xFF64708C);

  // Aksen pastel untuk ikon menu & badge peran
  static const Color softBlueBg = Color(0xFFE6EEFF);
  static const Color softBlueIcon = Color(0xFF2850B8);
  static const Color softTealBg = Color(0xFFE0F4F1);
  static const Color softTealIcon = Color(0xFF00796B);
  static const Color softVioletBg = Color(0xFFEEE9FD);
  static const Color softVioletIcon = Color(0xFF5E3DB3);
  static const Color softAmberBg = Color(0xFFFFF4E0);
  static const Color softAmberIcon = Color(0xFFB4690E);
  static const Color softRoseBg = Color(0xFFFDECEC);
  static const Color softRoseIcon = Color(0xFFC62828);

  static const LinearGradient loginGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigoDark, indigoLight],
  );

  static const LinearGradient dashboardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [violetDark, violetLight],
  );
}
