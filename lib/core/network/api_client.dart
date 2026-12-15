import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../storage/session_store.dart';
import 'api_config.dart';

/// One API failure, carrying the server's own code so screens can react to
/// `request_already_open`, `driver_not_approved`, `account_suspended` and so on
/// instead of showing a generic message.
class ApiException implements Exception {
  ApiException(this.statusCode, this.code, this.message, [this.details]);

  final int statusCode;
  final String code;
  final String message;
  final Object? details;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Thin JSON client over the Wasalni API: bearer token, envelope unwrapping,
/// refresh on 401, and the session kept in secure storage between launches.
class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl, SessionStore? sessionStore})
      : _http = httpClient ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.apiPrefix,
        _store = sessionStore ?? SessionStore();

  final http.Client _http;
  final String _baseUrl;
  final SessionStore _store;

  static const _accessKey = 'wasalni_access_token';
  static const _refreshKey = 'wasalni_refresh_token';
  static const _userKey = 'wasalni_user';

  String? _accessToken;
  String? _refreshToken;
  Map<String, dynamic>? _user;

  Map<String, dynamic>? get user => _user;
  bool get isSignedIn => (_accessToken ?? '').isNotEmpty;

  /// The refresh token of the current session, so signing out can end it on the
  /// server as well as on this phone.
  String? get refreshToken => _refreshToken;

  /// Reads the saved session back when the app starts.
  Future<void> restore() async {
    _accessToken = await _store.read(_accessKey);
    _refreshToken = await _store.read(_refreshKey);
    final rawUser = await _store.read(_userKey);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        _user = jsonDecode(rawUser) as Map<String, dynamic>;
      } catch (_) {
        _user = null;
      }
    }
  }

  Future<void> saveSession(Map<String, dynamic> payload) async {
    _accessToken = payload['access_token'] as String?;
    _refreshToken = payload['refresh_token'] as String?;
    _user = payload['user'] as Map<String, dynamic>?;
    if (_accessToken != null) await _store.write(_accessKey, _accessToken!);
    if (_refreshToken != null) await _store.write(_refreshKey, _refreshToken!);
    if (_user != null) await _store.write(_userKey, jsonEncode(_user));
  }

  /// Keeps the account the server just described, so the next launch opens with
  /// the same name and phone without another round trip.
  Future<void> saveUser(Map<String, dynamic> user) async {
    _user = user;
    await _store.write(_userKey, jsonEncode(user));
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _refreshToken = null;
    _user = null;
    await _store.delete(_accessKey);
    await _store.delete(_refreshKey);
    await _store.delete(_userKey);
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool retried = false,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final headers = <String, String>{'accept': 'application/json'};
    if (body != null) headers['content-type'] = 'application/json';
    if (_accessToken != null) headers['authorization'] = 'Bearer $_accessToken';

    late http.Response response;
    try {
      response = await _http
          .send(http.Request(method, uri)
            ..headers.addAll(headers)
            ..body = body == null ? '' : jsonEncode(body))
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25));
    } on SocketException catch (error) {
      throw ApiException(0, 'network_unreachable',
          'مش قادر أوصل للسيرفر. اتأكد من النت.', error.message);
    }

    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode == 401 && !retried && (_refreshToken ?? '').isNotEmpty) {
      if (await _refresh()) {
        return _send(method, path, body: body, query: query, retried: true);
      }
    }

    if (response.statusCode >= 400) {
      final error = (decoded['error'] as Map<String, dynamic>?) ?? const {};
      throw ApiException(
        response.statusCode,
        (error['code'] as String?) ?? 'http_${response.statusCode}',
        (error['message'] as String?) ?? 'حصل خطأ غير متوقع',
        error['details'],
      );
    }

    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    return {'value': data};
  }

  Future<bool> _refresh() async {
    try {
      final response = await _http.post(
        Uri.parse('$_baseUrl/auth/refresh'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'refresh_token': _refreshToken}),
      );
      if (response.statusCode >= 400) {
        await clearSession();
        return false;
      }
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>;
      await saveSession(data);
      return true;
    } catch (_) {
      return false;
    }
  }
}
