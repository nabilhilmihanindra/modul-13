import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book.dart';
import '../models/loan.dart';
import '../config/api_config.dart';

class CoverData {
  final String name;
  final List<int> bytes;
  const CoverData(this.name, this.bytes);
}

class CatalogRepository {
  final http.Client client;
  CatalogRepository({http.Client? client}) : client = client ?? http.Client();

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}/$path');

  dynamic _decode(http.Response response) {
    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body is Map
            ? body['message'] ?? 'HTTP ${response.statusCode}'
            : 'HTTP ${response.statusCode}',
      );
    }
    return body;
  }

  List<dynamic> _list(dynamic body) {
    final value = body is Map ? body['data'] : body;
    if (value is! List) throw const FormatException('Daftar data tidak valid');
    return value;
  }

  Future<List<Book>> books() async => _list(
    _decode(
      await client.get(_uri('books'), headers: {'Accept': 'application/json'}),
    ),
  ).map((e) => Book.fromJson(Map<String, dynamic>.from(e))).toList();

  Future<List<Loan>> loans() async => _list(
    _decode(
      await client.get(_uri('loans'), headers: {'Accept': 'application/json'}),
    ),
  ).map((e) => Loan.fromJson(Map<String, dynamic>.from(e))).toList();

  Future<void> saveBook(
    Map<String, String> fields, {
    int? id,
    CoverData? cover,
  }) async {
    final uri = _uri(id == null ? 'books' : 'books/$id');
    if (cover != null) {
      final request = http.MultipartRequest('POST', uri)
        ..headers['Accept'] = 'application/json'
        ..fields.addAll(fields)
        ..files.add(
          http.MultipartFile.fromBytes(
            'cover',
            cover.bytes,
            filename: cover.name,
          ),
        );
      if (id != null) request.fields['_method'] = 'PATCH';
      _decode(await http.Response.fromStream(await client.send(request)));
      return;
    }
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    _decode(
      id == null
          ? await client.post(uri, headers: headers, body: jsonEncode(fields))
          : await client.patch(uri, headers: headers, body: jsonEncode(fields)),
    );
  }

  Future<void> deleteBook(int id) async {
    _decode(
      await client.delete(
        _uri('books/$id'),
        headers: {'Accept': 'application/json'},
      ),
    );
  }

  Future<void> borrow(int id) async {
    _decode(
      await client.post(
        _uri('loans'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'book_id': id}),
      ),
    );
  }

  Future<void> returnLoan(int id) async {
    _decode(
      await client.patch(
        _uri('loans/$id'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'status': 'Dikembalikan'}),
      ),
    );
  }

  Future<void> deleteLoan(int id) async {
    _decode(
      await client.delete(
        _uri('loans/$id'),
        headers: {'Accept': 'application/json'},
      ),
    );
  }

  void close() => client.close();
}
