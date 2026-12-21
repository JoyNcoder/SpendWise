import 'package:flutter/material.dart';

import '../data/expense_repository.dart' show CategoryTotal;
import '../theme/category_colors.dart';

const double kBlockHeight = 130;
const double _gap = 3;
const double _minWidth = 8;
/// Where the fade-out starts, as a share of the block's height.
/// 0.55 = solid color for the top 55%, then it fades to nothing.
const double kFadeStart = 0.1;

/// One rounded segment per category, biggest first, width = share of spend.
/// Tapping a segment only selects it. It does not open the popup.
class CategoryBlock extends StatelessWidget {
  const CategoryBlock({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
    required this.percentLabel,
  });

  final List<CategoryTotal> items;
  final String? selected;
  final ValueChanged<String> onSelect;
  final String Function(CategoryTotal) percentLabel;

  /// Proportional widths, but never below [_minWidth]. Segments that would
  /// be too thin get the minimum, and the others share what is left.
  static List<double> _widths(List<int> amounts, double available) {
    final n = amounts.length;
    final locked = List<bool>.filled(n, false);
    final w = List<double>.filled(n, 0);
    while (true) {
      var lockedSpace = 0.0;
      var freeAmount = 0;
      for (var i = 0; i < n; i++) {
        if (locked[i]) {
          lockedSpace += _minWidth;
        } else {
          freeAmount += amounts[i];
        }
      }
      if (freeAmount == 0) break;
      final freeSpace = available - lockedSpace;
      var changed = false;
      for (var i = 0; i < n; i++) {
        if (locked[i]) continue;
        w[i] = freeSpace * amounts[i] / freeAmount;
        if (w[i] < _minWidth) {
          locked[i] = true;
          changed = true;
        }
      }
      if (!changed) break;
    }
    for (var i = 0; i < n; i++) {
      if (locked[i]) w[i] = _minWidth;
    }
    return w;
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      // No spend at all: one faint strip, so the card has something behind it.
      return ExcludeSemantics(
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black, Colors.black, Colors.transparent],
            stops: [0, kFadeStart, 1],
          ).createShader(rect),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final available = c.maxWidth - _gap * (items.length - 1);
        final widths = _widths([for (final i in items) i.total], available);
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black, Colors.black, Colors.transparent],
            stops: [0, kFadeStart, 1],
          ).createShader(rect),
          child: ClipRect(
            clipper: _NoBottomSpill(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  SizedBox(
                    width: widths[i],
                    child: _Segment(
                      item: items[i],
                      dimmed: selected != null && selected != items[i].category,
                      isSelected: selected == items[i].category,
                      label: percentLabel(items[i]),
                      onTap: () => onSelect(items[i].category),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.item,
    required this.dimmed,
    required this.isSelected,
    required this.label,
    required this.onTap,
  });

  final CategoryTotal item;
  final bool dimmed;
  final bool isSelected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(item.category);
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${item.category}, $label. Select.',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: dimmed ? 0.5 : 1.0,
          duration: const Duration(milliseconds: 150),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
              // Soft neon glow on the selected segment only.
              boxShadow: isSelected
                  ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 12,
                ),
              ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Clips the glow on the sides and the bottom. It can only spill upward
/// and onto the neighbouring bars.
class _NoBottomSpill extends CustomClipper<Rect> {
  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -24, size.width, size.height);

  @override
  bool shouldReclip(_NoBottomSpill old) => false;
}