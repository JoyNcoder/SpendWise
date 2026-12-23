import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/category.dart';
import '../theme/app_theme.dart';
import 'frame_grid.dart' show CategoryButton;

typedef ExpenseEditResult = ({int amount, String category});

/// Add or edit one expense. Returns null if cancelled.
/// Adding: leave [initialAmount] and [initialCategory] empty.
/// Editing: pass both, and a title like "Edit expense".
Future<ExpenseEditResult?> showExpenseEditSheet(
    BuildContext context, {
      required String title,
      required List<Category> categories,
      int? initialAmount,
      String? initialCategory,
    }) {
  return showModalBottomSheet<ExpenseEditResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ExpenseEditSheet(
      title: title,
      categories: categories,
      initialAmount: initialAmount,
      initialCategory: initialCategory,
    ),
  );
}

class _ExpenseEditSheet extends StatefulWidget {
  const _ExpenseEditSheet({
    required this.title,
    required this.categories,
    this.initialAmount,
    this.initialCategory,
  });

  final String title;
  final List<Category> categories;
  final int? initialAmount;
  final String? initialCategory;

  @override
  State<_ExpenseEditSheet> createState() => _ExpenseEditSheetState();
}

class _ExpenseEditSheetState extends State<_ExpenseEditSheet> {
  late final TextEditingController _controller;
  String? _category;

  int get _value => int.tryParse(_controller.text) ?? 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialAmount?.toString() ?? '',
    );
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_value <= 0) return;
    Navigator.of(context).pop((
    amount: _value,
    category: _category ?? 'Others',
    ));
  }

  @override
  Widget build(BuildContext context) {
    const inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppColors.border, width: 1.5),
    );
    const focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppColors.accent, width: 2),
    );

    return Padding(
      // Lifts the sheet above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Padding(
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
              Text(widget.title,
                  style: AppTheme.serif(22).copyWith(height: 1.1)),
              const SizedBox(height: 12),
              Semantics(
                label: 'Amount in taka',
                textField: true,
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(7),
                  ],
                  style: AppTheme.serif(36, color: AppColors.accent),
                  decoration: InputDecoration(
                    prefixText: 'Tk ',
                    prefixStyle: AppTheme.serif(36, color: AppColors.accent),
                    hintText: '0',
                    hintStyle: AppTheme.serif(36, color: AppColors.textMuted),
                    enabledBorder: inputBorder,
                    focusedBorder: focusedBorder,
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _save(),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in widget.categories)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: CategoryButton(
                        category: c,
                        selected: c.name == _category,
                        onTap: () => setState(() => _category = c.name),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  _category == null
                      ? 'No category picked: saved as Others.'
                      : '${shownName(_category!, widget.categories)} is picked.',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    height: 1.2,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: _value > 0 ? _save : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.disabledBg,
                    disabledForegroundColor: AppColors.disabledText,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 20,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: AppColors.textMuted,
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}