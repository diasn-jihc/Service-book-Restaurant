import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../services/storage_service.dart';

class LanguageCubit extends Cubit<Locale> {
  LanguageCubit(this._store) : super(_initialLocale(_store));

  final StorageService _store;

  static Locale _initialLocale(StorageService store) {
    final saved = store.readString('ui_locale');
    final locale = saved == 'kk' ? const Locale('kk') : const Locale('ru');
    Intl.defaultLocale = locale.languageCode;
    return locale;
  }

  Future<void> select(String languageCode) async {
    final locale =
        languageCode == 'kk' ? const Locale('kk') : const Locale('ru');
    Intl.defaultLocale = locale.languageCode;
    emit(locale);
    await _store.writeString('ui_locale', locale.languageCode);
  }
}
