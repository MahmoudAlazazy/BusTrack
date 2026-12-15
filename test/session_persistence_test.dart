import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bustrcker/core/network/api_client.dart';
import 'package:bustrcker/features/auth/data/auth_api.dart';

const _base = 'https://live.test/api/v1';

http.Response _json(Map<String, dynamic> body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// Answers like the API does, and records what each request carried.
class _Api extends http.BaseClient {
  _Api(this.handler);

  final Future<http.Response> Function(http.Request request) handler;
  final List<http.Request> seen = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final copy = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..body = request is http.Request ? request.body : '';
    seen.add(copy);
    final response = await handler(copy);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }

  List<http.Request> callsTo(String suffix) =>
      seen.where((r) => r.url.path.endsWith(suffix)).toList();
}

Map<String, dynamic> _pair(String access, String refresh) => {
      'access_token': access,
      'refresh_token': refresh,
      'token_type': 'Bearer',
      'expires_in': 900,
      'refresh_expires_in': 2592000,
      'user': {'id': 'u1', 'full_name': 'سارة محمود', 'email': 'sara@wasalni.local'},
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a session saved on one launch is restored on the next, and checked with the server', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Api((request) async {
      if (request.url.path.endsWith('/auth/login')) {
        return _json({'data': _pair('access-1', 'refresh-1')}, 200);
      }
      if (request.url.path.endsWith('/auth/me')) {
        return _json({
          'data': {
            'user': {'id': 'u1', 'full_name': 'سارة محمود', 'email': 'sara@wasalni.local'},
          },
        }, 200);
      }
      return _json({'error': {'code': 'not_found', 'message': 'no route'}}, 404);
    });

    final first = AuthApi(ApiClient(httpClient: api, baseUrl: _base));
    await first.login(email: 'sara@wasalni.local', password: 'Wasalni!2026');
    expect(first.isSignedIn, isTrue);

    // The app is killed and opened again: a new client with no memory at all.
    final secondApi = ApiClient(httpClient: api, baseUrl: _base);
    await secondApi.restore();
    expect(secondApi.isSignedIn, isTrue, reason: 'the stored session must come back');

    final restored = await AuthApi(secondApi).restoreSession();
    expect(restored['full_name'], 'سارة محمود');
    final me = api.callsTo('/auth/me').last;
    expect(me.headers['authorization'], 'Bearer access-1', reason: 'the stored access token is used');
  });

  test('an expired access token is refreshed silently instead of asking for the password', () async {
    SharedPreferences.setMockInitialValues({});
    var meCalls = 0;
    final api = _Api((request) async {
      if (request.url.path.endsWith('/auth/me')) {
        meCalls++;
        if (request.headers['authorization'] == 'Bearer access-1') {
          return _json({'error': {'code': 'unauthorized', 'message': 'Access token is invalid or expired'}}, 401);
        }
        return _json({
          'data': {
            'user': {'id': 'u1', 'full_name': 'سارة محمود', 'email': 'sara@wasalni.local'},
          },
        }, 200);
      }
      if (request.url.path.endsWith('/auth/refresh')) {
        expect(request.body, contains('refresh-1'));
        return _json({'data': _pair('access-2', 'refresh-2')}, 200);
      }
      return _json({'error': {'code': 'not_found', 'message': 'no route'}}, 404);
    });

    // A session saved before the access token ran out.
    final seed = ApiClient(httpClient: api, baseUrl: _base);
    await seed.saveSession(_pair('access-1', 'refresh-1'));

    final api2 = ApiClient(httpClient: api, baseUrl: _base);
    final user = await AuthApi(api2).restoreSession();
    expect(user['full_name'], 'سارة محمود');
    expect(api.callsTo('/auth/refresh'), hasLength(1), reason: 'the refresh happened on its own');
    expect(meCalls, 2, reason: 'the refused call is retried once with the new token');

    // The new pair is what the next launch uses.
    final next = ApiClient(httpClient: api, baseUrl: _base);
    await next.restore();
    await next.get('/auth/me');
    expect(api.callsTo('/auth/me').last.headers['authorization'], 'Bearer access-2');
  });

  test('when the refresh is refused the session is dropped, so the app asks for a sign-in', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Api((request) async {
      if (request.url.path.endsWith('/auth/me')) {
        return _json({'error': {'code': 'unauthorized', 'message': 'That session was ended. Sign in again.'}}, 401);
      }
      if (request.url.path.endsWith('/auth/refresh')) {
        return _json({'error': {'code': 'invalid_refresh_token', 'message': 'Refresh token is invalid'}}, 401);
      }
      return _json({'error': {'code': 'not_found', 'message': 'no route'}}, 404);
    });

    final seed = ApiClient(httpClient: api, baseUrl: _base);
    await seed.saveSession(_pair('access-1', 'refresh-1'));

    final api2 = ApiClient(httpClient: api, baseUrl: _base);
    final user = await AuthApi(api2).restoreSession();
    expect(user, isEmpty);
    expect(api2.isSignedIn, isFalse);

    final next = ApiClient(httpClient: api, baseUrl: _base);
    await next.restore();
    expect(next.isSignedIn, isFalse, reason: 'the dead session must not survive a relaunch');
  });

  test('a fresh registration leaves no session behind, so the app asks for a sign-in', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Api((request) async {
      if (request.url.path.endsWith('/auth/register')) {
        // The API hands out a token pair on register; the app must not keep it.
        return _json({'data': _pair('access-reg', 'refresh-reg')}, 200);
      }
      if (request.url.path.endsWith('/auth/logout')) {
        return _json({'data': {'logged_out': true, 'session_ended': true}}, 200);
      }
      return _json({'error': {'code': 'not_found', 'message': 'no route'}}, 404);
    });

    final auth = AuthApi(ApiClient(httpClient: api, baseUrl: _base));
    await auth.register(
      name: 'محمود محمد',
      email: 'new@wasalni.local',
      password: 'Wasalni!2026',
      phone: '01000000009',
    );
    // The registration screen uploads the photos on that session, then ends it.
    expect(auth.isSignedIn, isTrue, reason: 'the upload needs the session the register call opened');
    await auth.logout();
    expect(auth.isSignedIn, isFalse);

    final next = ApiClient(httpClient: api, baseUrl: _base);
    await next.restore();
    expect(next.isSignedIn, isFalse, reason: 'the next launch must land on the sign-in screen');
  });

  test('signing out ends the session on the server and clears it from the phone', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Api((request) async {
      if (request.url.path.endsWith('/auth/login')) {
        return _json({'data': _pair('access-1', 'refresh-1')}, 200);
      }
      if (request.url.path.endsWith('/auth/logout')) {
        return _json({
          'data': {'logged_out': true, 'session_ended': true},
        }, 200);
      }
      return _json({'error': {'code': 'not_found', 'message': 'no route'}}, 404);
    });

    final auth = AuthApi(ApiClient(httpClient: api, baseUrl: _base));
    await auth.login(email: 'sara@wasalni.local', password: 'Wasalni!2026');
    await auth.logout();

    final logout = api.callsTo('/auth/logout').single;
    expect(logout.headers['authorization'], 'Bearer access-1',
        reason: 'the server needs the access token to know which session to end');
    expect(logout.body, contains('refresh-1'));
    expect(auth.isSignedIn, isFalse);

    final next = ApiClient(httpClient: api, baseUrl: _base);
    await next.restore();
    expect(next.isSignedIn, isFalse, reason: 'signing out must not leave a session behind');
  });
}
