import 'package:flutter/material.dart';

class AppColors {
  // Core
  static const background = Color(0xFFD6F0E4);
  static const text = Color(0xFF1E2420);
  static const textMuted = Color(0xFF4F5A53);
  static const border = Color(0xFF0F6B50);
  static const card = Color(0xFFEAF8F1);
  static const accent = Color(0xFF0F6B50);

  // Background gradient (lighter at the top, so the dark green total stands out)
  static const gradientTop = Color(0xFFE6F6EE);
  static const gradientBottom = Color(0xFFC8EDDA);

  // New surfaces (used in later steps)
  static const totalCard = Color(0xFFF1FBF6);
  static const datePill = Color(0xFFBFE3D4);
  static const strip = Color(0xFFBFE3D4);

  // Brief flash on the "Today so far" strip when an expense is saved.
  // A bit darker than [strip] so the pulse is visible. Dark text stays
  // above 4.5:1 on it.
  static const savedFlash = Color(0xFF70DAA9);

  // Picked category name in the hint line
  static const pick = Color(0xFFC2410C);

  // Undo / Type it keys
  static const key = Color(0xFF9AC5E4);
  static const keyEdge = Color(0xFF7E8C97);

  // Picked category fill (lighter)
  static const pickedFill = Color(0xD84AA88B);

  // Disabled Save button
  static const disabledBg = Color(0xFFB9D8C9);
  static const disabledText = Color(0xFF3F4A44);

  // Swipe-to-delete background
  static const danger = Color(0xFFB42318);


  // ---- Calendar ----
  // Heatmap fills, level 1 (lowest) to 4 (highest). Index 0 = level 1.
  static const heatFills = [
    Color(0xFFB5E0CC), // level 1
    Color(0xFF82C8A8), // level 2
    Color(0xFF4DA683), // level 3
    Color(0xFF0F6B50), // level 4 (same as accent)
  ];

  // Text on each fill. Levels 1-3 use dark text, level 4 uses white.
  static const heatText = [
    text,
    text,
    text,
    Colors.white,
  ];

  // Soft border for empty past days (the main border is too strong here).
  static const cellBorder = Color(0xFF7FB69C);

  // Future days: no fill, no border, still readable.
  static const futureText = Color(0xFF58625B);
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: AppColors.card,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Inter',
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
        fontFamily: 'Inter',
      ),
    );
  }

  /// Serif style for numbers and titles.
  static TextStyle serif(double size, {Color color = AppColors.text}) =>
      TextStyle(
        fontFamily: 'Fraunces',
        fontWeight: FontWeight.w600,
        fontSize: size,
        color: color,
      );
}