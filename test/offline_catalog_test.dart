import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipustaka_mobile_modul13_707012400054/catalog/catalog_cubit.dart';
import 'package:sipustaka_mobile_modul13_707012400054/catalog/catalog_repository.dart';
import 'package:sipustaka_mobile_modul13_707012400054/models/book.dart';
import 'package:sipustaka_mobile_modul13_707012400054/offline/local_cache.dart';
import 'package:sipustaka_mobile_modul13_707012400054/offline/theme_cubit.dart';

class MemoryCache implements CacheStore {
  final rows = <String, List<Map<String, dynamic>>>{};
  final times = <String, DateTime>{};
  final settings = <String, String>{};
  @override
  Future<List<Map<String, dynamic>>> read(String table) async => rows[table] ?? [];
  @override
  Future<void> replace(String table, List<Map<String, dynamic>> data) async {
    rows[table] = data;
    times[table] = DateTime.now();
  }
  @override
  Future<DateTime?> lastSync(String table) async => times[table];
  @override
  Future<String?> setting(String key) async => settings[key];
  @override
  Future<void> setSetting(String key, String value) async => settings[key] = value;
}

class FakeConnection extends ConnectionStatus {
  bool online = false;
  final events = StreamController<bool>.broadcast();
  @override
  Future<bool> current() async => online;
  @override
  Stream<bool> get changes => events.stream;
}

class FakeCatalog extends CatalogRepository {
  int calls = 0;
  @override
  Future<List<Book>> books() async {
    calls++;
    return [Book(id: 2, judul: 'Baru', penulis: 'A', penerbit: 'B', tahunTerbit: 2025, stok: 1)];
  }
}

class UnavailableCatalog extends CatalogRepository {
  @override
  Future<List<Book>> books() async => throw Exception('Server tidak tersedia');
}

void main() {
  test('tema disimpan dan dipulihkan', () async {
    final cache = MemoryCache();
    final first = OfflineThemeCubit(cache: cache);
    await first.toggle();
    expect(await cache.setting('theme'), 'dark');
    await first.close();
    final second = OfflineThemeCubit(cache: cache);
    await second.restore();
    expect(second.state, ThemeMode.dark);
    await second.close();
  });

  test('cache tetap tersedia saat server gagal', () async {
    final cache = MemoryCache();
    await cache.replace('books', [
      Book(id: 1, judul: 'Lama', penulis: 'A', penerbit: 'B', tahunTerbit: 2024, stok: 2).toMap()
    ]);
    final connection = FakeConnection()..online = true;
    final cubit = CatalogCubit(UnavailableCatalog(), cache: cache, connection: connection);
    await cubit.start();
    expect(cubit.state.books.single.judul, 'Lama');
    expect(cubit.state.error, isNotNull);
    await cubit.close();
    await connection.events.close();
  });
  test('menampilkan cache saat offline dan menyinkronkan saat tersambung', () async {
    final cache = MemoryCache();
    await cache.replace('books', [
      Book(id: 1, judul: 'Lama', penulis: 'A', penerbit: 'B', tahunTerbit: 2024, stok: 2).toMap()
    ]);
    final connection = FakeConnection();
    final api = FakeCatalog();
    final cubit = CatalogCubit(api, cache: cache, connection: connection);
    await cubit.start();
    expect(cubit.state.online, false);
    expect(cubit.state.books.single.judul, 'Lama');
    expect(api.calls, 0);
    final synced = cubit.stream.firstWhere((state) => state.online == true && state.books.first.judul == 'Baru');
    connection.online = true;
    connection.events.add(true);
    await synced;
    expect((await cache.read('books')).single['judul'], 'Baru');
    await cubit.close();
    await connection.events.close();
  });
}
