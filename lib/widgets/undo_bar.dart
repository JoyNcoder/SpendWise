import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

class UndoBar extends StatelessWidget {
  const UndoBar({super.key, required this.expense, required this.onUndo});
  final Expense? expense;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 4),
      constraints: const BoxConstraints(minHeight: 52),
      decoration: BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              expense == null
                  ? ''
                  : 'Deleted Tk ${formatTaka(expense!.amountTaka)}',
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  height: 1.2,
                  color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: onUndo,
            style: TextButton.styleFrom(
              minimumSize: const Size(64, 48),
              foregroundColor: AppColors.datePill,
            ),
            child: const Text('Undo',
                style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}