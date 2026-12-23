import 'package:sqflite/sqflite.dart';

import '../models/category.dart';
import '../models/expense.dart';
import '../services/app_clock.dart';
import '../utils/date_range.dart';
import 'app_database.dart';

/// The ONLY place that builds day keys: 'yyyy-MM-dd' in local time.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';

class DaySummary {
  final int total;
  final int count;
  const DaySummary({required this.total, required this.count});
}

class CategoryTotal {
  final String category;
  final int total;
  final int count;
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
  });

  @override
  String toString() => '$category: Tk $total ($count)';
}

class ExpenseRepository {
  ExpenseRepository(this._appDb);
  final AppDatabase _appDb;

  /// Debug only: removes seeded rows. Real expenses are never touched.
  Future<int> wipeTestData() async {
    final db = await _appDb.database;
    return db.delete('expenses', where: 'is_test = 1');
  }

  Future<void> addCategory({
    required String name,
    required String emoji,
    required int slotIndex,
  }) async {
    final db = await _appDb.database;
    await db.insert(
      'categories',
      Category(name: name.trim(), emoji: emoji, slotIndex: slotIndex).toMap()
        ..remove('id'),
    );
  }

  /// Swaps the category in slot [from] with the one in slot [to].
  Future<void> swapSlots(int from, int to) async {
    final db = await _appDb.database;
    await db.rawUpdate(
      'UPDATE categories SET slot_index = CASE slot_index WHEN ? THEN ? ELSE ? END '
      'WHERE slot_index IN (?, ?)',
      [from, to, from, from, to],
    );
  }

  /// Removes a user-made category (bottom row, slots 11-13). Built-ins are
  /// never touched, and neither are the expenses saved under the name.
  Future<void> deleteCategory(int id) async {
    final db = await _appDb.database;
    await db.delete('categories',
        where: 'id = ? AND slot_index >= 11', whereArgs: [id]);
  }

  Future<List<Category>> getCategories() async {
    final db = await _appDb.database;
    final rows = await db.query('categories', orderBy: 'slot_index');
    return rows.map(Category.fromMap).toList();
  }

  /// Today screen save. Uses the real (or fake) current time.
  Future<int> addExpense({
    required int amountTaka,
    required String category,
    DateTime? at,
    bool isTest = false,
  }) async {
    if (amountTaka <= 0) throw ArgumentError('Amount must be greater than 0');
    final when = at ?? AppClock.now();
    final db = await _appDb.database;
    final e = Expense(
      amountTaka: amountTaka,
      category: category,
      createdAt: when,
      dayKey: dayKey(when),
      isTest: isTest,
    );
    return db.insert('expenses', e.toMap()..remove('id'));
  }

  /// Adds to any day, at 12:00 noon of that day.
  Future<Expense> addExpenseOnDay({
    required String dayKey,
    required int amountTaka,
    required String category,
  }) async {
    if (amountTaka <= 0) throw ArgumentError('Amount must be greater than 0');
    final p = dayKey.split('-').map(int.parse).toList();
    final noon = DateTime(p[0], p[1], p[2], 12);
    final db = await _appDb.database;
    final e = Expense(
      amountTaka: amountTaka,
      category: category,
      createdAt: noon,
      dayKey: dayKey,
    );
    final id = await db.insert('expenses', e.toMap()..remove('id'));
    return Expense(
      id: id,
      amountTaka: e.amountTaka,
      category: e.category,
      createdAt: e.createdAt,
      dayKey: e.dayKey,
    );
  }

  /// Changes only amount and category, never the day or time.
  Future<void> updateExpense(
      int id, {
        required int amountTaka,
        required String category,
      }) async {
    if (amountTaka <= 0) throw ArgumentError('Amount must be greater than 0');
    final db = await _appDb.database;
    await db.update(
      'expenses',
      {'amount_taka': amountTaka, 'category': category},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteExpense(int id) async {
    final db = await _appDb.database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  /// For Undo: same id, same created_at, same day_key.
  Future<void> restoreExpense(Expense e) async {
    final db = await _appDb.database;
    await db.insert('expenses', e.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Newest first.
  Future<List<Expense>> expensesForDay(String dayKey) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'expenses',
      where: 'day_key = ?',
      whereArgs: [dayKey],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<DaySummary> summaryForDay(String dayKey) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_taka), 0) AS total, COUNT(*) AS cnt '
          'FROM expenses WHERE day_key = ?',
      [dayKey],
    );
    return DaySummary(
      total: rows.first['total'] as int,
      count: rows.first['cnt'] as int,
    );
  }

  /// dayKey -> total, only days that have expenses.
  Future<Map<String, int>> dailyTotals(String fromKey, String toKey) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      'SELECT day_key, SUM(amount_taka) AS total FROM expenses '
          'WHERE day_key BETWEEN ? AND ? GROUP BY day_key',
      [fromKey, toKey],
    );
    return {
      for (final r in rows) r['day_key'] as String: r['total'] as int,
    };
  }

  Future<int> totalForRange(String fromKey, String toKey) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_taka), 0) AS total FROM expenses '
          'WHERE day_key BETWEEN ? AND ?',
      [fromKey, toKey],
    );
    return rows.first['total'] as int;
  }


  /// One item per category that has spend, biggest first.
  /// [start] inclusive, [end] exclusive.
  Future<List<CategoryTotal>> categoryTotals(
      DateTime start, DateTime end) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      'SELECT category, SUM(amount_taka) AS total, COUNT(*) AS cnt '
          'FROM expenses '
          'WHERE created_at >= ? AND created_at < ? '
          'GROUP BY category '
          'ORDER BY total DESC, category ASC',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    return [
      for (final r in rows)
        CategoryTotal(
          category: r['category'] as String,
          total: r['total'] as int,
          count: r['cnt'] as int,
        ),
    ];
  }

  /// One category's expenses in a range, newest first.
  Future<List<Expense>> expensesForCategory(
      String category, DateTime start, DateTime end) async {
    final db = await _appDb.database;
    // "Custom" means every name that no longer has a category.
    final custom = category == customName;
    final match = custom
        ? 'category NOT IN (SELECT name FROM categories)'
        : 'category = ?';
    final rows = await db.query(
      'expenses',
      where: '$match AND created_at >= ? AND created_at < ?',
      whereArgs: [
        if (!custom) category,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  /// Oldest expense time, or null if there are none.
  Future<DateTime?> earliestExpenseDate() async {
    final db = await _appDb.database;
    final rows =
    await db.rawQuery('SELECT MIN(created_at) AS first FROM expenses');
    final v = rows.first['first'] as int?;
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }
}