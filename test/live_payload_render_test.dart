// Renders the ride screen from a payload captured off the live API, parsed by
// the app's own repository, so the real field names and shapes are exercised.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:bustrcker/core/localization/app_localizations.dart';
import 'package:bustrcker/core/network/api_client.dart';
import 'package:bustrcker/features/app/presentation/app.dart';
import 'package:bustrcker/features/trip/data/repositories/trip_api_repository.dart';
import 'package:bustrcker/features/trip/domain/usecases/cancel_request.dart';
import 'package:bustrcker/features/trip/domain/usecases/load_completed_ride.dart';
import 'package:bustrcker/features/trip/domain/usecases/watch_ride.dart';
import 'package:bustrcker/features/trip/presentation/ride_controller.dart';
import 'package:bustrcker/features/trip/presentation/trip_page.dart';
import 'package:bustrcker/features/history/data/repositories/ride_history_api_repository.dart';
import 'package:bustrcker/features/notifications/data/repositories/notifications_api_repository.dart';
import 'package:bustrcker/features/notifications/presentation/notifications_controller.dart';
import 'package:bustrcker/features/notifications/presentation/notifications_page.dart';
import 'package:bustrcker/features/history/presentation/trip_history_controller.dart';
import 'package:bustrcker/features/profile/presentation/trip_history_page.dart';

const _shotKey = Key('shot');

/// Serves the payloads captured from the live API, so the real parsing path
/// runs without a network.
class _LivePayloads extends http.BaseClient {
  _LivePayloads(this.files);
  final Map<String, String> files;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    for (final entry in files.entries) {
      if (path.contains(entry.key)) {
        final bytes = File(entry.value).readAsBytesSync();
        return http.StreamedResponse(
          Stream.value(bytes),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
    }
    return http.StreamedResponse(Stream.value(Uint8List(0)), 404);
  }
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  var loaded = false;
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) continue;
    loader.addFont(
      Future.value(ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)),
    );
    loaded = true;
  }
  if (loaded) await loader.load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Roboto', const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf',
    ]);
    await _loadFont('NotoSansArabic', const [
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf',
    ]);
    await _loadFont('MaterialIcons', const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    // The map asks for a cache directory; tests have no plugin for it.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => '/tmp',
        );
  });

  testWidgets('the ride screen renders the live tracking payload', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final client = _LivePayloads({
      '/track': '/tmp/live/tracking.json',
      '/passenger/history': '/tmp/live/history.json',
      '/notifications': '/tmp/live/notifications.json',
    });
    final api = ApiClient(httpClient: client, baseUrl: 'https://live.test/api/v1');
    final repository = TripApiRepository(api);
    final controller = RideController(
      WatchRide(repository),
      CancelRequest(repository),
      LoadCompletedRide(RideHistoryApiRepository(api)),
      tripId: 'e6f4d447-c1b6-4e5d-9f9b-c47d717028bd',
      pollInterval: const Duration(minutes: 10),
    );
    addTearDown(controller.dispose);

    final base = BusTrackApp.buildTheme(Brightness.light);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shotKey,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: base.copyWith(
            textTheme: base.textTheme.apply(
              fontFamily: 'Roboto',
              fontFamilyFallback: const ['NotoSansArabic'],
            ),
          ),
          home: TripPage(controller: controller),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(controller.tracking, isNotNull);
    expect(controller.tracking!.routeName, isNotEmpty);
    expect(tester.takeException(), isNull);

    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/live_tracking.png').writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });

    await tester.pumpWidget(const SizedBox.shrink());

    // The notifications screen, from the same captured payload.
    final notifications = NotificationsController(
      NotificationsApiRepository(api),
    );
    addTearDown(notifications.dispose);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shotKey,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: base.copyWith(
            textTheme: base.textTheme.apply(
              fontFamily: 'Roboto',
              fontFamilyFallback: const ['NotoSansArabic'],
            ),
          ),
          home: NotificationsPage(controller: notifications),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(notifications.items, isNotEmpty);
    expect(tester.takeException(), isNull);

    final notificationsBoundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
    await tester.runAsync(() async {
      final image = await notificationsBoundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/live_notifications.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });

    await tester.pumpWidget(const SizedBox.shrink());

    // The trip history, from the same captured payload.
    // The page disposes the controller it is given, so the test does not.
    final history = TripHistoryController(RideHistoryApiRepository(api));
    await tester.pumpWidget(
      RepaintBoundary(
        key: _shotKey,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: base.copyWith(
            textTheme: base.textTheme.apply(
              fontFamily: 'Roboto',
              fontFamilyFallback: const ['NotoSansArabic'],
            ),
          ),
          home: TripHistoryPage(controller: history),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);

    final historyBoundary =
        tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
    await tester.runAsync(() async {
      final image = await historyBoundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/live_history.png').writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
