import 'package:flutter/material.dart';

import '../data/expense_repository.dart';
import '../models/expense.dart';
import '../services/app_clock.dart';
import '../theme/analysis_theme.dart';
import '../theme/app_theme.dart';
import '../utils/date_range.dart';
import '../utils/format.dart';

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


Future<void> showCategorySheet(
    BuildContext context, {
      required ExpenseRepository repo,
      required String category,
      required String emoji,
      required DateTime month,
      required double top,
    }) {
  final height = MediaQuery.of(context).size.height - top;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x661E2420),
    constraints: BoxConstraints(minHeight: height, maxHeight: height),
    builder: (_) => _CategorySheet(
      repo: repo,
      category: category,
      emoji: emoji,
      month: month,
    ),
  );
}

class _CategorySheet extends StatefulWidget {
  const _CategorySheet({
    required this.repo,
    required this.category,
    required this.emoji,
    required this.month,
  });

  final ExpenseRepository repo;
  final String category;
  final String emoji;
  final DateTime month;

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  late DateTime _month; // Month view: always the 1st of the month
  late int _year; // Year view
  bool _yearMode = false;

  bool _loading = true;
  bool _yearLoading = true;
  List<Expense> _expenses = []; // the month
  List<Expense> _yearExpenses = []; // the whole year
  int? _expandedMonth; // 1 to 12, only one open at a time

  DateTime? _earliest;
  int _token = 0; // ignore answers from outdated loads
  int _yearToken = 0;

  @override
  void initState() {
    super.initState();
    _month = DateTime(widget.month.year, widget.month.month);
    _year = _month.year;
    _loadEarliest();
    _load();
  }

  Future<void> _loadEarliest() async {
    final e = await widget.repo.earliestExpenseDate();
    if (!mounted) return;
    setState(() => _earliest = e);
  }

  Future<void> _load() async {
    final token = ++_token;
    final r = monthRange(_month);
    final list = await widget.repo
        .expensesForCategory(widget.category, r.start, r.end);
    if (!mounted || token != _token) return;
    setState(() {
      _expenses = list;
      _loading = false;
    });
  }

  /// One query for the whole year. Months are grouped in Dart.
  Future<void> _loadYear() async {
    final token = ++_yearToken;
    final r = yearRange(_year);
    final list = await widget.repo
        .expensesForCategory(widget.category, r.start, r.end);
    if (!mounted || token != _yearToken) return;
    setState(() {
      _yearExpenses = list;
      _yearLoading = false;
      _expandedMonth = null; // every month starts closed
    });
  }

  // ---- period navigation ----
  bool get _canGoNext {
    final n = AppClock.now();
    return _yearMode
        ? _year < n.year
        : _month.isBefore(DateTime(n.year, n.month));
  }

  bool get _canGoPrevious {
    final e = _earliest;
    if (e == null) return false;
    return _yearMode
        ? _year > e.year
        : _month.isAfter(DateTime(e.year, e.month));
  }

  void _step(int delta) {
    if (_yearMode) {
      setState(() {
        _year += delta;
        _yearLoading = true;
      });
      _loadYear();
    } else {
      setState(() {
        _month = DateTime(_month.year, _month.month + delta);
        _loading = true;
      });
      _load();
    }
  }

  void _setYearMode(bool v) {
    if (v == _yearMode) return;
    setState(() {
      _yearMode = v;
      if (v) {
        _year = _month.year;
        _yearLoading = true;
      }
    });
    if (v) _loadYear();
  }

  @override
  Widget build(BuildContext context) {
    final list = _yearMode ? _yearExpenses : _expenses;
    final total = list.fold<int>(0, (a, e) => a + e.amountTaka);
    final count = list.length;
    final avg = count == 0 ? 0 : (total / count).round();
    final periodLabel = _yearMode ? '$_year' : formatMonthYear(_month);
    final loading = _yearMode ? _yearLoading : _loading;

    // The part that scrolls: only the expenses.
    final Widget body;
    if (loading) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
                strokeWidth: 2.5, color: AnalysisColors.accent),
          ),
        ),
      );
    } else if (list.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'No ${widget.category} expenses in $periodLabel.',
          style: _inter(size: 15, color: AnalysisColors.textMuted),
        ),
      );
    } else if (_yearMode) {
      // One row per month that has expenses, newest month first.
      final byMonth = <int, List<Expense>>{};
      for (final e in _yearExpenses) {
        byMonth.putIfAbsent(e.createdAt.month, () => []).add(e);
      }
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var m = 12; m >= 1; m--)
            if (byMonth.containsKey(m))
              _MonthRow(
                month: DateTime(_year, m),
                expenses: byMonth[m]!,
                expanded: _expandedMonth == m,
                onTap: () => setState(
                        () => _expandedMonth = _expandedMonth == m ? null : m),
              ),
        ],
      );
    } else {
      // Group by day, newest day first (the list is already newest first).
      final groups = <String, List<Expense>>{};
      for (final e in _expenses) {
        groups.putIfAbsent(e.dayKey, () => []).add(e);
      }
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final g in groups.values) ...[
            _DayHeader(
              date: g.first.createdAt,
              subtotal: g.fold<int>(0, (a, e) => a + e.amountTaka),
            ),
            for (final e in g) _ExpenseRow(expense: e),
          ],
        ],
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AnalysisColors.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border.all(color: AnalysisColors.glassBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- Handle: drag the sheet down to close it, or tap it ----
          Semantics(
            button: true,
            label: 'Close. Drag down or tap to close the list.',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: SizedBox(
                height: 48, // touch area. The bar itself is small.
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AnalysisColors.textMuted,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ---- Pinned part: never scrolls ----
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(widget.emoji,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(fontSize: 24, height: 1.0)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(widget.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _serif(22)),
                    ),
                    _Toggle(yearMode: _yearMode, onChanged: _setYearMode),
                  ],
                ),
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      _Arrow(
                        icon: Icons.chevron_left,
                        label: _yearMode ? 'Previous year' : 'Previous month',
                        onPressed: _canGoPrevious ? () => _step(-1) : null,
                      ),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(periodLabel, style: _serif(20)),
                          ),
                        ),
                      ),
                      _Arrow(
                        icon: Icons.chevron_right,
                        label: _yearMode ? 'Next year' : 'Next month',
                        onPressed: _canGoNext ? () => _step(1) : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  label: '${widget.category}, $periodLabel, '
                      '${formatTaka(total)} taka, $count '
                      '${count == 1 ? 'expense' : 'expenses'}, '
                      'average ${formatTaka(avg)} taka',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Tk ${formatTaka(total)}',
                            maxLines: 1,
                            style: _serif(30, color: AnalysisColors.accent)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$count ${count == 1 ? 'expense' : 'expenses'}'
                            ' · avg Tk ${formatTaka(avg)}',
                        style: _inter(
                            size: 14, color: AnalysisColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AnalysisColors.divider),

          // ---- Scrolling part: only the expenses ----
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 0, 16, 16 + MediaQuery.of(context).padding.bottom),
              children: [body],
            ),
          ),
        ],
      ),
    );
  }
}

/// Month | Year. About 32 dp tall to look at, 48 dp tall to touch.
class _Toggle extends StatelessWidget {
  const _Toggle({required this.yearMode, required this.onChanged});
  final bool yearMode;
  final ValueChanged<bool> onChanged;

  Widget _option(String label, bool isYear) {
    final selected = yearMode == isYear;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: '$label view',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(isYear),
          child: Center(
            child: Container(
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AnalysisColors.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                label,
                style: _inter(
                  size: 14,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  // Dark text on the bright cyan, muted on the track.
                  color: selected
                      ? AnalysisColors.bgTop
                      : AnalysisColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 136,
      height: 48,
      child: Stack(
        children: [
          Center(
            child: Container(
              height: 32,
              decoration: BoxDecoration(
                color: AnalysisColors.glassFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AnalysisColors.glassBorder),
              ),
            ),
          ),
          Row(children: [_option('Month', false), _option('Year', true)]),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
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
      color: AnalysisColors.text,
      disabledColor: AnalysisColors.text.withValues(alpha: 0.25),
    ),
  );
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date, required this.subtotal});
  final DateTime date;
  final int subtotal;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: '${formatDate(date)}, ${formatTaka(subtotal)} taka',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.only(bottom: 6),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AnalysisColors.divider, width: 1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(formatDate(date),
                  style: _inter(
                      size: 13,
                      weight: FontWeight.w500,
                      color: AnalysisColors.textMuted)),
            ),
            Text('Tk ${formatTaka(subtotal)}',
                style: _inter(
                    size: 13,
                    weight: FontWeight.w600,
                    color: AnalysisColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Not tappable. View only.
class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.expense});
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final time = formatTime(expense.createdAt);
    final amount = 'Tk ${formatTaka(expense.amountTaka)}';
    return Semantics(
      label: '$time, $amount',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 31),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text(time, style: _inter(size: 14))),
              Text(amount, style: _serif(17)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Year view: one month. Collapsed = name, total and a chevron.
/// Open = that month's expenses underneath, newest first.
class _MonthRow extends StatelessWidget {
  const _MonthRow({
    required this.month,
    required this.expenses,
    required this.expanded,
    required this.onTap,
  });

  final DateTime month;
  final List<Expense> expenses;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = formatMonthName(month);
    final total = expenses.fold<int>(0, (a, e) => a + e.amountTaka);
    final totalText = 'Tk ${formatTaka(total)}';

    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AnalysisColors.divider, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: expanded,
            label: '$name, $totalText. '
                '${expanded ? 'Tap to hide' : 'Tap to show'} the expenses.',
            excludeSemantics: true,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(name,
                          style: _inter(size: 15, weight: FontWeight.w500)),
                    ),
                    Text(totalText, style: _serif(17)),
                    const SizedBox(width: 4),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 22,
                      color: AnalysisColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  for (final e in expenses)
                    Semantics(
                      label: '${formatDate(e.createdAt)}, '
                          '${formatTime(e.createdAt)}, '
                          'Tk ${formatTaka(e.amountTaka)}',
                      excludeSemantics: true,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 34),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                // "Fri 18 Dec · 1:05 PM"
                                '${formatDate(e.createdAt).replaceFirst(',', '')}'
                                    ' · ${formatTime(e.createdAt)}',
                                style: _inter(
                                    size: 13, color: AnalysisColors.textMuted),
                              ),
                            ),
                            Text('Tk ${formatTaka(e.amountTaka)}',
                                style: _inter(size: 13)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}