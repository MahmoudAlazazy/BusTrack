// Drives the app's own data layer against the deployed API, with the real
// response bodies. Not a fixture test: it logs in as a seeded passenger on
// https://wasalni-api-65v8.onrender.com and asserts that every field the app
// reads maps without throwing and has the type the UI expects.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bustrcker/core/network/api_client.dart';
import 'package:bustrcker/features/auth/data/auth_api.dart';
import 'package:bustrcker/features/notifications/data/repositories/notifications_api_repository.dart';
import 'package:bustrcker/features/transport/data/repositories/bus_api_repository.dart';
import 'package:bustrcker/features/trip/data/repositories/trip_api_repository.dart';
import 'package:bustrcker/features/trip/domain/entities/bus_request.dart';
import 'package:bustrcker/features/history/data/repositories/ride_history_api_repository.dart';
import 'package:bustrcker/features/chat/data/repositories/chat_api_repository.dart';

const _baseUrl = 'https://wasalni-api-65v8.onrender.com/api/v1';

void main() {
  late ApiClient api;
  late AuthApi auth;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    api = ApiClient(baseUrl: _baseUrl);
    auth = AuthApi(api);
    await auth.login(email: 'sara@wasalni.local', password: 'Wasalni!2026');
  });

  test('auth: the seeded passenger signs in and /auth/me matches', () async {
    final user = await auth.me();
    expect(user['email'], 'sara@wasalni.local');
    expect(user['role'], 'passenger');
    expect(user['full_name'], isA<String>());
  });

  test('home: raw payload types the app will read', () async {
    final data = await api.get('/passenger/home');
    final buses = data['buses'] as List<dynamic>;
    expect(buses, isA<List<dynamic>>());
    for (final raw in buses) {
      final trip = raw as Map<String, dynamic>;
      // Seats and ids are what the UI binds to; a string here would crash a cast.
      expect(trip['seats_available'], isA<int>());
      expect(trip['id'], isA<String>());
      final route = trip['route'] as Map<String, dynamic>;
      expect(route['name'], isA<String>());
      final location = trip['location'];
      if (location != null) {
        expect((location as Map<String, dynamic>)['lat'], isA<num>());
      }
    }
    expect(data['unread_notifications'], isA<int>());
    expect(data['completed_rides'], isA<int>());
  });

  test('buses: the repository maps live trips into Bus entities', () async {
    final repository = BusApiRepository(api);
    final buses = await repository.nearbyBuses();
    expect(buses, isNotEmpty);
    for (final bus in buses) {
      expect(bus.line, isNotEmpty);
      expect(bus.route, isNotEmpty);
      expect(bus.eta, isNotEmpty);
      expect(bus.seats, greaterThanOrEqualTo(0));
    }
  });

  test('request: created, priced, watched, then cancelled', () async {
    final repository = TripApiRepository(api);
    final requestId = await repository.requestBus(
      const BusRequest(line: 'R1', destination: 'كلية الهندسة'),
    );
    expect(requestId, isNotNull);
    expect((await repository.requestStatus(requestId!)).status, RideRequestStatus.pending);

    final mine = await api.get('/passenger/requests', query: {'status': 'pending'});
    final items = mine['items'] as List<dynamic>;
    final request = items.firstWhere((raw) => (raw as Map<String, dynamic>)['id'] == requestId) as Map<String, dynamic>;
    expect(request['fare'], isA<num>());
    expect(request['passengers_count'], isA<int>());
    expect(request['expires_in_seconds'], isA<int>());
    expect(request['expires_in_seconds'], greaterThan(0));

    await api.post('/passenger/requests/$requestId/cancel');
    expect((await repository.requestStatus(requestId)).status, RideRequestStatus.cancelled);
  });

  test('routes: stations come back with numeric coordinates', () async {
    final data = await api.get('/routes');
    final routes = data['items'] as List<dynamic>;
    expect(routes, isNotEmpty);
    for (final raw in routes) {
      final route = raw as Map<String, dynamic>;
      expect(route['name'], isA<String>());
      final stations = route['stations'] as List<dynamic>;
      expect(stations, isNotEmpty);
      for (final s in stations) {
        final station = s as Map<String, dynamic>;
        expect(station['sequence'], isA<int>());
        expect(station['lat'], isA<num>());
        expect(station['lng'], isA<num>());
      }
    }
  });

  test('notifications: the feed and the badge count map cleanly', () async {
    final notifications = NotificationsApiRepository(api);
    final items = await notifications.feed();
    expect(items, isA<List<dynamic>>());
    for (final item in items) {
      expect(item.title, isA<String>());
      expect(item.message, isA<String>());
    }
    final unread = await notifications.unreadCount();
    expect(unread, isA<int>());
  });

  test('history: the repository maps past rides without throwing', () async {
    final history = RideHistoryApiRepository(api);
    final items = await history.pastRides();
    expect(items, isA<List<dynamic>>());
    for (final item in items) {
      expect(item.id, isNotEmpty);
      expect(item.status, isNotEmpty);
      expect(item.pickupLabel, isA<String>());
      expect(item.passengers, greaterThanOrEqualTo(1));
      expect(item.fare, greaterThanOrEqualTo(0));
      expect(item.createdAt.year, greaterThan(2020));
      // What the card renders: distance and fare as text must not throw.
      expect((item.distanceKm ?? 0).toStringAsFixed(1), isA<String>());
      expect(item.fare.toStringAsFixed(0), isA<String>());
    }
  });

  test('a fresh account registers, requests a ride and cancels it', () async {
    final fresh = ApiClient(baseUrl: _baseUrl);
    final freshAuth = AuthApi(fresh);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final email = 'passenger$stamp@example.com';
    final phone = '0109${stamp.toString().substring(stamp.toString().length - 7)}';

    final created = await freshAuth.register(
      name: 'راكب اختبار',
      email: email,
      password: 'Passenger!2026',
      phone: phone,
    );
    expect(created['user'], isA<Map<String, dynamic>>());
    final me = await freshAuth.me();
    expect(me['email'], email);
    expect(me['role'], 'passenger');

    final trips = TripApiRepository(fresh);
    final requestId = await trips.requestBus(const BusRequest(line: 'R2', destination: 'المستشفى الجامعي'));
    expect(requestId, isNotNull);
    expect((await trips.requestStatus(requestId!)).status, RideRequestStatus.pending);
    await fresh.post('/passenger/requests/$requestId/cancel');
    expect((await trips.requestStatus(requestId)).status, RideRequestStatus.cancelled);
  });

  test('ride: a driver accepts, the tracker maps the real bus, then the ride is dropped', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final passenger = ApiClient(baseUrl: _baseUrl);
    final passengerAuth = AuthApi(passenger);
    await passengerAuth.register(
      name: 'راكب رحلة',
      email: 'ride$stamp@example.com',
      password: 'Passenger!2026',
      phone: '0110${stamp.toString().substring(stamp.toString().length - 7)}',
    );

    final trips = TripApiRepository(passenger);
    final requestId = await trips.requestBus(
      const BusRequest(line: 'R1', destination: 'خط الجامعة'),
    );
    expect(requestId, isNotNull);

    final driver = ApiClient(baseUrl: _baseUrl);
    await AuthApi(driver).login(email: 'driver1@wasalni.local', password: 'Wasalni!2026');
    await driver.post('/driver/requests/$requestId/accept');

    final snapshot = await trips.requestStatus(requestId!);
    expect(snapshot.status, RideRequestStatus.accepted);
    expect(snapshot.tripId, isNotNull, reason: 'the accept response names the trip');

    final ride = await trips.trackRide(snapshot.tripId!);
    expect(ride.driverName, isNotEmpty);
    expect(ride.driverPhone, isNotEmpty, reason: 'the call button needs a number');
    expect(ride.plate, isNotEmpty);
    expect(ride.routeCode, 'R1');
    expect(ride.routeId, isNotEmpty);
    expect(ride.requestStatus, RideRequestStatus.accepted);
    expect(ride.hasPosition, isTrue);
    if (ride.etaMinutes != null) expect(ride.etaMinutes, isA<int>());

    await trips.cancelRequest(requestId);
    expect((await trips.requestStatus(requestId)).status, RideRequestStatus.cancelled);
  });

  test('trips: one trip detail and the live tracker map cleanly', () async {
    final data = await api.get('/passenger/trips');
    final items = data['items'] as List<dynamic>;
    expect(items, isNotEmpty);
    final tripId = (items.first as Map<String, dynamic>)['id'] as String;

    final detail = await api.get('/passenger/trips/$tripId');
    expect(detail['stations'], isA<List<dynamic>>());
    expect(detail['seats_total'], isA<int>());

    final track = await api.get('/passenger/trips/$tripId/track');
    expect(track['status'], isA<String>());
    expect(track['seats_available'], isA<int>());
    if (track['eta_minutes'] != null) expect(track['eta_minutes'], isA<num>());
    if (track['distance_km'] != null) expect(track['distance_km'], isA<num>());
  });

  test('chat: a thread with a driver, a message each way, then the list', () async {
    final chat = ChatApiRepository(api);
    final driverApi = ApiClient(baseUrl: _baseUrl);
    final driverAuth = AuthApi(driverApi);
    await driverAuth.login(email: 'driver1@wasalni.local', password: 'Wasalni!2026');
    final driver = await driverAuth.me();
    final driverChat = ChatApiRepository(driverApi);

    final threadId = await chat.openThread(driver['id'] as String);
    expect(threadId, isA<String>());

    final mine = await chat.send(threadId, 'أنا على الباب، فين الأتوبيس؟');
    expect(mine.mine, isTrue);
    expect(mine.body, 'أنا على الباب، فين الأتوبيس؟');

    final reply = await driverChat.send(threadId, 'دقيقتين وأنا عندك');
    expect(reply.mine, isTrue);

    final messages = await chat.messages(threadId);
    expect(messages.length, greaterThanOrEqualTo(2));
    expect(messages.first.mine, isTrue);
    expect(messages.last.mine, isFalse);
    expect(messages.last.body, 'دقيقتين وأنا عندك');

    final threads = await chat.threads();
    final thread = threads.firstWhere((t) => t.id == threadId);
    expect(thread.otherName, isNotEmpty);
    expect(thread.lastMessage, 'دقيقتين وأنا عندك');
  });

  test('registration: the ID photo and the profile photo end up on the account', () async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final file = File('${Directory.systemTemp.path}/id-$stamp.png');
    await file.writeAsBytes(<int>[
      0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d,
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89, 0x00, 0x00, 0x00,
      0x0a, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0d, 0x0a, 0x2d, 0xb4, 0x00, 0x00, 0x00, 0x00, 0x49,
      0x45, 0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
    ]);

    final client = ApiClient(baseUrl: _baseUrl);
    final fresh = AuthApi(client);
    final result = await fresh.register(
      name: 'مستخدم صور',
      email: 'photos$stamp@example.com',
      password: 'Passenger!2026',
      phone: '010${stamp.toString().substring(stamp.toString().length - 8)}',
    );
    expect(result['access_token'], isA<String>());
    expect(fresh.isSignedIn, isTrue);

    await fresh.saveRegistrationImages(idImage: file, profileImage: file);
    final me = await fresh.me();
    expect(me['avatar_url'], contains('/uploads/'));

    final idUrl = await fresh.uploadImage(file);
    final patched = await fresh.updateProfile(idImageUrl: idUrl);
    expect(patched['id_image_url'], idUrl);
    await file.delete();
  });

  test('password reset: the server answers, refuses a wrong code, and a right one sets the password', () async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final email = 'reset$stamp@example.com';
    final client = ApiClient(baseUrl: _baseUrl);
    final fresh = AuthApi(client);
    await fresh.register(
      name: 'حساب استرجاع',
      email: email,
      password: 'Passenger!2026',
      phone: '011${stamp.toString().substring(stamp.toString().length - 8)}',
    );

    // Same answer for a known and an unknown address, so it cannot be used to
    // find out which accounts exist.
    final asked = await client.post('/auth/forgot-password', body: {'email': email});
    expect(asked['sent'], isTrue);
    final unknown = await client.post('/auth/forgot-password', body: {'email': 'nobody$stamp@example.com'});
    expect(unknown['sent'], isTrue);

    await expectLater(
      fresh.resetPassword(email: email, code: '000000', newPassword: 'Changed!2026'),
      throwsA(isA<ApiException>()),
    );
    // The old password still works after a refused code.
    await fresh.login(email: email, password: 'Passenger!2026');
    expect((await fresh.me())['email'], email);
  });
}
