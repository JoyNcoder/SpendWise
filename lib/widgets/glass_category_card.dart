import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../data/expense_repository.dart' show CategoryTotal;
import '../theme/analysis_theme.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'frame_grid.dart' show PressScale;

/// Blur is costly on mid-range phones. If the card stutters while scrolling
/// on the Narzo 50, set this to false (plain 92% opaque fill, no blur).
const bool kGlassBlur = true;

TextStyle _inter({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color color = AnalysisColors.text,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.2,
    );

TextStyle _serif(double size, {Color color = AnalysisColors.text}) =>
    AppTheme.serif(size, color: color).copyWith(height: 1.0);

class GlassCategoryCard extends StatefulWidget {
  const GlassCategoryCard({
    super.key,
    required this.items,
    required this.selected,
    required this.onRowTap,
    required this.emojiFor,
    required this.percentLabel,
  });

  final List<CategoryTotal> items;
  final String? selected;

  /// Called when a row is tapped. The screen selects it and opens the popup.
  final ValueChanged<String> onRowTap;
  final String Function(String name) emojiFor;
  final String Function(CategoryTotal) percentLabel;

  @override
  State<GlassCategoryCard> createState() => _GlassCategoryCardState();
}

class _GlassCategoryCardState extends State<GlassCategoryCard> {
  final Map<String, GlobalKey> _keys = {};

  GlobalKey _keyFor(String name) => _keys.putIfAbsent(name, GlobalKey.new);

  @override
  void didUpdateWidget(GlassCategoryCard old) {
    super.didUpdateWidget(old);
    // A segment was tapped: scroll its row into view if it is off screen.
    if (widget.selected != null && widget.selected != old.selected) {
      final ctx = _keys[widget.selected]?.currentContext;
      if (ctx == null) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!ctx.mounted) return;
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in widget.items)
          KeyedSubtree(
            key: _keyFor(item.category),
            child: _Row(
              emoji: widget.emojiFor(item.category),
              item: item,
              percent: widget.percentLabel(item),
              selected: widget.selected == item.category,
              onTap: () => widget.onRowTap(item.category),
            ),
          ),
      ],
    );

    final card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: kGlassBlur
            ? AnalysisColors.glassSmoked
            : AnalysisColors.glassSolid,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AnalysisColors.glassBorder, width: 1),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: rows,
      ),
    );

    if (!kGlassBlur) return card;
    // Blur on this card only.
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: card,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.emoji,
    required this.item,
    required this.percent,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final CategoryTotal item;
  final String percent;
  final bool selected;
  final VoidCallback onTap;

  String get _spokenPercent => percent == '<1%'
      ? 'less than 1 percent'
      : '${percent.replaceAll('%', '')} percent';

  @override
  Widget build(BuildContext context) {
    final amount = 'Tk ${formatTaka(item.total)}';
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(15));

    return PressScale(
      child: Semantics(
        button: true,
        selected: selected,
        label: '${item.category}, $_spokenPercent, $amount'
            '${selected ? ', selected' : ''}. '
            'Opens the ${item.category} expenses list.',
        excludeSemantics: true,
        child: Material(
          color: selected ? AnalysisColors.glassSelected : Colors.transparent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 26,
                      child: Text(
                        emoji,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 24, height: 1.0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: item.category,
                              style: _inter(
                                  size: 15, weight: FontWeight.w500),
                            ),
                            const WidgetSpan(child: SizedBox(width: 4)),
                            TextSpan(
                              text: percent,
                              style: _inter(
                                  size: 13,
                                  color: AnalysisColors.textSoft),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(amount, style: _serif(17)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}