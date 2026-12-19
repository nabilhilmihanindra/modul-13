import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:sipustaka_mobile_modul13_707012400054/catalog/catalog_repository.dart';
import 'package:sipustaka_mobile_modul13_707012400054/catalog/catalog_page.dart';
import 'package:sipustaka_mobile_modul13_707012400054/catalog/catalog_loans_page.dart';

void main() {
  test('halaman katalog dan peminjaman dapat dimuat', () {
    expect(const CatalogPage(), isA<CatalogPage>());
    expect(const CatalogLoansPage(), isA<CatalogLoansPage>());
  });
  test('membaca daftar buku dari respons JSON', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, endsWith('/books'));
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 1,
              'judul': 'Algoritma',
              'penulis': 'Rina',
              'penerbit': 'Kampus',
              'tahun_terbit': 2024,
              'stok': 3,
              'cover_url': null,
            },
          ],
        }),
        200,
      );
    });
    final repository = CatalogRepository(client: client);
    final books = await repository.books();
    expect(books.single.judul, 'Algoritma');
    expect(books.single.stok, 3);
    repository.close();
  });
}
