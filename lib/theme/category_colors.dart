import 'package:flutter/material.dart';

const Map<String, Color> kCategoryColors = {
  'Food': Color(0xFF3D95F5),
  'Shopping': Color(0xFFF47230),
  'Travel': Color(0xFF00C9A7),
  'Bills': Color(0xFFF2A600),
  'Snacks': Color(0xFFEE7FAC),
  'Fun': Color(0xFF8A73FF),
  'Study': Color(0xFF2FD05A),
  'Health': Color(0xFFFF5C5D),
  'Gifts': Color(0xFFD86BB2),
  'Groceries': Color(0xFFB8844F),
  'Others': Color(0xFF9AA3A8),
};

// For user-made categories later. Same slot, same color, every time.
const List<Color> _fallback = [
  Color(0xFF5FD4F4),
  Color(0xFFC4E538),
  Color(0xFFFF8A65),
  Color(0xFFB388FF),
  Color(0xFF4DD0A1),
  Color(0xFFFFD54F),
];

Color categoryColor(String name, {int? slotIndex}) {
  final known = kCategoryColors[name];
  if (known != null) return known;
  // No slot known: use the name, so the color is still stable.
  final i = slotIndex ?? name.codeUnits.fold<int>(0, (a, b) => a + b);
  return _fallback[i % _fallback.length];
}