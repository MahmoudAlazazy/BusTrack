import 'package:flutter/material.dart';

class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();
  static final instance = AppSettingsController._();
  ThemeMode themeMode = ThemeMode.light;
  Locale locale = const Locale('ar');
  bool get isArabic => locale.languageCode == 'ar';
  void setTheme(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void toggleTheme() =>
      setTheme(themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  void setLocale(Locale value) {
    locale = value;
    notifyListeners();
  }

  void toggleLocale() =>
      setLocale(isArabic ? const Locale('en') : const Locale('ar'));
}
