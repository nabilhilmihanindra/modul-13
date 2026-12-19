import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/book.dart';
import '../offline/theme_cubit.dart';
import 'catalog_cubit.dart';
import 'catalog_repository.dart';
import 'catalog_loans_page.dart';

void _notice(BuildContext context, String message) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CatalogCubit(CatalogRepository())..start(),
    child: const _CatalogView(),
  );
}

class _CatalogView extends StatelessWidget {
  const _CatalogView();

  Future<void> edit(BuildContext context, [Book? book]) async {
    final cubit = context.read<CatalogCubit>();
    final result = await showDialog<(Map<String, String>, CoverData?)>(
      context: context,
      builder: (_) => _BookForm(book: book),
    );
    if (result == null || !context.mounted) return;
    final ok = await cubit.runAction(
      () =>
          cubit.repository.saveBook(result.$1, id: book?.id, cover: result.$2),
    );
    if (!context.mounted) return;
    _notice(
      context,
      ok ? 'Buku disimpan' : cubit.state.error ?? 'Gagal menyimpan',
    );
  }

  Future<void> action(
    BuildContext context,
    Future<void> Function() operation,
    String success,
  ) async {
    final cubit = context.read<CatalogCubit>();
    final ok = await cubit.runAction(operation);
    if (!context.mounted) return;
    _notice(context, ok ? success : cubit.state.error ?? 'Permintaan gagal');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Katalog SiPustaka'),
      actions: [
        IconButton(
          tooltip: 'Ganti tema',
          onPressed: () => context.read<OfflineThemeCubit>().toggle(),
          icon: Icon(Theme.of(context).brightness == Brightness.dark
              ? Icons.light_mode : Icons.dark_mode),
        ),
        IconButton(
          tooltip: 'Peminjaman',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CatalogLoansPage()),
          ),
          icon: const Icon(Icons.history),
        ),
        IconButton(
          onPressed: () => context.read<CatalogCubit>().load(),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: context.watch<CatalogCubit>().state.online == false
          ? null
          : () => edit(context),
      child: const Icon(Icons.add),
    ),
    body: BlocBuilder<CatalogCubit, CatalogState>(
      builder: (context, state) {
        if (state.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        return Column(
          children: [
            if (state.online != null)
              ListTile(
                leading: Icon(
                  state.online! ? Icons.cloud_done : Icons.cloud_off,
                ),
                title: Text(
                  state.online!
                      ? 'Jaringan tersedia'
                      : 'Offline • menampilkan cache',
                ),
              ),
            if (state.lastSync != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Sinkronisasi terakhir: ${state.lastSync!.toLocal()}',
                ),
              ),
            if (state.syncing) const LinearProgressIndicator(),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(state.error!),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => context.read<CatalogCubit>().load(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  children: [
                    if (state.books.isEmpty)
                      const Center(child: Text('Belum ada buku')),
                    for (final book in state.books)
                      Card(
                        child: ListTile(
                          leading: book.coverUrl == null
                              ? const Icon(Icons.menu_book)
                              : Image.network(
                                  book.coverUrl!,
                                  width: 48,
                                  errorBuilder: (_, _, _) =>
                                      const Icon(Icons.menu_book),
                                ),
                          title: Text(book.judul),
                          subtitle: Text('${book.penulis} · Stok ${book.stok}'),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: Text(book.judul),
                              content: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (book.coverUrl != null)
                                      Image.network(
                                        book.coverUrl!,
                                        errorBuilder: (_, _, _) =>
                                            const Icon(Icons.broken_image),
                                      ),
                                    Text('Penulis: ${book.penulis}'),
                                    Text('Penerbit: ${book.penerbit}'),
                                    Text('Tahun: ${book.tahunTerbit}'),
                                    Text('Stok: ${book.stok}'),
                                  ],
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('Tutup'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                    action(
                                      context,
                                      () => context
                                          .read<CatalogCubit>()
                                          .repository
                                          .borrow(book.id),
                                      'Peminjaman berhasil',
                                    );
                                  },
                                  child: const Text('Pinjam'),
                                ),
                              ],
                            ),
                          ),
                          trailing: PopupMenuButton<String>(
                            enabled: state.online != false,
                            onSelected: (value) async {
                              if (value == 'edit') {
                                await edit(context, book);
                              } else {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Hapus buku?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Batal'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: const Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true && context.mounted) {
                                  final repository = context
                                      .read<CatalogCubit>()
                                      .repository;
                                  await action(
                                    context,
                                    () => repository.deleteBook(book.id),
                                    'Buku dihapus',
                                  );
                                }
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Ubah')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Hapus'),
                              ),
                            ],
                          ),
                        ),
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

class _BookForm extends StatefulWidget {
  final Book? book;
  const _BookForm({this.book});
  @override
  State<_BookForm> createState() => _BookFormState();
}

class _BookFormState extends State<_BookForm> {
  final form = GlobalKey<FormState>();
  late final List<TextEditingController> fields;
  CoverData? cover;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    fields = [
      TextEditingController(text: b?.judul),
      TextEditingController(text: b?.penulis),
      TextEditingController(text: b?.penerbit),
      TextEditingController(text: b?.tahunTerbit.toString()),
      TextEditingController(text: b?.stok.toString()),
    ];
  }

  @override
  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 2048 * 1024) {
      _notice(context, 'Ukuran maksimal 2 MB');
      return;
    }
    setState(() => cover = CoverData(file.name, bytes));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.book == null ? 'Tambah buku' : 'Ubah buku'),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < fields.length; i++)
              TextFormField(
                controller: fields[i],
                keyboardType: i >= 3
                    ? TextInputType.number
                    : TextInputType.text,
                decoration: InputDecoration(
                  labelText: [
                    'Judul',
                    'Penulis',
                    'Penerbit',
                    'Tahun terbit',
                    'Stok',
                  ][i],
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                  if (i >= 3 && (int.tryParse(v) == null || int.parse(v) < 0)) {
                    return 'Masukkan angka yang valid';
                  }
                  return null;
                },
              ),
            TextButton.icon(
              onPressed: pick,
              icon: const Icon(Icons.image),
              label: Text(cover?.name ?? 'Pilih sampul'),
            ),
            if (cover != null)
              Image.memory(Uint8List.fromList(cover!.bytes), height: 80),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () {
          if (!(form.currentState?.validate() ?? false)) return;
          final keys = ['judul', 'penulis', 'penerbit', 'tahun_terbit', 'stok'];
          Navigator.pop(context, (
            Map.fromEntries([
              for (var i = 0; i < keys.length; i++)
                MapEntry(keys[i], fields[i].text.trim()),
            ]),
            cover,
          ));
        },
        child: const Text('Simpan'),
      ),
    ],
  );
}
