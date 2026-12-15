import 'dart:convert';
import 'dart:io';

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

  /// Reads the stored session back and asks the server whether it is still
  /// good before the app decides where to land.
  ///
  /// A passenger who signed in once opens the app into his account: an access
  /// token that is past its fifteen minutes is refreshed silently inside the
  /// client. Only when the server refuses the refresh is the session cleared,
  /// so the next screen is the sign-in form instead of an app where every
  /// request fails.
  Future<Map<String, dynamic>> restoreSession() async {
    await _api.restore();
    if (!_api.isSignedIn) return const {};
    try {
      final data = await _api.get('/auth/me');
      final user = data['user'] as Map<String, dynamic>;
      await _api.saveUser(user);
      return user;
    } on ApiException {
      await _api.clearSession();
      return const {};
    }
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

  /// Sends one file to the API and returns the public URL it stored it at.
  Future<String> uploadImage(File file) async {
    final bytes = await file.readAsBytes();
    final name = file.path.split(Platform.pathSeparator).last;
    final extension = name.contains('.')
        ? name.split('.').last.toLowerCase()
        : 'jpg';
    final mimeType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'pdf' => 'application/pdf',
      _ => 'image/jpeg',
    };
    final data = await _api.post('/uploads/base64', body: {
      'filename': name,
      'mime_type': mimeType,
      'data_base64': base64Encode(bytes),
    });
    return data['url'].toString();
  }

  /// Keeps the ID photo and the profile photo chosen at registration: upload
  /// both, then put the URLs on the account. Needs a signed-in session.
  Future<void> saveRegistrationImages({
    File? idImage,
    File? profileImage,
  }) async {
    String? avatarUrl;
    String? idImageUrl;
    if (profileImage != null) avatarUrl = await uploadImage(profileImage);
    if (idImage != null) idImageUrl = await uploadImage(idImage);
    if (avatarUrl == null && idImageUrl == null) return;
    await updateProfile(avatarUrl: avatarUrl, idImageUrl: idImageUrl);
  }

  Future<Map<String, dynamic>> me() async {
    final data = await _api.get('/auth/me');
    return data['user'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProfile({
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? idImageUrl,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName;
    if (phone != null) body['phone'] = phone;
    if (avatarUrl != null) body['avatar_url'] = avatarUrl;
    if (idImageUrl != null) body['id_image_url'] = idImageUrl;
    final data = await _api.patch('/auth/me', body: body);
    return data['user'] as Map<String, dynamic>;
  }

  /// Signing out ends the session on the server too: the API revokes the
  /// session behind this token pair, so the access token this app was holding
  /// is refused from the next request on and the refresh token cannot bring it
  /// back. A phone with no network still signs out locally.
  Future<void> logout() async {
    final refresh = _api.refreshToken;
    try {
      await _api.post('/auth/logout', body: {
        if (refresh != null && refresh.isNotEmpty) 'refresh_token': refresh,
      });
    } catch (_) {
      // No network, or the session was already gone: clearing it locally is
      // still what the passenger asked for.
    }
    await _api.clearSession();
  }
}
