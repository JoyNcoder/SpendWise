import 'package:flutter/foundation.dart';

import '../data/expense_repository.dart';
import '../models/expense.dart';
import '../services/app_clock.dart';

class CalendarState extends ChangeNotifier {
  CalendarState(this._repo) {
    _visibleMonth = _currentMonth();
  }
  final ExpenseRepository _repo;

  static const int maxMonthsBack = 24;

  late DateTime _visibleMonth; // always the 1st of the month
  Map<String, int> _dailyTotals = {};
  Map<String, int> _levels = {};
  int _monthTotal = 0;
  int _yearTotal = 0;

  String? _selectedKey;
  List<Expense> _dayExpenses = [];

  int _loadToken = 0; // ignores answers from outdated loads
  bool _disposed = false;

  // ---- month ----
  DateTime get visibleMonth => _visibleMonth;
  Map<String, int> get dailyTotals => _dailyTotals;
  int get monthTotal => _monthTotal;
  int get yearTotal => _yearTotal;

  DateTime _currentMonth() {
    final n = AppClock.now();
    return DateTime(n.year, n.month);
  }

  bool get canGoNext => _visibleMonth.isBefore(_currentMonth());

  bool get canGoPrevious {
    final c = _currentMonth();
    final earliest = DateTime(c.year, c.month - maxMonthsBack);
    return _visibleMonth.isAfter(earliest);
  }

  Future<void> goToPreviousMonth() async {
    if (!canGoPrevious) return;
    _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1);
    await reload();
  }

  Future<void> goToNextMonth() async {
    if (!canGoNext) return;
    _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1);
    await reload();
  }

  /// Called when the Calendar screen opens: jump to the current month.
  Future<void> showCurrentMonth() async {
    _visibleMonth = _currentMonth();
    await reload();
  }

  // ---- heatmap ----
  /// 0 = no expenses, 1 to 4 = shade level.
  int levelFor(String key) => _levels[key] ?? 0;

  /// Quartiles by rank among the month's non-empty days. Equal amounts get
  /// the same level. Fewer than 4 non-empty days: levels 1, 2, 3 from the
  /// lowest, so a lone day is level 1.
  Map<String, int> _computeLevels(Map<String, int> totals) {
    final values = totals.values.toList();
    final n = values.length;
    final result = <String, int>{};
    for (final e in totals.entries) {
      final less = values.where((v) => v < e.value).length;
      result[e.key] = n < 4 ? less + 1 : (less * 4 ~/ n) + 1;
    }
    return result;
  }

  // ---- loading ----
  Future<void> reload() async {
    final token = ++_loadToken;
    final from = dayKey(_visibleMonth);
    final to = dayKey(DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0));
    final key = _selectedKey;

    final totals = await _repo.dailyTotals(from, to);
    final monthTotal = await _repo.totalForRange(from, to);
    final yearTotal = await _repo.totalForRange(
      dayKey(DateTime(_visibleMonth.year, 1, 1)),
      dayKey(DateTime(_visibleMonth.year, 12, 31)),
    );
    final dayList =
    key == null ? <Expense>[] : await _repo.expensesForDay(key);

    if (_disposed || token != _loadToken) return;
    _dailyTotals = totals;
    _levels = _computeLevels(totals);
    _monthTotal = monthTotal;
    _yearTotal = yearTotal;
    _dayExpenses = dayList;
    notifyListeners();
  }

  // ---- day detail sheet ----
  String? get selectedDayKey => _selectedKey;
  List<Expense> get dayExpenses => _dayExpenses; // newest first
  int get dayTotal => _dayExpenses.fold<int>(0, (a, e) => a + e.amountTaka);

  Future<void> openDay(String key) async {
    _selectedKey = key;
    _dayExpenses = [];
    await reload();
  }

  void closeDay() {
    _selectedKey = null;
    _dayExpenses = [];
    // No notify: the sheet is already closing.
  }

  // ---- changes: each one writes, then reloads everything ----
  Future<Expense> addExpense({
    required String dayKey,
    required int amountTaka,
    required String category,
  }) async {
    final e = await _repo.addExpenseOnDay(
      dayKey: dayKey,
      amountTaka: amountTaka,
      category: category,
    );
    await reload();
    return e;
  }

  Future<void> updateExpense(
      int id, {
        required int amountTaka,
        required String category,
      }) async {
    await _repo.updateExpense(id, amountTaka: amountTaka, category: category);
    await reload();
  }

  Future<void> deleteExpense(Expense e) async {
    if (e.id == null) return;
    await _repo.deleteExpense(e.id!);
    await reload();
  }

  Future<void> undoDelete(Expense e) async {
    await _repo.restoreExpense(e);
    await reload();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}