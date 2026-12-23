import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme/app_theme.dart';
import '../theme/note_colors.dart';
import 'category_drag.dart';

// STEP 5 + 6: the 5 x 6 frame.
// Columns: 48 | 3 equal (flexible) | 48.  Rows: 48 | 60 | 60 | 60 | 60 | 48.
// Inside (cols 2-4, rows 2-5): the notes. Around them: category icons.
//
// Category slots (from the database slot_index):
//   0-2   top row, left to right
//   3-6   left column, top to bottom
//   7-10  right column, top to bottom (10 = bottom-right)
//   11-13 bottom row, left to right
// Built-ins (0-10) can be dragged to swap places. The bottom row stays put;
// its empty slots show a dashed "+".
// The four corners stay empty.

const double kGap = 8;
const List<double> kRowHeights = [48, 60, 60, 60, 60, 48];
const double kFrameHeight = 48 + 60 * 4 + 48 + kGap * 5; // 376

const List<int> _notes = [1000, 500, 200, 100, 50, 20, 10, 5, 2, 1];

class FrameGrid extends StatelessWidget {
  const FrameGrid({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onCategory,
    required this.onPlus,
    required this.onMove,
    required this.onNote,
    required this.onUndo,
    required this.onTypeIt,
  });

  final List<Category> categories;
  final String? selectedCategory;
  final ValueChanged<String> onCategory;
  final ValueChanged<int> onPlus; // slot index
  final void Function(Category category, int slot) onMove;
  final ValueChanged<int> onNote;
  final VoidCallback onUndo;
  final VoidCallback onTypeIt;

  // Which category slot sits at grid row r, column c (0-based), if any.
  int? _slotAt(int r, int c) {
    if (r == 0 && c >= 1 && c <= 3) return c - 1; // top row
    if (c == 0 && r >= 1 && r <= 4) return 3 + (r - 1); // left column
    if (c == 4 && r >= 1 && r <= 3) return 7 + (r - 1); // right column
    if (c == 4 && r == 4) return 10; // right column, row 5
    if (r == 5 && c >= 1 && c <= 3) return 11 + (c - 1); // bottom row
    return null; // corners
  }

  // 12 inner cells, left to right, top to bottom:
  // 10 notes, then Undo, then Type it.
  Widget _noteCell(int i) {
    if (i < _notes.length) {
      return NoteButton(value: _notes[i], onTap: () => onNote(_notes[i]));
    }
    if (i == 10) {
      return ActionCell(
          label: 'Undo', icon: Icons.undo_rounded, semanticLabel: 'Undo last note', onTap: onUndo);
    }
    return ActionCell(
        label: 'Type it', icon: Icons.keyboard_rounded, semanticLabel: 'Type an amount', onTap: onTypeIt);
  }

  Widget _cell(int r, int c, Map<int, Category> bySlot) {
    final inner = r >= 1 && r <= 4 && c >= 1 && c <= 3;
    if (inner) return _noteCell((r - 1) * 3 + (c - 1));

    final slot = _slotAt(r, c);
    if (slot == null) return const SizedBox.shrink();

    final cat = bySlot[slot];
    final Widget child = cat == null
        ? PlusSlot(onTap: () => onPlus(slot))
        : DraggableCategory(
            category: cat,
            child: CategoryButton(
              category: cat,
              selected: cat.name == selectedCategory,
              onTap: () => onCategory(cat.name),
            ),
          );
    // The bottom row takes no drops.
    if (slot >= 11) {
      return Center(child: SizedBox(width: 48, height: 48, child: child));
    }
    return CategorySlot(index: slot, onMove: onMove, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final bySlot = {for (final c in categories) c.slotIndex: c};
    final rows = <Widget>[];
    for (var r = 0; r < kRowHeights.length; r++) {
      if (r > 0) rows.add(const SizedBox(height: kGap));
      rows.add(SizedBox(
        height: kRowHeights[r],
        child: Row(
          children: [
            SizedBox(width: 48, child: _cell(r, 0, bySlot)),
            const SizedBox(width: kGap),
            for (var c = 1; c <= 3; c++) ...[
              if (c > 1) const SizedBox(width: kGap),
              Expanded(child: _cell(r, c, bySlot)),
            ],
            const SizedBox(width: kGap),
            SizedBox(width: 48, child: _cell(r, 4, bySlot)),
          ],
        ),
      ));
    }
    return SizedBox(
      height: kFrameHeight,
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}


/// A 48 x 48 squircle category icon. Picked: solid accent fill and a 2 dp
/// accent border. Unpicked: card fill and a 1.5 dp border. Emojis keep
/// their own colors.
class CategoryButton extends StatelessWidget {
  const CategoryButton({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(36),
      side: BorderSide(
        color: selected ? AppColors.accent : AppColors.border,
        width: selected ? 2 : 1.5,
      ),
    );
    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        label: '${category.name} category',
        excludeSemantics: true,
        child: Material(
          color: selected ? AppColors.pickedFill : AppColors.card,
          clipBehavior: Clip.antiAlias,
          shape: shape,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: Center(
              child: Text(
                category.emoji,
                textScaler: TextScaler.noScaling,
                style: const TextStyle(fontSize: 24, height: 1.0),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dashed squircle "+" slot for a future user-made category.
class PlusSlot extends StatelessWidget {
  const PlusSlot({super.key, required this.onTap});
  final VoidCallback onTap;

  static final _shape =
  ContinuousRectangleBorder(borderRadius: BorderRadius.circular(36));

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Semantics(
        button: true,
        label: 'Add category',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: _shape,
            child: CustomPaint(
              painter: _DashedShapePainter(
                color: AppColors.textMuted,
                shape: _shape,
              ),
              child: const Center(
                child: Icon(Icons.add, size: 22, color: AppColors.textMuted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small scale-down while a finger is on the button. Uses raw pointer events
/// so it never interferes with the InkWell tap inside.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// A banknote: tinted background, 1.5 px colored border, 5 px strip along
/// the bottom, tiny "TK" label top-left, serif number centered.
class NoteButton extends StatelessWidget {
  const NoteButton({super.key, required this.value, required this.onTap});

  final int value;
  final VoidCallback onTap;

  static const double _stripHeight = 5;

  @override
  Widget build(BuildContext context) {
    final style = kNoteStyles[value]!;
    return PressScale(
      child: Semantics(
        button: true,
        label: 'Add $value taka',
        excludeSemantics: true,
        child: Material(
          color: style.bg,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: style.accent, width: 1.5),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                // Bottom strip
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: _stripHeight,
                  child: ColoredBox(color: style.accent),
                ),
                // Tiny "TK" label, top-left
                const Positioned(
                  left: 6,
                  top: 4,
                  child: Text(
                    'TK',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      height: 1.0,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                // Number, centered above the strip
                Positioned.fill(
                  bottom: _stripHeight,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$value',
                          maxLines: 1,
                          style: AppTheme.serif(22).copyWith(height: 1.0),
                    ),
                  ),
                ),),),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Undo and "Type it": solid key with a darker 4 dp bottom edge,
/// an icon above a white label.
class ActionCell extends StatelessWidget {
  const ActionCell({
    super.key,
    required this.label,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  static const double _edge = 4;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Semantics(
        button: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: Material(
          color: AppColors.keyEdge,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: _edge,
                  child: const ColoredBox(color: AppColors.key),
                ),
                Positioned.fill(
                  bottom: _edge,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 20, color: AppColors.text),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            maxLines: 1,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedShapePainter extends CustomPainter {
  _DashedShapePainter({
    required this.color,
    required this.shape,
    this.strokeWidth = 1.5,
    this.dash = 6,
    this.gap = 4,
  });

  final Color color;
  final ShapeBorder shape;
  final double strokeWidth;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final path = shape.getOuterPath(rect);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + dash, metric.length)),
          paint,
        );
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedShapePainter old) =>
      old.color != color ||
          old.shape != shape ||
          old.strokeWidth != strokeWidth ||
          old.dash != dash ||
          old.gap != gap;
}