import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../state/today_state.dart';
import '../theme/app_theme.dart';

/// The user-made category being dragged, or null.
final draggingCategory = ValueNotifier<Category?>(null);

/// Long-press to lift a category.
class DraggableCategory extends StatelessWidget {
  const DraggableCategory(
      {super.key, required this.category, required this.child});
  final Category category;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LongPressDraggable<Category>(
      data: category,
      onDragStarted: () {
        HapticFeedback.mediumImpact();
        // Built-ins only swap, so they never bring up the delete bar.
        if (category.isCustom) draggingCategory.value = category;
      },
      onDragEnd: (_) => draggingCategory.value = null,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1.5),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: Text(category.emoji,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 32)),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: child),
      child: child,
    );
  }
}

/// A built-in's place in the frame. Accepts another built-in.
class CategorySlot extends StatelessWidget {
  const CategorySlot(
      {super.key,
      required this.index,
      required this.onMove,
      required this.child});
  final int index;
  final void Function(Category category, int slot) onMove;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DragTarget<Category>(
      onWillAcceptWithDetails: (d) => !d.data.isCustom && d.data.slotIndex != index,
      onAcceptWithDetails: (d) => onMove(d.data, index),
      // The whole cell catches the drop, which is easier to hit.
      builder: (_, over, _) => ColoredBox(
        color: Colors.transparent,
        child: Center(
        child: Container(
          width: 48,
          height: 48,
          foregroundDecoration: over.isEmpty
              ? null
              : ShapeDecoration(
                  color: AppColors.accent.withValues(alpha: 0.18),
                  shape: ContinuousRectangleBorder(
                    borderRadius: BorderRadius.circular(36),
                    side:
                        const BorderSide(color: AppColors.accent, width: 2.5),
                  ),
                ),
          child: child,
        ),
        ),
      ),
    );
  }
}

/// Wraps the Save button. While a category is lifted, a delete bar of the
/// same size takes its place.
class DeleteDropSlot extends StatefulWidget {
  const DeleteDropSlot({super.key, required this.child});
  final Widget child;

  @override
  State<DeleteDropSlot> createState() => _DeleteDropSlotState();
}

class _DeleteDropSlotState extends State<DeleteDropSlot> {
  @override
  void initState() {
    super.initState();
    draggingCategory.addListener(_reveal);
  }

  @override
  void dispose() {
    draggingCategory.removeListener(_reveal);
    super.dispose();
  }

  // On short screens the Save button can be scrolled out of view, so bring
  // it in when a drag starts.
  void _reveal() {
    if (draggingCategory.value == null) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 200),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  Future<void> _confirm(Category c) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => _DeleteDialog(category: c),
    );
    if (yes != true || !mounted) return;
    try {
      await context.read<TodayState>().deleteCategory(c);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Category?>(
      valueListenable: draggingCategory,
      child: widget.child,
      builder: (_, dragging, saveButton) => Stack(
        children: [
          // Hidden, not removed, so the layout and its animations stay put.
          Visibility(
            visible: dragging == null,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: saveButton!,
          ),
          if (dragging != null)
            Positioned.fill(
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: 0.85,
                  child: DragTarget<Category>(
                    onAcceptWithDetails: (d) => _confirm(d.data),
                    builder: (_, over, _) => _DeleteBar(over: over.isNotEmpty),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DeleteBar extends StatelessWidget {
  const _DeleteBar({required this.over});
  final bool over;

  @override
  Widget build(BuildContext context) {
    final color = over ? Colors.white : AppColors.danger;
    return CustomPaint(
      foregroundPainter: over ? null : const _DashedBorder(),
      child: Container(
        height: 52,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: over
              ? AppColors.danger
              : Color.alphaBlend(
                  AppColors.danger.withValues(alpha: 0.12), AppColors.card),
          borderRadius: BorderRadius.circular(14),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.delete_outline, color: color),
              const SizedBox(width: 8),
              Text(
                over ? 'Release to delete' : 'Drop to delete',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.danger
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75), const Radius.circular(14)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => false;
}

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.category});
  final Category category;

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const size = Size.fromHeight(48);
    return Dialog(
      alignment: Alignment.bottomCenter,
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Delete ${category.name}?', style: AppTheme.serif(22)),
            const SizedBox(height: 8),
            Text(
              'Your past ${category.name} expenses will stay in your history.',
              style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                        minimumSize: size, shape: shape),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                        minimumSize: size,
                        shape: shape,
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
