import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class CacheBackend {
  static const tables = ['books', 'loans'];
  Future<Database>? _database;
  Future<Database> get database => _database ??= _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'sipustaka13.db');
    return openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      for (final table in tables) {
        await db.execute('CREATE TABLE $table (id INTEGER PRIMARY KEY, position INTEGER NOT NULL, data TEXT NOT NULL)');
      }
    });
  }

  void _check(String table) {
    if (!tables.contains(table)) throw ArgumentError.value(table, 'table');
  }

  Future<List<Map<String, dynamic>>> read(String table) async {
    _check(table);
    final db = await database;
    final rows = await db.query(table, orderBy: 'position ASC');
    return rows.map((row) => Map<String, dynamic>.from(jsonDecode(row['data'] as String) as Map)).toList();
  }

  Future<void> replace(String table, List<Map<String, dynamic>> rows) async {
    _check(table);
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(table);
      final batch = txn.batch();
      for (var i = 0; i < rows.length; i++) {
        batch.insert(table, {'id': int.parse(rows[i]['id'].toString()), 'position': i, 'data': jsonEncode(rows[i])});
      }
      batch.insert('settings', {'key': 'sync_$table', 'value': DateTime.now().toIso8601String()},
          conflictAlgorithm: ConflictAlgorithm.replace);
      await batch.commit(noResult: true);
    });
  }

  Future<String?> setting(String key) async {
    final db = await database;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
