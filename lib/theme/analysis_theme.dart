import 'package:flutter/material.dart';

/// Midnight Neon. Used only on the Analysis screen and its popup.
class AnalysisColors {
  static const bgTop = Color(0xFF0B0F1A);
  static const bgBottom = Color(0xFF141C33);

  static const text = Color(0xFFE8EEF9);
  static const textMuted = Color(0xFF9AA7C0);
  static const textSoft = Color(0xFFBCC6DB); // muted text that sits on the glass card
  static const accent = Color(0xFF3DF5E0);

  // Smoked glass card
  static const glassFill = Color(0x14FFFFFF); // white 8%
  static const glassSmoked = Color(0xA60B0F1A); // navy 65%, for the card over the block
  static const glassSolid = Color(0xEB121A2E); // 92% opaque, used if blur is off
  static const glassBorder = Color(0x33FFFFFF); // white 20%
  static const glassSelected = Color(0x29FFFFFF); // white 16%

  // Bottom sheet (opaque, no blur)
  static const sheet = Color(0xFF222F50);
  static const divider = Color(0x33FFFFFF);
}