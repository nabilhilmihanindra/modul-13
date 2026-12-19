import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'local_cache.dart';

class OfflineThemeCubit extends Cubit<ThemeMode> {
  final CacheStore cache;
  OfflineThemeCubit({CacheStore? cache})
    : cache = cache ?? LocalCache.instance,
      super(ThemeMode.light);

  Future<void> restore() async {
    final value = await cache.setting('theme');
    if (!isClosed) emit(value == 'dark' ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> toggle() async {
    final mode = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await cache.setSetting('theme', mode == ThemeMode.dark ? 'dark' : 'light');
    if (!isClosed) emit(mode);
  }
}
