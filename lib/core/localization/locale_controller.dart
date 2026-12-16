import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'locale_controller.g.dart';

/// Controls the app locale (English/Bangla).
@riverpod
class LocaleController extends _$LocaleController {
  @override
  Locale build() => const Locale('en');

  static const supportedLocales = [Locale('en'), Locale('bn')];

  void setEnglish() => state = const Locale('en');
  void setBangla() => state = const Locale('bn');
  void toggle() {
    state = state.languageCode == 'en'
        ? const Locale('bn')
        : const Locale('en');
  }
}
