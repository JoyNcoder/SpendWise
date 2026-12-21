import 'dart:math';

import '../data/expense_repository.dart';
import '../models/category.dart';
import '../services/app_clock.dart';

/// Debug helpers. Only reachable when kDebugMode is true.
class DebugTools {
  DebugTools(this._repo);
  final ExpenseRepository _repo;
  final _rng = Random();

  static const _amounts = [20, 30, 40, 50, 80, 100, 120, 150, 200, 350];

  String _cat() =>
      defaultCategories[_rng.nextInt(defaultCategories.length)].name;

  Future<void> _add(DateTime at, int amount) async {
    await _repo.addExpense(
      amountTaka: amount,
      category: _cat(),
      at: at,
      isTest: true,
    );
  }

  DateTime _randomTime(int y, int m, int d) =>
      DateTime(y, m, d, 8 + _rng.nextInt(14), _rng.nextInt(60));

  Future<void> _normalDay(int y, int m, int d) async {
    final n = 1 + _rng.nextInt(4);
    for (var i = 0; i < n; i++) {
      await _add(_randomTime(y, m, d), _amounts[_rng.nextInt(_amounts.length)]);
    }
  }

  /// Seeds the current month (past days only) and the month before it.
  Future<void> seed() async {
    final now = AppClock.now();

    // ---- current month: ~15 past days, one huge, one tiny ----
    final days = [for (var d = 1; d < now.day; d++) d]..shuffle(_rng);
    final picked = days.take(15).toList();
    for (var i = 0; i < picked.length; i++) {
      final d = picked[i];
      if (i == 0) {
        for (var k = 0; k < 3; k++) {
          await _add(_randomTime(now.year, now.month, d), 3000 + _rng.nextInt(3000));
        }
      } else if (i == 1) {
        await _add(_randomTime(now.year, now.month, d), 10);
      } else {
        await _normalDay(now.year, now.month, d);
      }
    }

    // ---- previous month: edge cases on fixed days + random days ----
    final prev = DateTime(now.year, now.month - 1);
    final y = prev.year, m = prev.month;
    final daysInPrev = DateTime(y, m + 1, 0).day;

    await _add(DateTime(y, m, 5, 23, 59), 111); // 11:59 PM -> day 5
    await _add(DateTime(y, m, 6, 0, 1), 222); //   12:01 AM -> day 6
    for (var i = 0; i < 32; i++) {
      // day 7: 30+ expenses
      await _add(_randomTime(y, m, 7), 10 + _rng.nextInt(41));
    }
    await _add(_randomTime(y, m, 8), 75); // day 8: exactly 1

    final others = [
      for (var d = 1; d <= daysInPrev; d++)
        if (d < 5 || d > 8) d
    ]..shuffle(_rng);
    for (final d in others.take(12)) {
      await _normalDay(y, m, d);
    }
  }

  Future<int> wipe() => _repo.wipeTestData();

  /// Makes the app think it is [fake] right now. The clock keeps ticking.
  static void setFakeNow(DateTime fake) {
    final offset = fake.difference(DateTime.now());
    AppClock.now = () => DateTime.now().add(offset);
  }

  static void resetClock() => AppClock.now = DateTime.now;
}