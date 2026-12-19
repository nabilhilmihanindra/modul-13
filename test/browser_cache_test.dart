import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipustaka_mobile_modul13_707012400054/offline/local_cache.dart';

void main() {
  test('penyimpanan browser menyimpan snapshot dan pengaturan', () async {
    final cache = LocalCache.instance;
    await cache.replace('books', [
      {'id': 17, 'nama': 'Contoh'}
    ]);
    expect((await cache.read('books')).single['nama'], 'Contoh');
    expect(await cache.lastSync('books'), isNotNull);
    await cache.setSetting('test_theme', 'dark');
    expect(await cache.setting('test_theme'), 'dark');
  }, skip: !kIsWeb);
}
