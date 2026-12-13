import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'planer.db');
    _db = await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE entries(
          id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT UNIQUE NOT NULL,
          item1 TEXT, item2 TEXT, item3 TEXT, item4 TEXT, item5 TEXT,
          item6 TEXT, item7 TEXT, item8 TEXT, item9 TEXT, item10 TEXT,
          mood TEXT, note TEXT, createdAt TEXT, updatedAt TEXT)''');
        await db.execute('''CREATE TABLE goals(
          id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL,
          description TEXT, category TEXT, dueDate TEXT, progress REAL NOT NULL DEFAULT 0,
          pinned INTEGER NOT NULL DEFAULT 0, completed INTEGER NOT NULL DEFAULT 0, createdAt TEXT)''');
        await db.execute('''CREATE TABLE tasks(
          id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL,
          title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0,
          createdAt TEXT NOT NULL)''');
        await db.execute('CREATE INDEX tasks_day_idx ON tasks(day)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          for (var i = 6; i <= 10; i++) {
            await db.execute('ALTER TABLE entries ADD COLUMN item$i TEXT');
          }
          await db.execute('''CREATE TABLE tasks(
            id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL,
            title TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0,
            createdAt TEXT NOT NULL)''');
          await db.execute('CREATE INDEX tasks_day_idx ON tasks(day)');
        }
      },
    );
    return _db!;
  }

  Future<List<Map<String, dynamic>>> entries() async =>
      (await database).query('entries', orderBy: 'day DESC');

  Future<Map<String, dynamic>?> entry(String day) async {
    final r = await (await database).query('entries', where: 'day=?', whereArgs: [day], limit: 1);
    return r.isEmpty ? null : r.first;
  }

  Future<void> saveEntry(Map<String, dynamic> row) async =>
      (await database).insert('entries', row, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<Map<String, dynamic>>> goals({bool activeOnly = false}) async =>
      (await database).query('goals', where: activeOnly ? 'completed=0' : null, orderBy: 'pinned DESC, createdAt DESC');

  Future<void> saveGoal(Map<String, dynamic> row) async => (await database).insert('goals', row);
  Future<void> updateGoal(int id, Map<String, dynamic> row) async =>
      (await database).update('goals', row, where: 'id=?', whereArgs: [id]);
  Future<void> deleteGoal(int id) async => (await database).delete('goals', where: 'id=?', whereArgs: [id]);

  Future<List<Map<String, dynamic>>> tasksForDay(String day) async =>
      (await database).query('tasks', where: 'day=?', whereArgs: [day], orderBy: 'id ASC');

  Future<void> addTask(String day, String title) async => (await database).insert('tasks', {
    'day': day, 'title': title, 'done': 0, 'createdAt': DateTime.now().toIso8601String(),
  });

  Future<void> setTaskDone(int id, bool done) async =>
      (await database).update('tasks', {'done': done ? 1 : 0}, where: 'id=?', whereArgs: [id]);

  Future<void> deleteTask(int id) async =>
      (await database).delete('tasks', where: 'id=?', whereArgs: [id]);

  Future<List<Map<String, dynamic>>> tasksBetween(String start, String end) async =>
      (await database).query('tasks', where: 'day>=? AND day<=?', whereArgs: [start, end], orderBy: 'day ASC, id ASC');
}
