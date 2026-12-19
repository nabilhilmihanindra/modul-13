import 'package:connectivity_plus/connectivity_plus.dart';
import 'cache_native.dart' if (dart.library.js_interop) 'cache_web.dart' as backend;

abstract interface class CacheStore {
  Future<List<Map<String, dynamic>>> read(String table);
  Future<void> replace(String table, List<Map<String, dynamic>> rows);
  Future<String?> setting(String key);
  Future<void> setSetting(String key, String value);
  Future<DateTime?> lastSync(String table);
}

class LocalCache implements CacheStore {
  static final instance = LocalCache._();
  LocalCache._();
  final _backend = backend.CacheBackend();

  @override
  Future<List<Map<String, dynamic>>> read(String table) => _backend.read(table);
  @override
  Future<void> replace(String table, List<Map<String, dynamic>> rows) => _backend.replace(table, rows);
  @override
  Future<String?> setting(String key) => _backend.setting(key);
  @override
  Future<void> setSetting(String key, String value) => _backend.setSetting(key, value);
  @override
  Future<DateTime?> lastSync(String table) async {
    final value = await setting('sync_$table');
    return value == null ? null : DateTime.tryParse(value);
  }
}

class ConnectionStatus {
  final Connectivity connectivity;
  ConnectionStatus({Connectivity? connectivity}) : connectivity = connectivity ?? Connectivity();

  bool _online(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  Future<bool> current() async => _online(await connectivity.checkConnectivity());
  Stream<bool> get changes => connectivity.onConnectivityChanged.map(_online).distinct();
}
