import 'package:shared_preferences/shared_preferences.dart';

abstract interface class SettingsStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SharedPreferencesSettingsStorage implements SettingsStorage {
  const SharedPreferencesSettingsStorage();

  @override
  Future<String?> read(String key) async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(key);
  }

  @override
  Future<void> write(String key, String value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(key, value);
  }
}
