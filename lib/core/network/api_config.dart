/// Where the app talks to the Wasalni API.
///
/// The default is compiled in, so a fresh clone runs and reaches the server
/// with no `--dart-define` and no file to create. Point it somewhere else for a
/// local backend with:
///
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
class ApiConfig {
  const ApiConfig._();

  static const String _defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const String baseUrl = _defaultBaseUrl;

  static bool get isConfigured => baseUrl.trim().isNotEmpty;

  /// 10.0.2.2 is the host machine as seen from the Android emulator; a real
  /// phone needs the machine's LAN address or the deployed API URL.
  static String get apiPrefix => '$baseUrl/api/v1';
}
