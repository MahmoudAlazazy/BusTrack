import 'package:flutter/material.dart';

import 'settings_storage.dart';

class AppSettingsController extends ChangeNotifier {
  AppSettingsController({SettingsStorage? storage})
    : _storage = storage ?? const SharedPreferencesSettingsStorage();

  static final instance = AppSettingsController();
  final SettingsStorage _storage;
  // Keep the preference reactive for every screen. The user can switch it
  // instantly from Settings/Profile without rebuilding individual pages.
  ThemeMode themeMode = ThemeMode.light;
  Locale locale = const Locale('ar');
  static const _localeKey = 'selected_locale';
  static const _themeKey = 'selected_theme';
  bool get isArabic => locale.languageCode == 'ar';

  Future<void> loadSavedSettings() async {
    final savedLocale = await _storage.read(_localeKey);
    final savedTheme = await _storage.read(_themeKey);
    if (savedTheme == 'dark') {
      themeMode = ThemeMode.dark;
    } else if (savedTheme == 'light') {
      themeMode = ThemeMode.light;
    }
    if (savedLocale == 'ar' || savedLocale == 'en') {
      locale = Locale(savedLocale!);
    }
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _storage.write(_themeKey, mode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> toggleTheme() =>
      setTheme(themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  Future<void> setLocale(Locale value) async {
    final languageCode = value.languageCode.toLowerCase();
    if (languageCode != 'ar' && languageCode != 'en') return;
    final normalized = Locale(languageCode);
    if (locale.languageCode == languageCode) return;
    locale = normalized;
    notifyListeners();
    await _storage.write(_localeKey, languageCode);
  }

  Future<void> toggleLocale() =>
      setLocale(isArabic ? const Locale('en') : const Locale('ar'));
}
