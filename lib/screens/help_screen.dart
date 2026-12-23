import 'package:flutter/material.dart';

import '../models/category.dart';
import '../theme/app_theme.dart';
import '../theme/note_colors.dart';
import '../widgets/frame_grid.dart';

/// The "?" page: what each control does, with small pictures.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cats = defaultCategories;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text('How it works?', style: AppTheme.serif(22)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _HelpCard(
              title: '1. Tap the notes you spent',
              visual: [
                _note(100),
                _note(50),
                _note(20),
                const _Arrow(),
                Text('Tk 170',
                    style: AppTheme.serif(26, color: AppColors.accent)),
              ],
              tips: const [
                'They add up at the top.',
                '"Undo" removes the last note. "Type it" lets you enter any amount.',
              ],
            ),
            const _HelpCard(
              title: 'Number chips',
              visual: [_Chip(100), _Chip(50), _Chip(20)],
              tips: [
                'Each note you tap shows up as a small chip.',
                'Tap a chip to remove just that one, or "Clear" to remove them all.',
              ],
            ),
            _HelpCard(
              title: '2. Pick a category, then Save',
              visual: [
                _icon(cats[0], selected: true),
                _icon(cats[1]),
                const _Arrow(),
                const _Pill('Save Tk 170', fill: AppColors.accent),
              ],
              tips: const [
                'If you pick nothing, it is saved under Others.',
              ],
            ),
            _HelpCard(
              title: 'Move your favourites',
              visual: [
                _icon(cats[0]),
                const Icon(Icons.swap_horiz, size: 32, color: AppColors.accent),
                _icon(cats[1]),
              ],
              tips: const [
                'Hold a built-in icon, then drag it onto another to swap them.',
              ],
            ),
            _HelpCard(
              title: 'Make your own category',
              visual: [
                _picture(PlusSlot(onTap: () {})),
                const _Arrow(),
                _icon(const Category(name: 'Gym', emoji: '🏋️', slotIndex: 11)),
              ],
              tips: const [
                'Tap a "+" in the bottom row, then choose a name and an emoji.',
              ],
            ),
            const _HelpCard(
              title: 'Delete your own category',
              visual: [
                Text('🏋️', style: TextStyle(fontSize: 30)),
                _Arrow(),
                _Pill('Drop to delete',
                    fill: AppColors.danger, icon: Icons.delete_outline),
              ],
              tips: [
                'Hold it and drag it to the Save button, which turns red.',
                'Your past expenses stay, and show as ❓ Custom.',
                'Built-in categories cannot be deleted.',
              ],
            ),
            const _HelpCard(
              title: 'Today so far',
              visual: [
                _Pill('Today so far', fill: AppColors.strip, dark: true),
                _Arrow(),
                Icon(Icons.edit_outlined, size: 28, color: AppColors.accent),
                Icon(Icons.swipe, size: 30, color: AppColors.danger),
              ],
              tips: [
                'Tap the strip at the bottom to see today\'s expenses.',
                'Tap an expense to edit it. Swipe it left or right to delete it.',
              ],
            ),
            _HelpCard(
              title: 'Look back',
              visual: [
                const Icon(Icons.calendar_month_outlined,
                    size: 32, color: AppColors.text),
                const _Arrow(),
                for (var i = 0; i < 4; i++)
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.heatFills[i],
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
              tips: const [
                'The darker the day, the more you spent.',
                'Swipe the calendar to change month.',
                'Tap a past day to see its expenses. There you can tap one to edit it, swipe it to delete it, or use "Add expense" to add one you missed.',
              ],
            ),
            const _HelpCard(
              title: 'Analytics',
              visual: [
                Icon(Icons.query_stats, size: 32, color: AppColors.text),
                _Arrow(),
                Icon(Icons.bar_chart_rounded,
                    size: 40, color: AppColors.accent),
              ],
              tips: [
                'See where your money went each month.',
                'Use the arrows to change month. Tap a category in the list to see its expenses.',
              ],
            ),
            const _HelpCard(
              title: 'Sound',
              visual: [
                Icon(Icons.volume_up_outlined, size: 32, color: AppColors.text),
                Icon(Icons.volume_off_outlined, size: 32, color: AppColors.text),
              ],
              tips: ['Tap the speaker at the top to turn sounds on or off.'],
            ),
          ],
        ),
      ),
    );
  }

  /// A real app control shown as a picture: it can't be tapped.
  static Widget _picture(Widget child, {double width = 48}) => ExcludeSemantics(
    child: IgnorePointer(
      child: SizedBox(width: width, height: 48, child: child),
    ),
  );

  static Widget _note(int value) =>
      _picture(NoteButton(value: value, onTap: () {}), width: 56);

  static Widget _icon(Category c, {bool selected = false}) => _picture(
      CategoryButton(category: c, selected: selected, onTap: () {}));
}

class _HelpCard extends StatelessWidget {
  const _HelpCard(
      {required this.title, required this.visual, required this.tips});
  final String title;
  final List<Widget> visual;
  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.totalCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTheme.serif(19)),
          const SizedBox(height: 14),
          ExcludeSemantics(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: visual,
            ),
          ),
          const SizedBox(height: 14),
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(tip,
                  style: const TextStyle(
                      fontSize: 15, height: 1.4, color: AppColors.textMuted)),
            ),
        ],
      ),
    );
  }
}

/// A copy of the chips under the total.
class _Chip extends StatelessWidget {
  const _Chip(this.value);
  final int value;

  @override
  Widget build(BuildContext context) {
    final style = kNoteStyles[value]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: style.accent, width: 1.5),
      ),
      child: Text('$value',
          style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow();

  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.arrow_forward, size: 20, color: AppColors.textMuted);
}

/// A small copy of a button or bar.
class _Pill extends StatelessWidget {
  const _Pill(this.text, {required this.fill, this.icon, this.dark = false});
  final String text;
  final Color fill;
  final IconData? icon;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? AppColors.text : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration:
      BoxDecoration(color: fill, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
          ],
          Text(text,
              style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}