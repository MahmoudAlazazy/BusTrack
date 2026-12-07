import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();
  static final instance = AppSettingsController._();
  // Keep the preference reactive for every screen. The user can switch it
  // instantly from Settings/Profile without rebuilding individual pages.
  ThemeMode themeMode = ThemeMode.light;
  Locale locale = const Locale('ar');
  static const _localeKey = 'selected_locale';
  static const _themeKey = 'selected_theme';
  bool get isArabic => locale.languageCode == 'ar';

  Future<void> loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLocale = prefs.getString(_localeKey);
    final savedTheme = prefs.getString(_themeKey);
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode == ThemeMode.dark ? 'dark' : 'light');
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, languageCode);
  }

  Future<void> toggleLocale() =>
      setLocale(isArabic ? const Locale('en') : const Locale('ar'));
}
