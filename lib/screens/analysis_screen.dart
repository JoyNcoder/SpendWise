import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/analysis_state.dart';
import '../theme/analysis_theme.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/category_block.dart';
import '../widgets/glass_category_card.dart';
import '../widgets/category_sheet.dart';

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

// Fraunces has tall default line metrics, so pin the line height.
TextStyle _serif(double size, {Color color = AnalysisColors.text}) =>
    AppTheme.serif(size, color: color).copyWith(height: 1.0);
const double _blockInset = 5;


class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AnalysisState>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Dark screen, so the status bar icons must be light.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AnalysisColors.bgTop,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AnalysisColors.bgTop, AnalysisColors.bgBottom],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  const _TopBar(),
                  const SizedBox(height: 16),
                  _Header(month: s.month,total: s.monthTotal,
                    onPrevious: s.canGoPrevious ? s.goToPreviousMonth : null,
                    onNext: s.canGoNext ? s.goToNextMonth : null,
                  ),
                  const SizedBox(height: 20),
                  if (s.loading)
                    const Spacer()
                  else
                    Expanded(
                      // Align lets the stack be exactly as tall as the card.
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Builder(
                          builder: (stackContext) => Stack(
                            children: [
                              // Bars: end 12 dp above the card's bottom edge
                              // (16 dp gap under the card + 12).
                              Positioned.fill(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                      _blockInset, 0, _blockInset, 16 + 12),
                                  child: CategoryBlock(
                                    items: s.spendItems,
                                    selected: s.selected,
                                    onSelect: s.select,
                                    percentLabel: s.percentLabel,
                                  ),
                                ),
                              ),
                              // Card: this sets the height of the whole stack.
                              Padding(
                                padding: const EdgeInsets.only(
                                    top: kBlockHeight - 64, bottom: 16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                                  children: [
                                    Flexible(
                                      child: GlassCategoryCard(
                                        items: s.items,
                                        selected: s.selected,
                                        emojiFor: s.emojiFor,
                                        percentLabel: s.percentLabel,
                                        onRowTap: (name) {
                                          s.select(name);
                                          // Screen position of the card's top edge.
                                          final box = stackContext
                                              .findRenderObject() as RenderBox;
                                          final top = box
                                              .localToGlobal(Offset.zero)
                                              .dy +
                                              kBlockHeight -
                                              64;
                                          showCategorySheet(
                                            context,
                                            repo: s.repo,
                                            category: name,
                                            emoji: s.emojiFor(name),
                                            month: s.month,
                                            top: top,
                                          );
                                        },
                                      ),
                                    ),
                                  ],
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
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back,
                  color: AnalysisColors.text, size: 26),
            ),
          ),
          Expanded(
            child: Center(child: Text('Analytics', style: _serif(20))),
          ),
          // Keeps the title truly centered.
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.month,
    required this.total,
    required this.onPrevious,
    required this.onNext,
  });
  final DateTime month;
  final int total;
  final VoidCallback? onPrevious; // null = grayed out
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final monthLabel = formatMonthYear(month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // The only flexible part. It shrinks first if space gets tight.
            Expanded(
              child: Text('Total spent',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(size: 14, color: AnalysisColors.textMuted)),
            ),
            _MonthArrow(
              icon: Icons.chevron_left,
              label: 'Previous month',
              onPressed: onPrevious,
            ),
            Text(monthLabel,
                maxLines: 1,
                style: _inter(size: 14, color: AnalysisColors.textMuted)),
            _MonthArrow(
              icon: Icons.chevron_right,
              label: 'Next month',
              onPressed: onNext,
            ),
          ],
        ),
        Semantics(
          label: 'Total spent in $monthLabel, ${formatTaka(total)} taka',
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('Tk ${formatTaka(total)}',
                maxLines: 1, style: _serif(38, color: AnalysisColors.accent)),
          ),
        ),
      ],
    );
  }
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48,
    height: 48,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon, size: 28),
      color: AnalysisColors.text,
      disabledColor: AnalysisColors.text.withValues(alpha: 0.25),
    ),
  );
}