import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'offline/theme_cubit.dart';

import 'catalog/catalog_page.dart';

void main() => runApp(
  BlocProvider(
    create: (_) => OfflineThemeCubit()..restore(),
    child: BlocBuilder<OfflineThemeCubit, ThemeMode>(
      builder: (context, mode) => MaterialApp(
        title: 'Katalog SiPustaka',
        theme: ThemeData.light(),
        darkTheme: ThemeData.dark(),
        themeMode: mode,
        home: const CatalogPage(),
      ),
    ),
  ),
);
