import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Palet utama baru: Biru Laut & Emas Hangat
  static const Color oceanDeep = Color(0xFF0A334E);
  static const Color oceanPrimary = Color(0xFF0E4A6F);
  static const Color oceanMid = Color(0xFF15608A);
  static const Color oceanLight = Color(0xFF1D74A1);

  static const Color goldAccent = Color(0xFFF4C542);
  static const Color goldDark = Color(0xFFD9A31E);
  static const Color goldSoftBg = Color(0xFFFFF5D8);
  static const Color goldSoftText = Color(0xFF8C6200);

  static const Color iceBlueBg = Color(0xFFEAF3FA);
  static const Color iceBlueIcon = Color(0xFF135B85);
  static const Color surfaceSubtle = Color(0xFFF2F6FA);

  // Alias kompatibilitas untuk seluruh halaman yang sudah ada
  static const Color indigoDark = oceanDeep;
  static const Color indigoLight = oceanMid;
  static const Color violetDark = oceanPrimary;
  static const Color violetLight = oceanLight;

  // Tombol aksi utama (ocean-teal senada dengan header)
  static const Color tealPrimary = Color(0xFF0F6B7A);
  static const Color tealDark = Color(0xFF0B4F5C);

  // Latar & permukaan
  static const Color background = Color(0xFFF4F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDCE5EE);
  static const Color textPrimary = Color(0xFF142638);
  static const Color textSecondary = Color(0xFF5E7185);

  // Aksen pastel ikon menu & badge status
  static const Color softBlueBg = iceBlueBg;
  static const Color softBlueIcon = iceBlueIcon;
  static const Color softTealBg = Color(0xFFE1F4EF);
  static const Color softTealIcon = Color(0xFF0D7667);
  static const Color softVioletBg = Color(0xFFE8F0F8);
  static const Color softVioletIcon = Color(0xFF124D74);
  static const Color softAmberBg = goldSoftBg;
  static const Color softAmberIcon = goldSoftText;
  static const Color softRoseBg = Color(0xFFFDECEC);
  static const Color softRoseIcon = Color(0xFFC62828);

  // Gradasi biru laut polos (tanpa siluet masjid maupun pola)
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [oceanDeep, oceanMid],
  );

  static const LinearGradient loginGradient = headerGradient;
  static const LinearGradient dashboardGradient = headerGradient;
}
