import 'package:flutter/material.dart';

import '../debug/debug_tools.dart';
import '../services/app_clock.dart';
import '../state/today_state.dart';
import '../theme/app_theme.dart';

Future<void> showDebugSheet(BuildContext context, TodayState state) {
  final messenger = ScaffoldMessenger.of(context);
  final tools = DebugTools(state.repo);

  void toast(String msg) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.card,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Debug', style: AppTheme.serif(22)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.science_outlined),
            title: const Text('Seed test data'),
            onTap: () async {
              Navigator.pop(sheetContext);
              await tools.seed();
              await state.load();
              toast('Test data added');
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined),
            title: const Text('Wipe test data'),
            onTap: () async {
              Navigator.pop(sheetContext);
              final n = await tools.wipe();
              await state.load();
              toast('Removed $n test rows');
            },
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Set fake date'),
            onTap: () async {
              Navigator.pop(sheetContext);
              final now = AppClock.now();
              final date = await showDatePicker(
                context: context,
                initialDate: now,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (date == null || !context.mounted) return;
              final time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(now),
              );
              if (time == null) return;
              DebugTools.setFakeNow(DateTime(
                  date.year, date.month, date.day, time.hour, time.minute));
              await state.load();
              toast('Fake date set');
            },
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Back to real time'),
            onTap: () async {
              Navigator.pop(sheetContext);
              DebugTools.resetClock();
              await state.load();
              toast('Clock reset');
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}