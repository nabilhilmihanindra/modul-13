import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/loan.dart';
import '../offline/local_cache.dart';
import 'catalog_repository.dart';

class LoansData {
  final List<Loan> loans;
  final bool loading;
  final bool? online;
  final DateTime? lastSync;
  final String? error;
  const LoansData({
    this.loans = const [],
    this.loading = false,
    this.online,
    this.lastSync,
    this.error,
  });
}

class LoansDataCubit extends Cubit<LoansData> {
  final CatalogRepository repository;
  final cache = LocalCache.instance;
  final connection = ConnectionStatus();
  StreamSubscription<bool>? subscription;
  bool? previousOnline;
  bool busy = false;
  bool pending = false;
  LoansDataCubit(this.repository) : super(const LoansData());

  Future<void> start() async {
    subscription = connection.changes.listen((online) {
      final reconnect = previousOnline == false && online;
      previousOnline = online;
      if (reconnect) load();
    }, onError: (_) {});
    await load();
  }

  Future<void> load() async {
    if (isClosed) return;
    if (busy) {
      pending = true;
      return;
    }
    busy = true;
    emit(
      LoansData(
        loans: state.loans,
        loading: state.loans.isEmpty,
        lastSync: state.lastSync,
      ),
    );
    try {
      final cached = (await cache.read('loans')).map(Loan.fromMap).toList();
      final lastSync = await cache.lastSync('loans');
      if (!isClosed) {
        emit(LoansData(loans: cached, lastSync: lastSync));
      }
      final online = await connection.current();
      previousOnline = online;
      if (!isClosed) {
        emit(LoansData(loans: cached, online: online, lastSync: lastSync));
      }
      if (!online) return;
      final loans = await repository.loans();
      await cache.replace('loans', loans.map((loan) => loan.toMap()).toList());
      final synced = await cache.lastSync('loans');
      if (!isClosed) {
        emit(LoansData(loans: loans, online: true, lastSync: synced));
      }
    } catch (e) {
      if (!isClosed) {
        emit(
          LoansData(
            loans: state.loans,
            online: state.online,
            lastSync: state.lastSync,
            error: e.toString(),
          ),
        );
      }
    } finally {
      busy = false;
      if (pending && !isClosed) {
        pending = false;
        unawaited(load());
      }
    }
  }

  Future<void> change(Future<void> Function() action) async {
    if (state.online == false) return;
    try {
      await action();
      if (!isClosed) await load();
    } catch (e) {
      if (!isClosed) emit(LoansData(loans: state.loans, error: e.toString()));
    }
  }

  @override
  Future<void> close() async {
    await subscription?.cancel();
    repository.close();
    return super.close();
  }
}

class CatalogLoansPage extends StatelessWidget {
  const CatalogLoansPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoansDataCubit(CatalogRepository())..start(),
    child: const _LoansView(),
  );
}

class _LoansView extends StatelessWidget {
  const _LoansView();

  Future<void> remove(BuildContext context, Loan loan) async {
    final cubit = context.read<LoansDataCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus peminjaman?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && !cubit.isClosed) {
      await cubit.change(() => cubit.repository.deleteLoan(loan.id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Peminjaman'),
      actions: [
        IconButton(
          onPressed: () => context.read<LoansDataCubit>().load(),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: BlocBuilder<LoansDataCubit, LoansData>(
      builder: (context, state) {
        if (state.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        final cubit = context.read<LoansDataCubit>();
        return ListView(
          children: [
            if (state.online == false)
              const ListTile(
                leading: Icon(Icons.cloud_off),
                title: Text('Offline • menampilkan cache'),
              ),
            if (state.lastSync != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Sinkronisasi terakhir: ${state.lastSync!.toLocal()}',
                ),
              ),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(state.error!),
              ),
            if (state.loans.isEmpty)
              const Center(child: Text('Belum ada peminjaman')),
            for (final loan in state.loans)
              Card(
                child: ListTile(
                  title: Text('Peminjaman #${loan.id}'),
                  subtitle: Text(
                    'Buku #${loan.bookId} · ${loan.tanggalPinjam} · ${loan.status}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'return') {
                        cubit.change(
                          () => cubit.repository.returnLoan(loan.id),
                        );
                      } else {
                        remove(context, loan);
                      }
                    },
                    itemBuilder: (_) => [
                      if (loan.status != 'Dikembalikan')
                        const PopupMenuItem(
                          value: 'return',
                          child: Text('Kembalikan'),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
