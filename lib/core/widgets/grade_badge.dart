import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class GradeBadge extends StatelessWidget {
  const GradeBadge({super.key, required this.huruf});

  final String huruf;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _colors(huruf.toUpperCase());
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        huruf,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }

  (Color, Color) _colors(String h) {
    if (h == 'A' || h == 'A-') {
      return (AppColors.softTealBg, AppColors.softTealIcon);
    }
    if (h == 'B+' || h == 'B' || h == 'B-') {
      return (AppColors.softBlueBg, AppColors.softBlueIcon);
    }
    if (h == 'C+' || h == 'C') {
      return (AppColors.softAmberBg, AppColors.softAmberIcon);
    }
    return (AppColors.softRoseBg, AppColors.softRoseIcon);
  }
}
