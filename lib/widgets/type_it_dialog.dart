import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Asks for a whole-taka amount. Returns the amount, or null if cancelled.
/// The OK button stays disabled until the amount is above 0, so typing 0 or
/// leaving it empty never adds anything.
Future<int?> showTypeItDialog(BuildContext context) =>
    showDialog<int>(context: context, builder: (_) => const _TypeItDialog());

class _TypeItDialog extends StatefulWidget {
  const _TypeItDialog();

  @override
  State<_TypeItDialog> createState() => _TypeItDialogState();
}

class _TypeItDialogState extends State<_TypeItDialog> {
  final _controller = TextEditingController();

  int get _value => int.tryParse(_controller.text) ?? 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_value > 0) Navigator.of(context).pop(_value);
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

    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Type an amount',
        style: AppTheme.serif(22).copyWith(height: 1.1),
      ),
      content: Semantics(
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
          style: AppTheme.serif(28, color: AppColors.accent),
          decoration: InputDecoration(
            prefixText: 'Tk ',
            prefixStyle: AppTheme.serif(28, color: AppColors.accent),
            hintText: '0',
            hintStyle: AppTheme.serif(28, color: AppColors.textMuted),
            enabledBorder: inputBorder,
            focusedBorder: focusedBorder,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: AppColors.textMuted,
          ),
          child: const Text(
            'Cancel',
            style: TextStyle(
                fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        FilledButton(
          onPressed: _value > 0 ? _submit : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 48),
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFE4DFD2),
            disabledForegroundColor: AppColors.textMuted,
          ),
          child: const Text(
            'OK',
            style: TextStyle(
                fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}