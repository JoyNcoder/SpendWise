import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/app_database.dart';
import 'data/expense_repository.dart';
import 'screens/today_screen.dart';
import 'state/today_state.dart';
import 'theme/app_theme.dart';
import 'services/sound_service.dart';
import 'state/calendar_state.dart';
import 'state/analysis_state.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoundService.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = ExpenseRepository(AppDatabase.instance);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TodayState(repo)..load()),
        ChangeNotifierProvider(create: (_) => CalendarState(repo)),
        ChangeNotifierProvider(create: (_) => AnalysisState(repo)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: mq.textScaler.clamp(maxScaleFactor: 1.4),
            ),
            child: child!,
          );
        },
        home: const TodayScreen(),
      ),
    );
  }
}