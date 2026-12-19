import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/book.dart';
import '../offline/local_cache.dart';
import 'catalog_repository.dart';

class CatalogState {
  final List<Book> books;
  final bool loading;
  final bool syncing;
  final bool? online;
  final DateTime? lastSync;
  final String? error;
  const CatalogState({
    this.books = const [],
    this.loading = false,
    this.syncing = false,
    this.online,
    this.lastSync,
    this.error,
  });
}

class CatalogCubit extends Cubit<CatalogState> {
  final CatalogRepository repository;
  final CacheStore cache;
  final ConnectionStatus connection;
  StreamSubscription<bool>? _subscription;
  bool _busy = false;
  bool _pending = false;
  bool? _previousOnline;

  CatalogCubit(
    this.repository, {
    CacheStore? cache,
    ConnectionStatus? connection,
  }) : cache = cache ?? LocalCache.instance,
       connection = connection ?? ConnectionStatus(),
       super(const CatalogState());

  Future<void> start() async {
    _subscription ??= connection.changes.listen((online) {
      final reconnect = _previousOnline == false && online;
      _previousOnline = online;
      if (reconnect) load();
      if (!online && !isClosed) {
        emit(
          CatalogState(
            books: state.books,
            online: false,
            lastSync: state.lastSync,
            error: state.error,
          ),
        );
      }
    }, onError: (_) {});
    await load();
  }

  Future<void> load() async {
    if (isClosed) return;
    if (_busy) {
      _pending = true;
      return;
    }
    _busy = true;
    emit(
      CatalogState(
        books: state.books,
        loading: state.books.isEmpty,
        lastSync: state.lastSync,
        online: state.online,
      ),
    );
    try {
      final cached = (await cache.read('books')).map(Book.fromMap).toList();
      final lastSync = await cache.lastSync('books');
      if (!isClosed) {
        emit(CatalogState(books: cached, lastSync: lastSync, syncing: true));
      }
      final online = await connection.current();
      _previousOnline = online;
      if (!online) {
        if (!isClosed) {
          emit(CatalogState(books: cached, lastSync: lastSync, online: false));
        }
        return;
      }
      if (!isClosed) {
        emit(CatalogState(books: cached, lastSync: lastSync, online: true, syncing: true));
      }
      final books = await repository.books();
      await cache.replace('books', books.map((book) => book.toMap()).toList());
      final synced = await cache.lastSync('books');
      if (!isClosed) {
        emit(CatalogState(books: books, online: true, lastSync: synced));
      }
    } catch (e) {
      if (!isClosed) {
        emit(
          CatalogState(
            books: state.books,
            online: state.online,
            lastSync: state.lastSync,
            error: e.toString(),
          ),
        );
      }
    } finally {
      _busy = false;
      if (_pending && !isClosed) {
        _pending = false;
        unawaited(load());
      }
    }
  }

  Future<bool> runAction(Future<void> Function() action) async {
    if (state.online == false) return false;
    try {
      await action();
      await load();
      return true;
    } catch (e) {
      if (!isClosed) {
        emit(
          CatalogState(
            books: state.books,
            online: state.online,
            lastSync: state.lastSync,
            error: e.toString(),
          ),
        );
      }
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    repository.close();
    return super.close();
  }
}
