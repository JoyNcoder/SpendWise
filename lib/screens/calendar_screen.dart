import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/day_sheet.dart';
import '../data/expense_repository.dart' show dayKey;
import '../services/app_clock.dart';
import '../state/calendar_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/frame_grid.dart' show PressScale;

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdayLetters = ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr'];

const double _gap = 4;

TextStyle _inter({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.text,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.2,
    );

TextStyle _serif(double size, {Color color = AppColors.text}) =>
    AppTheme.serif(size, color: color).copyWith(height: 1.0);

/// 0 -> "–", 80 -> "80", 1300 -> "1.3k", 2000 -> "2k", 12400 -> "12k"
String formatCellAmount(int t) {
  if (t <= 0) return '–';
  if (t < 1000) return '$t';
  if (t < 10000) {
    final s = (t / 1000).toStringAsFixed(1);
    return '${s.endsWith('.0') ? s.substring(0, s.length - 2) : s}k';
  }
  return '${(t / 1000).round()}k';
}

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});


  @override
  Widget build(BuildContext context) {
    final s = context.watch<CalendarState>();
    final month = s.visibleMonth;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.gradientTop, AppColors.gradientBottom],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Scrollable part: scrolls only when the screen is too short.
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 10),
                        // 1. Top bar
                        SizedBox(
                          height: 56,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 48,
                                height: 48,
                                child: IconButton(
                                  tooltip: 'Back',
                                  onPressed: () =>
                                      Navigator.of(context).pop(),
                                  icon: const Icon(Icons.arrow_back,
                                      color: AppColors.text, size: 26),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text('Looking back...', style: _serif(26)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // 2. Month switcher
                        SizedBox(
                          height: 48,
                          child: Row(
                            children: [
                              _ArrowBtn(
                                icon: Icons.chevron_left,
                                label: 'Previous month',
                                onPressed:
                                s.canGoPrevious ? s.goToPreviousMonth : null,
                              ),
                              Expanded(
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${_monthNames[month.month - 1]} ${month.year}',
                                      style: _serif(22),
                                    ),
                                  ),
                                ),
                              ),
                              _ArrowBtn(
                                icon: Icons.chevron_right,
                                label: 'Next month',
                                onPressed: s.canGoNext ? s.goToNextMonth : null,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // 3. Month total
                        Semantics(
                          label: 'Spent this month, ${s.monthTotal} taka',
                          excludeSemantics: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Spent this month',
                                  style: _inter(
                                      size: 14, color: AppColors.textMuted)),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text('Tk ${formatTaka(s.monthTotal)}',
                                    style: _serif(44, color: AppColors.accent)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // 4. Weekday header
                        ExcludeSemantics(
                          child: Row(
                            children: [
                              for (var i = 0; i < 7; i++) ...[
                                if (i > 0) const SizedBox(width: _gap),
                                Expanded(
                                  child: Center(
                                    child: Text(_weekdayLetters[i],
                                        style: _inter(
                                            size: 13,
                                            weight: FontWeight.w600,
                                            color: AppColors.textMuted)),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        // 5. Day grid (swipe left = next month, right = previous)
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onHorizontalDragEnd: (d) {
                            final v = d.primaryVelocity ?? 0;
                            if (v < -300) s.goToNextMonth();
                            if (v > 300) s.goToPreviousMonth();
                          },
                          child: _MonthGrid(state: s),
                        ),
                        // 5b. Year total, 30 dp under the grid
                        const SizedBox(height: 30),
                        Semantics(
                          label: 'Spent in ${month.year}, ${s.yearTotal} taka',
                          excludeSemantics: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Spent in ${month.year}',
                                  style: _inter(
                                      size: 14, color: AppColors.textMuted)),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text('Tk ${formatTaka(s.yearTotal)}',
                                    style: _serif(44, color: AppColors.accent)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
                // 6. Legend, pinned at the bottom
                const SizedBox(height: 8),
                const _Legend(),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

}

class _ArrowBtn extends StatelessWidget {
  const _ArrowBtn({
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
      icon: Icon(icon, size: 30),
      color: AppColors.text,
      disabledColor: AppColors.text.withValues(alpha: 0.25),
    ),
  );
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.state});
  final CalendarState state;

  @override
  Widget build(BuildContext context) {
    final month = state.visibleMonth;
    final lead = (month.weekday + 1) % 7; // Saturday = 0
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((lead + daysInMonth) / 7).ceil();
    final todayKey = dayKey(AppClock.now());
    const cellH = 56.0;

    Widget cell(int index) {
      final day = index - lead + 1;
      if (day < 1 || day > daysInMonth) return const SizedBox.shrink();

      final date = DateTime(month.year, month.month, day);
      final key = dayKey(date);
      final total = state.dailyTotals[key] ?? 0;
      final isToday = key == todayKey;
      final isFuture = key.compareTo(todayKey) > 0;
      final dateText = '$day ${_monthNames[month.month - 1]}';

      final String label;
      if (isFuture) {
        label = dateText;
      } else if (total > 0) {
        label = '${isToday ? 'Today, ' : ''}$dateText, Tk $total';
      } else {
        label = '${isToday ? 'Today, ' : ''}$dateText, no expenses';
      }

      return _DayCell(
        day: day,
        total: total,
        level: state.levelFor(key),
        isToday: isToday,
        isFuture: isFuture,
        semanticLabel: label,
        onTap: () {
          if (isToday) {
            Navigator.of(context).pop();
          } else {
            showDayDetailSheet(context, date);
          }
        },
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) const SizedBox(height: _gap),
          SizedBox(
            height: cellH,
            child: Row(
              children: [
                for (var col = 0; col < 7; col++) ...[
                  if (col > 0) const SizedBox(width: _gap),
                  Expanded(child: cell(r * 7 + col)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.total,
    required this.level,
    required this.isToday,
    required this.isFuture,
    required this.semanticLabel,
    required this.onTap,
  });

  final int day;
  final int total;
  final int level; // 0 = none, 1-4 = shade
  final bool isToday;
  final bool isFuture;
  final String semanticLabel;
  final VoidCallback onTap;

  Widget _content(Color textColor, String amount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 5, 4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$day',
              textScaler: TextScaler.noScaling,
              style: _inter(
                  size: 14, weight: FontWeight.w600, color: textColor)),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(amount,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: _inter(
                    size: 13, weight: FontWeight.w500, color: textColor)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isFuture) {
      return Semantics(
        enabled: false,
        label: semanticLabel,
        excludeSemantics: true,
        child: _content(AppColors.futureText, '–'),
      );
    }

    final hasShade = level > 0;
    final fill = hasShade ? AppColors.heatFills[level - 1] : AppColors.card;
    final textColor =
    hasShade ? AppColors.heatText[level - 1] : AppColors.textMuted;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(
        color: isToday ? AppColors.accent : AppColors.cellBorder,
        width: isToday ? 2 : 1.5,
      ),
    );

    return PressScale(
      child: Semantics(
        button: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: Material(
          color: fill,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: _content(textColor, formatCellAmount(total)),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Less', style: _inter(size: 13, color: AppColors.textMuted)),
          const SizedBox(width: 8),
          for (final c in AppColors.heatFills)
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppColors.cellBorder, width: 1),
              ),
            ),
          const SizedBox(width: 8),
          Text('More', style: _inter(size: 13, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}