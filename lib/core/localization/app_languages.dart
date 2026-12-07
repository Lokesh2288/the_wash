import 'package:flutter/material.dart';

class AppLanguages {
  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('hi'),
  ];

  static const String defaultLanguage = 'en';

  static String getLanguageName(String code) {
    switch (code) {
      case 'hi':
        return 'हिन्दी';
      case 'en':
      default:
        return 'English';
    }
  }
}