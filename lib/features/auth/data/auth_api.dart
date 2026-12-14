import '../../../core/network/api_client.dart';

/// Real accounts on the Wasalni API. One table, three roles: the passenger app
/// always registers as `passenger`.
class AuthApi {
  AuthApi(this._api);

  final ApiClient _api;

  Map<String, dynamic>? get user => _api.user;
  bool get isSignedIn => _api.isSignedIn;

  Future<Map<String, dynamic>> restore() async {
    await _api.restore();
    return _api.user ?? const {};
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post('/auth/login', body: {
      'email': email.trim(),
      'password': password,
    });
    await _api.saveSession(data);
    return data['user'] as Map<String, dynamic>;
  }

  /// Creates the account and returns the server payload: a token pair when the
  /// API does not ask for an emailed code, or `email_verification_required`
  /// when it does.
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String? phone,
    String role = 'passenger',
  }) async {
    final body = <String, dynamic>{
      'role': role,
      'full_name': name.trim(),
      'email': email.trim(),
      'password': password,
    };
    if (phone != null && phone.trim().isNotEmpty) body['phone'] = phone.trim();
    final data = await _api.post('/auth/register', body: body);
    if (data['access_token'] != null) await _api.saveSession(data);
    return data;
  }

  Future<void> verifyEmail({required String email, required String code}) async {
    final data = await _api.post('/auth/verify-email', body: {
      'email': email.trim(),
      'code': code.trim(),
    });
    if (data['access_token'] != null) await _api.saveSession(data);
  }

  Future<void> resendCode(String email) =>
      _api.post('/auth/resend-code', body: {'email': email.trim()});

  Future<void> forgotPassword(String email) =>
      _api.post('/auth/forgot-password', body: {'email': email.trim()});

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _api.post('/auth/reset-password', body: {
        'email': email.trim(),
        'code': code.trim(),
        'new_password': newPassword,
      });

  Future<Map<String, dynamic>> me() async {
    final data = await _api.get('/auth/me');
    return data['user'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProfile({
    String? fullName,
    String? phone,
    String? avatarUrl,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName;
    if (phone != null) body['phone'] = phone;
    if (avatarUrl != null) body['avatar_url'] = avatarUrl;
    final data = await _api.patch('/auth/me', body: body);
    return data['user'] as Map<String, dynamic>;
  }

  Future<void> logout() async {
    await _api.clearSession();
  }
}
