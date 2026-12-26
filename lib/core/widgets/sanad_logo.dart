import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class SanadLogo extends StatelessWidget {
  const SanadLogo({
    super.key,
    this.size = 40,
    this.borderRadius = 11,
    this.padding = 0,
    this.backgroundColor = AppColors.surface,
    this.fallbackIconColor = AppColors.violetDark,
  });

  final double size;
  final double borderRadius;
  final double padding;
  final Color backgroundColor;
  final Color fallbackIconColor;

  @override
  Widget build(BuildContext context) {
    final innerRadius = (borderRadius - padding).clamp(0.0, borderRadius);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(innerRadius),
        child: Image.asset(
          'assets/images/logo_sanad.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Center(
            child: Icon(
              Icons.menu_book_rounded,
              size: size * 0.56,
              color: fallbackIconColor,
            ),
          ),
        ),
      ),
    );
  }
}
