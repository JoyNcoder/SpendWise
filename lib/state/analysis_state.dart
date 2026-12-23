import 'package:flutter/foundation.dart' hide Category;

import '../data/expense_repository.dart';
import '../models/category.dart';
import '../services/app_clock.dart';
import '../utils/date_range.dart';

class AnalysisState extends ChangeNotifier {
  AnalysisState(this._repo);
  final ExpenseRepository _repo;

  static DateTime _currentMonth() {
    final n = AppClock.now();
    return DateTime(n.year, n.month);
  }

  DateTime _month = _currentMonth(); // the month on screen (1st of month)
  DateTime _target = _currentMonth(); // where the arrows are heading
  DateTime? _earliest;
  List<CategoryTotal> _items = []; // all categories: spend first
  List<CategoryTotal> _spendItems = []; // only categories with spend
  Map<String, String> _emojiByName = {};
  int _monthTotal = 0;
  String? _selected;
  bool _loading = true;

  int _loadToken = 0; // ignores answers from outdated loads
  bool _disposed = false;

  // ---- read-only values for the screen ----
  DateTime get month => _month;
  List<CategoryTotal> get items => _items;
  List<CategoryTotal> get spendItems => _spendItems;
  int get monthTotal => _monthTotal;
  String? get selected => _selected;
  bool get loading => _loading;
  bool get isEmpty => _monthTotal == 0;
  ExpenseRepository get repo => _repo;

  /// No future months.
  bool get canGoNext => _target.isBefore(_currentMonth());

  /// Nothing before the month of the oldest expense.
  bool get canGoPrevious {
    final e = _earliest;
    if (e == null) return false;
    return _target.isAfter(DateTime(e.year, e.month));
  }

  /// Emoji from the categories table. ❓ if the name is not found.
  String emojiFor(String name) => _emojiByName[name] ?? customEmoji;

  /// round(amount / total * 100). "<1%" if above 0 but rounds to 0.
  String percentLabel(CategoryTotal item) {
    if (_monthTotal <= 0 || item.total <= 0) return '0%';
    final p = (item.total / _monthTotal * 100).round();
    return p == 0 ? '<1%' : '$p%';
  }

  // ---- loading ----
  /// Called every time the Analysis screen opens: back to the current month.
  Future<void> load() async {
    _target = _currentMonth();
    _earliest = await _repo.earliestExpenseDate();
    await _loadMonth(_target);
  }

  Future<void> goToPreviousMonth() => _step(-1);
  Future<void> goToNextMonth() => _step(1);

  Future<void> _step(int delta) async {
    if (delta < 0 && !canGoPrevious) return;
    if (delta > 0 && !canGoNext) return;
    _target = DateTime(_target.year, _target.month + delta);
    notifyListeners(); // the arrows update at once
    await _loadMonth(_target);
  }

  Future<void> _loadMonth(DateTime month) async {
    final token = ++_loadToken;
    final range = monthRange(month);

    final rows = await _repo.categoryTotals(range.start, range.end);
    final cats = await _repo.getCategories();
    final spent = _mergeDeleted(rows, cats);

    if (_disposed || token != _loadToken) return;

    // Every category from the table, even with no spend this month.
    final spentNames = {for (final i in spent) i.category};
    final all = <CategoryTotal>[
      ...spent, // biggest first
      for (final c in cats)
        if (!spentNames.contains(c.name))
          CategoryTotal(category: c.name, total: 0, count: 0),
    ];

    _month = month;
    _items = all;
    _spendItems = spent;
    _emojiByName = {for (final c in cats) c.name: c.emoji};
    _monthTotal = spent.fold<int>(0, (a, i) => a + i.total);
    _selected = spent.isEmpty ? null : spent.first.category;
    _loading = false;
    notifyListeners();
  }

  /// All deleted categories become one "Custom" item, biggest first.
  List<CategoryTotal> _mergeDeleted(
      List<CategoryTotal> rows, List<Category> cats) {
    final merged = <String, CategoryTotal>{};
    for (final r in rows) {
      final name = shownName(r.category, cats);
      final old = merged[name];
      merged[name] = CategoryTotal(
        category: name,
        total: r.total + (old?.total ?? 0),
        count: r.count + (old?.count ?? 0),
      );
    }
    return merged.values.toList()
      ..sort((a, b) {
        final byTotal = b.total.compareTo(a.total);
        return byTotal != 0 ? byTotal : a.category.compareTo(b.category);
      });
  }

  // ---- selection ----
  void select(String name) {
    if (_selected == name) return;
    _selected = name;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}