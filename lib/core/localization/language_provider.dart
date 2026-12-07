import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_languages.dart';

const String _languageKey = 'app_language';

final languageProvider =
StateNotifierProvider<LanguageNotifier, Locale>(
      (ref) => LanguageNotifier(),
);

class LanguageNotifier extends StateNotifier<Locale> {
  LanguageNotifier()
      : super(const Locale(AppLanguages.defaultLanguage));

  /// Load previously selected language
  Future<void> loadSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();

    final savedLanguage =
        prefs.getString(_languageKey) ??
            AppLanguages.defaultLanguage;

    final isSupported = AppLanguages.supportedLocales.any(
          (locale) => locale.languageCode == savedLanguage,
    );

    if (isSupported) {
      state = Locale(savedLanguage);
    }
  }

  /// Change and save language
  Future<void> changeLanguage(String languageCode) async {
    final isSupported = AppLanguages.supportedLocales.any(
          (locale) => locale.languageCode == languageCode,
    );

    if (!isSupported) return;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_languageKey, languageCode);

    state = Locale(languageCode);
  }

  /// Current language name
  String get currentLanguageName {
    return AppLanguages.getLanguageName(state.languageCode);
  }
}