import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class MahadAlyEmblem extends StatelessWidget {
  const MahadAlyEmblem({
    super.key,
    this.size = 56,
    this.padding,
    this.showShadow = true,
    this.borderColor,
  });

  final double size;
  final double? padding;
  final bool showShadow;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final innerPadding = padding ?? (size * 0.12);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.5)
            : null,
        boxShadow: showShadow
            ? const [
                BoxShadow(
                  color: Color(0x24071F31),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: Padding(
          padding: EdgeInsets.all(innerPadding),
          child: Image.asset(
            'assets/images/logo_mahad_aly.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_, __, ___) => Icon(
              Icons.school_rounded,
              size: size * 0.5,
              color: AppColors.oceanPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
