import 'package:flutter/material.dart';

/// Banknote colors from the handoff table. [bg] is the tinted background,
/// [accent] is the border (and, in 5b, the bottom strip).
class NoteStyle {
  const NoteStyle(this.bg, this.accent);
  final Color bg;
  final Color accent;
}

const Map<int, NoteStyle> kNoteStyles = {
  1000: NoteStyle(Color(0xFFE9E0F2), Color(0xFF6B4A9B)),
  500: NoteStyle(Color(0xFFDDEBE3), Color(0xFF2F7A55)),
  200: NoteStyle(Color(0xFFFBF0BF), Color(0xFFC79A00)),
  100: NoteStyle(Color(0xFFDCE7F3), Color(0xFF2E6DA4)),
  50: NoteStyle(Color(0xFFF8DFCF), Color(0xFFD2663A)),
  20: NoteStyle(Color(0xFFE3F1C6), Color(0xFF6EA01E)),
  10: NoteStyle(Color(0xFFF9DDEE), Color(0xFFC8268C)),
  5: NoteStyle(Color(0xFFE8DFF7), Color(0xFF7C5CC4)),
  2: NoteStyle(Color(0xFFF7E8DA), Color(0xFFD4A27F)),
  1: NoteStyle(Color(0xFFE6E8E9), Color(0xFF858D91)),
};