import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsController extends ChangeNotifier {
  AppSettingsController._();
  static final instance = AppSettingsController._();
  // Keep the preference reactive for every screen. The user can switch it
  // instantly from Settings/Profile without rebuilding individual pages.
  ThemeMode themeMode = ThemeMode.dark;
  Locale locale = const Locale('ar');
  static const _localeKey = 'selected_locale';
  bool get isArabic => locale.languageCode == 'ar';

  Future<void> loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLocale = prefs.getString(_localeKey);
    if (savedLocale == 'ar' || savedLocale == 'en') {
      locale = Locale(savedLocale!);
      notifyListeners();
    }
  }
  void setTheme(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
  }

  void toggleTheme() =>
      setTheme(themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  Future<void> setLocale(Locale value) async {
    locale = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, value.languageCode);
  }

  Future<void> toggleLocale() =>
      setLocale(isArabic ? const Locale('en') : const Locale('ar'));
}
