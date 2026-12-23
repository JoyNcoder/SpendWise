import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/today_state.dart';
import '../theme/app_theme.dart';
import '../widgets/frame_grid.dart';
import '../widgets/category_drag.dart';
import '../widgets/type_it_dialog.dart';
import '../widgets/today_sheet.dart';
import '../widgets/save_burst.dart';
import '../services/sound_service.dart';
import '../theme/note_colors.dart';
import '../services/app_clock.dart';
import 'calendar_screen.dart';
import 'help_screen.dart';
import 'new_category_screen.dart';
import 'analysis_screen.dart';
import '../state/analysis_state.dart';
import '../state/calendar_state.dart';
import '../utils/format.dart';

import 'package:flutter/foundation.dart' show kDebugMode;
import '../widgets/debug_sheet.dart';

// STEP 10: polish. Adds a scroll fallback for short screens, flexible
// heights for large fonts, chip minimum width and auto-scroll, the
// "This expense" label, and screen reader labels.
//
// SAVE ANIMATION: the Save button turns into a "Saved" state for 2 seconds,
// a burst of lines pops out around it, and the "Today so far" strip zooms
// once while its total rolls up. The old SnackBar is gone.

TextStyle _inter({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.text,
  double height = 1.2,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

// Fraunces has tall default line metrics, so pin the line height.
TextStyle _serif(double size, {Color color = AppColors.text}) =>
    AppTheme.serif(size, color: color).copyWith(height: 1.0);

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen>
    with TickerProviderStateMixin {
  // ---- save animation ----
  static const _savedDuration = Duration(milliseconds: 1300);
  static const _burstDelay = Duration(milliseconds: 180);

  bool _saved = false;
  String _savedMessage = '';
  Timer? _savedTimer;
  Timer? _burstDelayTimer;

  // 600 ms burst. Stays at 0 (nothing drawn) until a save.
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  // Multiplier for the burst. 1 = visible. Runs 1 -> 0 in 150 ms when the
  // user interrupts the Saved state while lines are still showing.
  late final AnimationController _burstFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
    value: 1.0,
  );

  @override
  void dispose() {
    _savedTimer?.cancel();
    _burstDelayTimer?.cancel();
    _burst.dispose();
    _burstFade.dispose();
    super.dispose();
  }

  Future<void> _onSavePressed(TodayState s) async {
    // Show the Saved look right away. Otherwise, between the database write
    // finishing (taps now empty) and this method continuing, the button
    // would flash gray for a frame.
    setState(() => _saved = true);
    try {
      final result = await s.save();
      if (!mounted) return;
      if (result == null) {
        setState(() => _saved = false);
        return;
      }
      // playSave already includes the haptic.
      SoundService.instance.playSave(enabled: s.soundOn);
      _startSaved('Saved Tk ${result.amount} under ${result.category}');
    } catch (_) {
      if (mounted) setState(() => _saved = false);
      rethrow;
    }
  }

  void _startSaved(String message) {
    _savedTimer?.cancel();
    _burstDelayTimer?.cancel();
    final reduce = MediaQuery.of(context).disableAnimations;

    setState(() {
      _saved = true;
      _savedMessage = message;
    });

    if (!reduce) {
      _burstFade.value = 1.0;
      _burst.value = 0.0; // stops a burst that is still running
      _burstDelayTimer = Timer(_burstDelay, () {
        if (mounted) _burst.forward(from: 0);
      });
    }

    _savedTimer = Timer(_savedDuration, () {
      if (mounted) setState(() => _saved = false);
    });
  }

  /// Interrupt rule: leave the Saved state at once. Call this in the same
  /// handler that adds the tap, so the button goes straight to "Save Tk N"
  /// and never shows the gray state. The strip animation is NOT stopped.
  void _endSaved() {
    if (!_saved) return;
    _savedTimer?.cancel();
    _burstDelayTimer?.cancel();
    if (_burst.isAnimating) _burstFade.reverse();
    setState(() => _saved = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<TodayState>();
    final reduce = MediaQuery.of(context).disableAnimations;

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
          child: Column(
            children: [
              // The content scrolls only when the screen is too short for it
              // (small phones, large fonts). On the Narzo 50 it stays still.
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 18),
                      _TopBar(
                        date: formatDate(AppClock.now()),
                        soundOn: s.soundOn,
                        onToggleSound: s.toggleSound,
                        onDebug:
                        kDebugMode ? () => showDebugSheet(context, s) : null,
                        onAnalysis: () async {
                          final analysis = context.read<AnalysisState>();
                          await analysis.load();
                          if (!context.mounted) return;
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const AnalysisScreen()),
                          );
                        },
                        onCalendar: () async {
                          final cal = context.read<CalendarState>();
                          await cal.showCurrentMonth();
                          if (!context.mounted) return;
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const CalendarScreen()),
                          );
                          s.refresh();
                        },
                      ),
                      const SizedBox(height: 4),
                      _RunningTotal(total: s.total),
                      const SizedBox(height: 8),
                      _ChipsRow(
                        taps: s.taps,
                        onRemove: s.removeTapAt,
                        onClear: s.clear,
                      ),
                      const SizedBox(height: 8),
                      _HintLine(category: s.categoryForSave),
                      const SizedBox(height: 8),
                      FrameGrid(
                        categories: s.categories,
                        selectedCategory: s.categoryForSave,
                        onCategory: (name) {
                          SoundService.instance
                              .playCategory(enabled: s.soundOn);
                          s.selectCategory(name);
                        },
                        onPlus: (slot) => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => NewCategoryScreen(slotIndex: slot)),
                        ),
                        onMove: s.moveCategory,
                        onNote: (v) {
                          _endSaved();
                          SoundService.instance
                              .playNote(v, enabled: s.soundOn);
                          s.addTap(v);
                        },
                        onUndo: s.undo,
                        onTypeIt: () async {
                          final amount = await showTypeItDialog(context);
                          if (!mounted || amount == null) return;
                          _endSaved();
                          s.addTypedAmount(amount);
                        },
                      ),
                      const SizedBox(height: 8),
                      DeleteDropSlot(
                        child: _SaveButton(
                          total: s.total,
                          enabled: s.canSave,
                          saved: _saved,
                          savedMessage: _savedMessage,
                          animate: !reduce,
                          burst: _burst,
                          burstFade: _burstFade,
                          onPressed: () => _onSavePressed(s),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              _TodayStrip(
                total: s.summary.total,
                count: s.summary.count,
                saveCount: s.saveCount,
                animate: !reduce,
                onTap: () => showTodaySheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.date,
    required this.soundOn,
    required this.onToggleSound,
    required this.onAnalysis,
    required this.onCalendar,
    this.onDebug,
  });

  final String date;
  final bool soundOn;
  final VoidCallback onToggleSound;
  final VoidCallback onAnalysis;
  final VoidCallback onCalendar;
  final VoidCallback? onDebug;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Optical nudge: the serif "T" has side padding, so shift
                // the title 2 dp left to line up with the pill below it.
                GestureDetector(
                  onLongPress: onDebug,
                  child: Transform.translate(
                    offset: const Offset(2, 0),
                    child: Text('Today', style: _serif(30)),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.datePill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  // Shrinks on narrow phones, now that there are 4 buttons.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      date,
                      style: _inter(size: 13, weight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _IconBtn(
            icon: Icons.help_outline,
            label: 'How it works',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HelpScreen()),
            ),
          ),
          _IconBtn(
            icon: soundOn ? Icons.volume_up_outlined : Icons.volume_off_outlined,
            label: soundOn ? 'Turn sound off' : 'Turn sound on',
            onPressed: onToggleSound,
          ),
          _IconBtn(
            icon: Icons.query_stats,
            label: 'Analytics',
            onPressed: onAnalysis,
          ),
          _IconBtn(
            icon: Icons.calendar_month_outlined,
            label: 'Look back',
            onPressed: onCalendar,
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // The tooltip also serves as the screen reader label, so no extra
    // Semantics wrapper is needed.
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(icon, color: AppColors.text, size: 26),
      ),
    );
  }
}

class _RunningTotal extends StatelessWidget {
  const _RunningTotal({required this.total});
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'This expense, $total taka',
      liveRegion: true,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 17),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('Tk', style: _serif(24, color: AppColors.accent)),
              const SizedBox(width: 8),
              Text('$total', style: _serif(60, color: AppColors.accent)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipsRow extends StatefulWidget {
  const _ChipsRow({
    required this.taps,
    required this.onRemove,
    required this.onClear,
  });

  final List<int> taps;
  final ValueChanged<int> onRemove;
  final VoidCallback onClear;

  @override
  State<_ChipsRow> createState() => _ChipsRowState();
}

class _ChipsRowState extends State<_ChipsRow> {
  final _controller = ScrollController();

  @override
  void didUpdateWidget(_ChipsRow old) {
    super.didUpdateWidget(old);
    // Keep the newest chip in view so Undo never removes one you can't see.
    if (widget.taps.length > old.taps.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_controller.hasClients) return;
        _controller.animateTo(
          _controller.position.maxScrollExtent,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taps = widget.taps;
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: taps.isEmpty
                ? Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'How much did you spend?',
                style: _inter(size: 15, color: AppColors.textMuted),
              ),
            )
                : ListView.separated(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              itemCount: taps.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Semantics(
                button: true,
                label: 'Remove ${taps[i]} taka',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onRemove(i),
                  child: Center(
                    child: Container(
                      height: 36,
                      constraints: const BoxConstraints(minWidth: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: kNoteStyles[taps[i]]?.bg ?? AppColors.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: kNoteStyles[taps[i]]?.accent ??
                                AppColors.border,
                            width: 1.5),
                      ),
                      child: Text('${taps[i]}',
                          style: _inter(weight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: widget.onClear,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.accent,
            ),
            child: Text('Clear',
                style:
                _inter(weight: FontWeight.w600, color: AppColors.accent)),
          ),
        ],
      ),
    );
  }
}

class _HintLine extends StatelessWidget {
  const _HintLine({required this.category});
  final String category;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 24),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: category,
                  style: _inter(
                    size: 16,
                    weight: FontWeight.w600,
                    color: AppColors.pick,
                  ),
                ),
                TextSpan(
                  text: ' is picked.',
                  style: _inter(size: 16, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Save button. Three looks, all the same size (85% width, 52 dp):
///   - saved:    card fill, 2 px accent border, check icon + "Saved"
///   - enabled:  accent fill, white "Save Tk N"
///   - disabled: gray, "Tap an amount to start"
/// Saved wins over disabled, so the button never turns gray right after a
/// save. Fill and border animate over 300 ms; the label cross-fades.
class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.total,
    required this.enabled,
    required this.saved,
    required this.savedMessage,
    required this.animate,
    required this.burst,
    required this.burstFade,
    required this.onPressed,
  });

  final int total;
  final bool enabled;
  final bool saved;
  final String savedMessage;
  final bool animate;
  final Animation<double> burst;
  final Animation<double> burstFade;
  final VoidCallback onPressed;

  static const _radius = 14.0;

  @override
  Widget build(BuildContext context) {
    final changeTime =
    animate ? const Duration(milliseconds: 300) : Duration.zero;
    final fadeTime =
    animate ? const Duration(milliseconds: 200) : Duration.zero;

    final canPress = enabled && !saved;

    final Color fill = saved
        ? AppColors.card
        : (enabled ? AppColors.accent : AppColors.disabledBg);

    // Border is always present (same width rules) so it can animate.
    final Border border = saved
        ? Border.all(color: AppColors.accent, width: 2)
        : (enabled
        ? Border.all(color: AppColors.accent.withValues(alpha: 0), width: 0)
        : Border.all(
        color: AppColors.border.withValues(alpha: 0.3), width: 1));

    final Widget label;
    if (saved) {
      label = FittedBox(
        key: const ValueKey('saved'),
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline, size: 26, color: AppColors.accent),
            const SizedBox(width: 2),
            Text(
              'Saved',
              maxLines: 1,
              style: _inter(
                  size: 21, weight: FontWeight.w700, color: AppColors.accent),
            ),
          ],
        ),
      );
    } else if (enabled) {
      label = FittedBox(
        key: const ValueKey('save'),
        fit: BoxFit.scaleDown,
        child: Text(
          'Save Tk $total',
          maxLines: 1,
          style: _inter(
              size: 21, weight: FontWeight.w700, color: Colors.white),
        ),
      );
    } else {
      label = FittedBox(
        key: const ValueKey('idle'),
        fit: BoxFit.scaleDown,
        child: Text(
          'Tap an amount to start',
          maxLines: 1,
          style: _inter(
              size: 21,
              weight: FontWeight.w700,
              color: AppColors.disabledText),
        ),
      );
    }

    final semanticLabel = saved
        ? savedMessage
        : (enabled ? 'Save Tk $total' : 'Tap an amount to start');

    final button = Semantics(
      button: true,
      enabled: canPress,
      // Only announce while Saved, so "Saved Tk 537 under Food" is read out
      // but the return to normal is silent.
      liveRegion: saved,
      label: semanticLabel,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: changeTime,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(_radius),
          border: border,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(_radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: canPress ? onPressed : null,
            borderRadius: BorderRadius.circular(_radius),
            splashColor: Colors.white.withValues(alpha: 0.2),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: AnimatedSwitcher(
                  duration: fadeTime,
                  child: label,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Center(
      child: FractionallySizedBox(
        widthFactor: 0.85,
        child: SaveBurst(
          animation: burst,
          fade: burstFade,
          cornerRadius: _radius,
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: canPress ? PressScale(child: button) : button,
          ),
        ),
      ),
    );
  }
}

/// "Today so far" strip. On a save (saveCount goes up) the total zooms
/// 1.0 -> 1.3 -> 1.0 in one flow (1000 ms), the strip flashes, and the
/// number rolls from the old total to the new one (first 650 ms).
/// It does not animate on first load or on other changes.
class _TodayStrip extends StatefulWidget {
  const _TodayStrip({
    required this.total,
    required this.count,
    required this.saveCount,
    required this.animate,
    required this.onTap,
  });

  final int total;
  final int count;
  final int saveCount;
  final bool animate;
  final VoidCallback onTap;

  @override
  State<_TodayStrip> createState() => _TodayStripState();
}

class _TodayStripState extends State<_TodayStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  // Number roll: first 650 ms, ease-out.
  late final Animation<double> _roll = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
  );

  // 0 -> 1 (peak at 450 ms) -> 0. Drives both the zoom and the flash.
  late final Animation<double> _pulse = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: 1.0)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 0.0)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 55,
    ),
  ]).animate(_c);

  int _rollFrom = 0;
  int _countFrom = 0;

  /// The number to show right now. While the animation runs it is between
  /// [_rollFrom] and the real total; otherwise it is the real total.
  int _shownTotal(int target) => _c.isAnimating
      ? (_rollFrom + (target - _rollFrom) * _roll.value).round()
      : target;

  /// The count switches to the new value when the roll ends.
  int _shownCount(int target) =>
      _c.isAnimating && _roll.value < 1.0 ? _countFrom : target;

  @override
  void didUpdateWidget(_TodayStrip old) {
    super.didUpdateWidget(old);
    if (widget.saveCount != old.saveCount && widget.animate) {
      // If a roll is still running, continue from the number on screen.
      final from = _shownTotal(old.total);
      final countFrom = _shownCount(old.count);
      _rollFrom = from;
      _countFrom = countFrom;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Screen readers get the final numbers, never the rolling ones.
    final finalCountLabel =
        '${widget.count} ${widget.count == 1 ? 'expense' : 'expenses'}';

    return Semantics(
      button: true,
      label:
      'Today so far, ${widget.total} taka, $finalCountLabel. Open list',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final pulse = _pulse.value;
          final scale = 1.0 + 0.3 * pulse;
          final shownTotal = _shownTotal(widget.total);
          final shownCount = _shownCount(widget.count);
          final countLabel =
              '$shownCount ${shownCount == 1 ? 'expense' : 'expenses'}';

          return Material(
            color: Color.lerp(AppColors.strip, AppColors.savedFlash, pulse)!,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(20)),
              side: BorderSide(
                color: AppColors.accent.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: InkWell(
              onTap: widget.onTap,
              child: SizedBox(
                height: 70,
                child: Stack(
                  children: [
                    // Handle pill
                    Positioned(
                      top: 6,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.textMuted.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    // Three equal zones, so the middle one is truly centered
                    Positioned.fill(
                      top: 14,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Today so far',
                                    maxLines: 1,
                                    style: _inter(
                                        size: 15, color: AppColors.textMuted),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Center(
                                // Only the total zooms, not the whole strip.
                                child: Transform.scale(
                                  scale: scale,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${formatTaka(shownTotal)} Tk',
                                      maxLines: 1,
                                      style: _serif(25),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        countLabel,
                                        maxLines: 1,
                                        style: _inter(
                                            size: 15,
                                            color: AppColors.textMuted,
                                            weight: FontWeight.w600),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.keyboard_arrow_up,
                                          size: 22,
                                          color: AppColors.textMuted),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}