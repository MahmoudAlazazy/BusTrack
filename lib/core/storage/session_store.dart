import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the signed-in session lives between launches.
///
/// On the phones this app ships on, the token pair goes into the platform
/// keystore through flutter_secure_storage (Android Keystore, iOS Keychain), so
/// a signed-in user is not asked for the email and password again every time
/// the app starts.
///
/// The password itself is never stored: the server does not send it back and
/// this class has no field for it.
///
/// SharedPreferences is the fallback where there is no keystore to talk to (a
/// widget test, a desktop build). Losing the session because of a platform
/// quirk is worse than keeping the tokens in the app's private storage, which
/// is still unreadable to other apps.
class SessionStore {
  SessionStore({FlutterSecureStorage? secure})
      : _secure = secure ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  /// The keystore only exists on the phones. Anywhere else the preferences copy
  /// is used directly instead of waiting on a platform channel that will never
  /// answer.
  static bool get _hasKeystore {
    if (kIsWeb) return false;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  Future<String?> read(String key) async {
    if (_hasKeystore) {
      try {
        final value = await _secure.read(key: key);
        if (value != null && value.isNotEmpty) return value;
      } catch (_) {
        // Fall through to the preferences copy.
      }
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  Future<void> write(String key, String value) async {
    var kept = false;
    if (_hasKeystore) {
      try {
        await _secure.write(key: key, value: value);
        kept = true;
      } catch (_) {
        kept = false;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    if (kept) {
      // A session saved before this change lived in preferences; drop that
      // plain-text copy now that the keystore has it.
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  }

  Future<void> delete(String key) async {
    if (_hasKeystore) {
      try {
        await _secure.delete(key: key);
      } catch (_) {
        // Nothing in the keystore to delete.
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
