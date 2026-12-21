import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/expense_repository.dart' show dayKey;
import '../models/category.dart';
import '../models/expense.dart';
import '../state/calendar_state.dart';
import '../state/today_state.dart';
import '../theme/app_theme.dart';
import 'expense_edit_sheet.dart';
import 'undo_bar.dart';
import '../utils/format.dart';

/// Opens the list for one past day.
Future<void> showDayDetailSheet(BuildContext context, DateTime date) async {
  final state = context.read<CalendarState>();
  final cats = context.read<TodayState>().categories;
  await state.openDay(dayKey(date));
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _DaySheet(date: date, categories: cats),
  );
  state.closeDay();
}

class _DaySheet extends StatefulWidget {
  const _DaySheet({required this.date, required this.categories});
  final DateTime date;
  final List<Category> categories;

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  static const _inter = TextStyle(fontFamily: 'Inter', height: 1.2);

  // Rows swiped away. Hidden at once, so the list never shows a dismissed row.
  final Set<int> _hidden = {};
  Expense? _undoable;
  Expense? _lastDeleted; // kept so the bar text stays during the fade-out
  Timer? _undoTimer;

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  Future<void> _delete(Expense e) async {
    setState(() {
      _hidden.add(e.id!);
      _undoable = e;
      _lastDeleted = e;
    });
    _undoTimer?.cancel();
    _undoTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _undoable = null);
    });
    await context.read<CalendarState>().deleteExpense(e);
  }

  Future<void> _undo() async {
    final e = _undoable;
    if (e == null) return;
    _undoTimer?.cancel();
    setState(() {
      _undoable = null;
      _hidden.remove(e.id);
    });
    await context.read<CalendarState>().undoDelete(e);
  }

  Future<void> _add() async {
    final state = context.read<CalendarState>();
    final r = await showExpenseEditSheet(
      context,
      title: 'Add to ${formatDate(widget.date)}',
      categories: widget.categories,
    );
    if (r == null) return;
    await state.addExpense(
      dayKey: dayKey(widget.date),
      amountTaka: r.amount,
      category: r.category,
    );
  }

  Future<void> _edit(Expense e) async {
    final state = context.read<CalendarState>();
    final r = await showExpenseEditSheet(
      context,
      title: 'Edit expense',
      categories: widget.categories,
      initialAmount: e.amountTaka,
      initialCategory: e.category,
    );
    if (r == null) return;
    await state.updateExpense(e.id!, amountTaka: r.amount, category: r.category);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<CalendarState>();
    final expenses =
    s.dayExpenses.where((e) => !_hidden.contains(e.id)).toList();
    final total = expenses.fold<int>(0, (a, e) => a + e.amountTaka);
    final emojiByName = {for (final c in widget.categories) c.name: c.emoji};
    final maxListHeight = MediaQuery.of(context).size.height * 0.45;

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(formatDate(widget.date),
              style: AppTheme.serif(22).copyWith(height: 1.1)),
          const SizedBox(height: 8),
          if (expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Nothing logged on this day.',
                style: _inter.copyWith(
                    fontSize: 15, color: AppColors.textMuted),
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxListHeight),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: expenses.length,
                separatorBuilder: (_, _) =>
                const Divider(height: 1, color: AppColors.border),
                itemBuilder: (_, i) {
                  final e = expenses[i];
                  return Dismissible(
                    key: ValueKey(e.id),
                    direction: DismissDirection.horizontal,
                    onDismissed: (_) => _delete(e),
                    background: Container(
                      color: AppColors.danger,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      child: const Icon(Icons.delete_outline, color: Colors.white, size: 26),
                    ),
                    secondaryBackground: Container(
                      color: AppColors.danger,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete_outline, color: Colors.white, size: 26),
                    ),
                    child: Semantics(
                      button: true,
                      label: '${e.category}, Tk ${formatTaka(e.amountTaka)}, '
                          '${formatTime(e.createdAt)}. Tap to edit. '
                          'Swipe left or right to delete.',
                      excludeSemantics: true,
                      child: InkWell(
                        onTap: () => _edit(e),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 56),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 36,
                                  child: Text(
                                    emojiByName[e.category] ?? '',
                                    style: const TextStyle(
                                        fontSize: 22, height: 1.0),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(e.category,
                                          style: _inter.copyWith(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.text)),
                                      Text(formatTime(e.createdAt),
                                          style: _inter.copyWith(
                                              fontSize: 13,
                                              color: AppColors.textMuted)),
                                    ],
                                  ),
                                ),
                                Text('Tk ${e.amountTaka}',
                                    style: AppTheme.serif(20)
                                        .copyWith(height: 1.0)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const Divider(height: 1, thickness: 1.5, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text('Total',
                      style: _inter.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.text)),
                ),
                Text('Tk ${formatTaka(total)}',
                    style: AppTheme.serif(24, color: AppColors.accent)
                        .copyWith(height: 1.0)),
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add, size: 22),
              label: const Text('Add expense',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 17,
                      fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                side: const BorderSide(color: AppColors.accent, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );

    return Stack(
      children: [
        content,
        // Floats over the Add button area, so the sheet never changes size.
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: IgnorePointer(
            ignoring: _undoable == null,
            child: AnimatedSlide(
              offset: _undoable == null ? const Offset(0, 0.3) : Offset.zero,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              child: AnimatedOpacity(
                opacity: _undoable == null ? 0 : 1,
                duration: const Duration(milliseconds: 160),
                child: UndoBar(expense: _lastDeleted, onUndo: _undo),
              ),
            ),
          ),
        ),
      ],
    );
  }
}