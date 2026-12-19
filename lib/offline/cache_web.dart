import 'dart:convert';
import 'package:web/web.dart' as web;

class CacheBackend {
  static const tables = ['books', 'loans'];
  static const prefix = 'sipustaka13_';

  void _check(String table) {
    if (!tables.contains(table)) throw ArgumentError.value(table, 'table');
  }

  Future<List<Map<String, dynamic>>> read(String table) async {
    _check(table);
    final raw = web.window.localStorage.getItem('$prefix$table');
    if (raw == null) return [];
    final snapshot = jsonDecode(raw) as Map;
    return (snapshot['rows'] as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  Future<void> replace(String table, List<Map<String, dynamic>> rows) async {
    _check(table);
    final now = DateTime.now().toIso8601String();
    web.window.localStorage.setItem('$prefix$table', jsonEncode({'rows': rows, 'synced': now}));
    await setSetting('sync_$table', now);
  }

  Future<String?> setting(String key) async =>
      web.window.localStorage.getItem('$prefix settings:$key');

  Future<void> setSetting(String key, String value) async {
    web.window.localStorage.setItem('$prefix settings:$key', value);
  }
}
