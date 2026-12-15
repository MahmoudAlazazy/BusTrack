// Renders the screens added in this pass (saved places, chat list, chat, reset
// password, registration) with the app's own theme and a real Arabic font, so
// the layout is looked at instead of assumed.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bustrcker/core/localization/app_localizations.dart';
import 'package:bustrcker/core/usecase/usecase.dart';
import 'package:bustrcker/features/app/presentation/app.dart';
import 'package:bustrcker/features/auth/presentation/register_page.dart';
import 'package:bustrcker/features/auth/presentation/reset_password_page.dart';
import 'package:bustrcker/features/chat/domain/entities/chat_message.dart';
import 'package:bustrcker/features/chat/domain/entities/chat_thread.dart';
import 'package:bustrcker/features/chat/domain/repositories/chat_repository.dart';
import 'package:bustrcker/features/chat/presentation/chat_conversation_page.dart';
import 'package:bustrcker/features/chat/presentation/chat_threads_page.dart';
import 'package:bustrcker/features/home/presentation/home_page.dart';
import 'package:bustrcker/features/saved_places/domain/entities/saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/add_saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/delete_saved_place.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/get_saved_places.dart';
import 'package:bustrcker/features/saved_places/domain/usecases/update_saved_place.dart';
import 'package:bustrcker/features/saved_places/presentation/saved_places_controller.dart';

class _FakePlaces implements SavedPlacesRepository {
  final places = <SavedPlace>[
    const SavedPlace(id: '1', label: 'المنزل', address: 'شارع الجمهورية، سوهاج'),
    const SavedPlace(id: '2', label: 'الجامعة', address: 'جامعة سوهاج، المدينة الجامعية'),
  ];

  @override
  Future<List<SavedPlace>> fetchPlaces() async => List.unmodifiable(places);

  @override
  Future<SavedPlace> addPlace(String label, String address) async =>
      const SavedPlace(id: '3', label: '', address: '');

  @override
  Future<SavedPlace> updatePlace(SavedPlace place) async => place;

  @override
  Future<void> deletePlace(String id) async {}
}

class _FakeChat implements ChatRepository {
  @override
  Future<List<ChatThread>> threads() async => const [
    ChatThread(
      id: 't1',
      otherId: 'd1',
      otherName: 'أحمد محمد علي',
      otherRole: 'driver',
      lastMessage: 'دقيقتين وأنا عندك',
      unread: 2,
    ),
    ChatThread(
      id: 't2',
      otherId: 'd2',
      otherName: 'محمود حسن',
      otherRole: 'driver',
      lastMessage: 'أنا على أول الشارع',
      unread: 0,
    ),
  ];

  @override
  Future<List<ChatMessage>> messages(String threadId) async => [
    ChatMessage(id: 'm1', body: 'أنا على الباب، فين الأتوبيس؟', mine: true, sentAt: DateTime(2026, 12, 15, 8, 30)),
    ChatMessage(id: 'm2', body: 'قريب، دقيقتين وأنا عندك', mine: false, sentAt: DateTime(2026, 12, 15, 8, 31)),
    ChatMessage(id: 'm3', body: 'تمام، مستنيك عند مدخل الجامعة', mine: true, sentAt: DateTime(2026, 12, 15, 8, 32)),
  ];

  @override
  Future<ChatMessage> send(String threadId, String body) async =>
      ChatMessage(id: 'x', body: body, mine: true, sentAt: DateTime.now());

  @override
  Future<String> openThread(String otherUserId, {String? rideRequestId}) async => 't1';

  @override
  Future<void> markRead(String threadId) async {}
}

const _shotKey = Key('shot');
const _latinFamily = 'Roboto';
const _arabicFamily = 'NotoSansArabic';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  var loaded = false;
  for (final path in paths) {
    final file = File(path);
    if (!file.existsSync()) continue;
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)));
    loaded = true;
  }
  if (loaded) await loader.load();
}

ThemeData _theme(Brightness brightness) {
  final base = BusTrackApp.buildTheme(brightness);
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: _latinFamily, fontFamilyFallback: const [_arabicFamily]),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: _latinFamily, fontFamilyFallback: const [_arabicFamily]),
  );
}

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: _theme(Brightness.light),
  home: Directionality(textDirection: TextDirection.rtl, child: RepaintBoundary(key: _shotKey, child: child)),
);

Future<void> _capture(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont(_latinFamily, const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Bold.ttf',
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/Roboto-Medium.ttf',
    ]);
    await _loadFont(_arabicFamily, const [
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf',
    ]);
    await _loadFont('MaterialIcons', const [
      '/home/sandbox/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => '/tmp',
    );
  });

  testWidgets('saved places with real saved data', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final repository = _FakePlaces();
    final controller = SavedPlacesController(
      getSavedPlaces: GetSavedPlaces(repository),
      addSavedPlace: AddSavedPlace(repository),
      updateSavedPlace: UpdateSavedPlace(repository),
      deleteSavedPlace: DeleteSavedPlace(repository),
    );
    await tester.pumpWidget(_wrap(SavedPlacesPage(controller: controller)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الجامعة'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/places.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('chat list', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(ChatThreadsPage(repository: _FakeChat())));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('أحمد محمد علي'), findsOneWidget);
    expect(find.text('دقيقتين وأنا عندك'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/chat_list.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('chat conversation', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(ChatConversationPage(threadId: 't1', title: 'أحمد محمد علي', repository: _FakeChat())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('أنا على الباب، فين الأتوبيس؟'), findsOneWidget);
    expect(find.text('قريب، دقيقتين وأنا عندك'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/chat_conversation.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reset password', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const ResetPasswordPage(email: 'sara@wasalni.local')));
    await tester.pump();
    expect(find.textContaining('sara@wasalni.local'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/reset_password.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('registration with the phone field', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(const RegisterPage()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await _capture(tester, '/tmp/register.png');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
