import 'dart:async';
import 'package:flutter/widgets.dart';

import '../data/expense_repository.dart';
import '../models/category.dart';
import '../models/expense.dart';
import '../services/app_clock.dart';


class TodayState extends ChangeNotifier with WidgetsBindingObserver {
  TodayState(this._repo) {
    WidgetsBinding.instance.addObserver(this);
  }
  final ExpenseRepository _repo;

  Timer? _midnightTimer;
  bool _disposed = false;

  final List<int> _taps = [];
  String? _selectedCategory;
  bool _soundOn = true;
  bool _saving = false;
  List<Category> _categories = [];
  List<Expense> _todayExpenses = [];
  DaySummary _summary = const DaySummary(total: 0, count: 0);
  // ---- save animation signals ----
  int _saveCount = 0;       // +1 on every successful save
  int _totalBeforeSave = 0; // today's total just before the last save

  // ---- read-only values for the screen ----
  List<int> get taps => List.unmodifiable(_taps);
  int get total => _taps.fold<int>(0, (a, b) => a + b);
  bool get canSave => total > 0 && !_saving;
  String? get selectedCategory => _selectedCategory;
  String get categoryForSave => _selectedCategory ?? 'Others';
  bool get soundOn => _soundOn;
  List<Category> get categories => _categories;
  List<Expense> get todayExpenses => _todayExpenses;
  DaySummary get summary => _summary;
  int get saveCount => _saveCount;
  int get totalBeforeSave => _totalBeforeSave;
  //debug
  ExpenseRepository get repo => _repo;

  Future<void> addCategory({
    required String name,
    required String emoji,
    required int slotIndex,
  }) async {
    await _repo.addCategory(name: name, emoji: emoji, slotIndex: slotIndex);
    _categories = await _repo.getCategories();
    notifyListeners();
  }

  Future<void> deleteCategory(Category c) async {
    if (c.id == null) return;
    await _repo.deleteCategory(c.id!);
    _categories = await _repo.getCategories();
    // Falls back to Others.
    if (_selectedCategory == c.name) _selectedCategory = null;
    notifyListeners();
  }

  Future<void> moveCategory(Category c, int slot) async {
    if (c.id == null || c.slotIndex == slot) return;
    await _repo.swapSlots(c.slotIndex, slot);
    _categories = await _repo.getCategories();
    notifyListeners();
  }

  // ---- loading ----
  Future<void> load() async {
    _categories = await _repo.getCategories();
    await _refreshToday();
    _scheduleMidnight();
  }

  Future<void> _refreshToday() async {
    final key = dayKey(AppClock.now());
    _summary = await _repo.summaryForDay(key);
    _todayExpenses = await _repo.expensesForDay(key);
    if (_disposed) return;
    notifyListeners();
  }

  /// Called when returning from the Calendar.
  Future<void> refresh() => _refreshToday();

  // ---- midnight rollover ----
  void _scheduleMidnight() {
    _midnightTimer?.cancel();
    final now = AppClock.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    // +1 second so we land safely after midnight.
    _midnightTimer =
        Timer(next.difference(now) + const Duration(seconds: 1), () async {
          await _refreshToday();
          _scheduleMidnight();
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshToday();
      _scheduleMidnight();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // ---- tapping notes ----
  void addTap(int value) {
    if (value <= 0) return;
    _taps.add(value);
    notifyListeners();
  }

  /// Used by "Type it": the typed amount becomes one chip.
  void addTypedAmount(int amount) => addTap(amount);

  void undo() {
    if (_taps.isEmpty) return;
    _taps.removeLast();
    notifyListeners();
  }

  void removeTapAt(int index) {
    if (index < 0 || index >= _taps.length) return;
    _taps.removeAt(index);
    notifyListeners();
  }

  void clear() {
    if (_taps.isEmpty) return;
    _taps.clear();
    notifyListeners();
  }

  // ---- category and sound ----
  /// Picking a category keeps it picked. Tapping it again does nothing.
  void selectCategory(String name) {
    if (_selectedCategory == name) return;
    _selectedCategory = name;
    notifyListeners();
  }

  void toggleSound() {
    _soundOn = !_soundOn;
    notifyListeners();
  }

  // ---- edit / delete from the "Today so far" sheet ----
  Future<void> updateExpense(
      int id, {
        required int amountTaka,
        required String category,
      }) async {
    await _repo.updateExpense(id, amountTaka: amountTaka, category: category);
    await _refreshToday();
  }

  Future<void> deleteExpense(Expense e) async {
    if (e.id == null) return;
    await _repo.deleteExpense(e.id!);
    await _refreshToday();
  }

  Future<void> undoDelete(Expense e) async {
    await _repo.restoreExpense(e);
    await _refreshToday();
  }


  // ---- saving ----
  /// Returns what was saved, or null if nothing was saved.
  Future<({int amount, String category})?> save() async {
    final amount = total;
    if (amount <= 0 || _saving) return null;
    _saving = true;
    final category = categoryForSave;
    try {
      await _repo.addExpense(amountTaka: amount, category: category);
      _taps.clear();
      _selectedCategory = null; // next expense starts fresh

      // Set these BEFORE the refresh, so the single notify inside
      // _refreshToday() delivers the new summary and the new saveCount
      // together. The strip then animates from old total to new total.
      _totalBeforeSave = _summary.total;
      _saveCount++;

      await _refreshToday();
      return (amount: amount, category: category);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}