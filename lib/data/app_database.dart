import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/category.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'spendwise.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount_taka INTEGER NOT NULL,
            category TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            day_key TEXT NOT NULL,
            is_test INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('CREATE INDEX idx_expenses_day ON expenses(day_key)');
        await db.execute('''
          CREATE TABLE categories(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            emoji TEXT NOT NULL,
            slot_index INTEGER NOT NULL
          )
        ''');
        final batch = db.batch();
        for (final c in defaultCategories) {
          batch.insert('categories', c.toMap());
        }
        await batch.commit(noResult: true);
      },
    );
  }
}