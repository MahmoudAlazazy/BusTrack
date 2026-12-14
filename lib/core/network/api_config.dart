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
    defaultValue: 'https://wasalni-api-65v8.onrender.com',
  );

  static const String baseUrl = _defaultBaseUrl;

  static bool get isConfigured => baseUrl.trim().isNotEmpty;

  /// The compiled-in default is the deployed API, so a fresh clone talks to the
  /// real server with no configuration. For a local backend pass
  /// `--dart-define=API_BASE_URL=http://10.0.2.2:8080` (the host machine as seen
  /// from the Android emulator).
  static String get apiPrefix => '$baseUrl/api/v1';
}
