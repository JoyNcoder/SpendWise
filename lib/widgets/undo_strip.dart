import 'package:provider/provider.dart';
import '../models/category.dart';
import '../state/today_state.dart';
import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// How long an Undo strip stays before it collapses for good.
const Duration kUndoDuration = Duration(seconds: 4);

/// Deleted expenses that still show an Undo strip in the list.
///
/// The database delete happens at once. This only remembers the expense so
/// the list can keep a strip in the row's old spot until the time is up.
class PendingDeletes {
  final Map<int, Expense> _items = {};

  bool contains(int? id) => id != null && _items.containsKey(id);

  void add(Expense e) {
    if (e.id != null) _items[e.id!] = e;
  }

  void remove(int? id) {
    if (id != null) _items.remove(id);
  }

  /// The list to show: the expenses from the state plus the pending ones, in
  /// the same order the repository uses (newest first), so each strip sits
  /// exactly where its row was. A pending expense that is still in
  /// [fromState] (the delete has not reached the state yet) is not doubled.
  List<Expense> merge(List<Expense> fromState) {
    final ids = {for (final e in fromState) e.id};
    final all = <Expense>[
      ...fromState,
      for (final e in _items.values)
        if (!ids.contains(e.id)) e,
    ];
    all.sort((a, b) {
      final t = b.createdAt.compareTo(a.createdAt);
      return t != 0 ? t : (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return all;
  }
}

/// Replaces a deleted row, in the same spot and at the same height (56 dp).
/// A thin line along the bottom drains over [kUndoDuration]. When it runs
/// out the strip folds away and [onExpired] is called. [onUndo] is called if
/// the person taps Undo.
class UndoStrip extends StatefulWidget {
  const UndoStrip({
    super.key,
    required this.expense,
    required this.onUndo,
    required this.onExpired,
  });

  final Expense expense;
  final VoidCallback onUndo;
  final VoidCallback onExpired;

  @override
  State<UndoStrip> createState() => _UndoStripState();
}

class _UndoStripState extends State<UndoStrip> with TickerProviderStateMixin {
  // The draining line (and the timer).
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: kUndoDuration,
  );

  // 1 = full height, 0 = folded away.
  late final AnimationController _size = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    value: 1.0,
  );

  // Fade-in when the strip replaces the swiped row.
  late final AnimationController _appear = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );

  bool _started = false;
  bool _done = false;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();
    _life.addStatusListener((status) {
      if (status == AnimationStatus.completed) _collapse();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduce = MediaQuery.of(context).disableAnimations;
    if (_reduce) {
      _appear.value = 1.0;
    } else {
      _appear.forward();
    }
    _life.forward();
  }

  Future<void> _collapse() async {
    if (_done || !mounted) return;
    _done = true;
    if (!_reduce) await _size.reverse();
    if (mounted) widget.onExpired();
  }

  void _undo() {
    if (_done) return;
    _done = true;
    _life.stop(); // never expire while the restore is running
    widget.onUndo();
  }

  @override
  void dispose() {
    _appear.dispose();
    _life.dispose();
    _size.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.expense;
    final text = 'Deleted Tk ${formatTaka(e.amountTaka)} · ${shownName(e.category, context.read<TodayState>().categories)}';


    return FadeTransition(
      opacity: _appear,
      child: SizeTransition(
        sizeFactor: _size,
        alignment: Alignment.topCenter,
        child: Padding(
          // 4 + 48 + 4 = 56, the same height as an expense row, so nothing
          // jumps when a row turns into a strip.
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            height: 48,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.datePill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 14),
                          child: Semantics(
                            liveRegion: true,
                            label: '$text. Undo is available for '
                                '${kUndoDuration.inSeconds} seconds.',
                            excludeSemantics: true,
                            child: Text(
                              text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                height: 1.2,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _undo,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(72, 48),
                          foregroundColor: AppColors.accent,
                        ),
                        child: const Text(
                          'Undo',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Countdown line. Skipped when system animations are off.
                if (!_reduce)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 3,
                    child: ExcludeSemantics(
                      child: AnimatedBuilder(
                        animation: _life,
                        builder: (context, _) => Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: 1.0 - _life.value,
                            child: const ColoredBox(color: AppColors.accent),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}