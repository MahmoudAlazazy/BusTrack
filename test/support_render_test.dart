// Renders the support conversation at phone size, so the two-way thread can be
// looked at instead of assumed.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bustrcker/core/localization/app_localizations.dart';
import 'package:bustrcker/features/app/presentation/app.dart';
import 'package:bustrcker/features/chat/domain/entities/chat_message.dart';
import 'package:bustrcker/features/chat/domain/entities/chat_thread.dart';
import 'package:bustrcker/features/chat/domain/repositories/chat_repository.dart';
import 'package:bustrcker/features/chat/presentation/chat_conversation_page.dart';
import 'package:bustrcker/features/support/data/support_api.dart';
import 'package:bustrcker/features/support/presentation/support_page.dart';

const _shotKey = Key('shot');

class _FakeSupportApi implements SupportApi {
  @override
  Future<List<SupportMessage>> messages() async => [
    SupportMessage(
      id: '1',
      body: 'الأتوبيس اتأخر النهارده، عايز أعرف السبب',
      mine: true,
      sentAt: DateTime(2026, 12, 15, 5, 40),
    ),
    SupportMessage(
      id: '2',
      body: 'أهلاً يا فندم، اتأخر بسبب زحمة على كورنيش النيل. شكراً إنك قلت لنا.',
      mine: false,
      sentAt: DateTime(2026, 12, 15, 5, 45),
    ),
  ];

  @override
  Future<SupportMessage> send(String body) async =>
      SupportMessage(id: '3', body: body, mine: true, sentAt: DateTime.now());

  @override
  Future<void> markRead() async {}
}

class _FakeChatRepository implements ChatRepository {
  @override
  Future<List<ChatThread>> threads() async => const [];

  @override
  Future<List<ChatMessage>> messages(String threadId) async => [
    ChatMessage(
      id: 'm1',
      body: 'مساء الخير، أنا في محطة كلية الهندسة',
      mine: true,
      sentAt: DateTime(2026, 12, 15, 5, 40),
    ),
    ChatMessage(
      id: 'm2',
      body: 'أهلاً، وصلت في الطريق خلال 5 دقايق',
      mine: false,
      sentAt: DateTime(2026, 12, 15, 5, 41),
    ),
  ];

  @override
  Future<ChatMessage> send(String threadId, String body) async => ChatMessage(
    id: 'm3',
    body: body,
    mine: true,
    sentAt: DateTime.now(),
  );

  @override
  Future<String> openThread(String otherUserId, {String? rideRequestId}) async =>
      'thread-1';

  @override
  Future<void> markRead(String threadId) async {}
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
  });

  testWidgets('the chat thread shows both sides', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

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
          home: ChatConversationPage(
            threadId: 'thread-1',
            title: 'أحمد محمد علي',
            repository: _FakeChatRepository(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('كلية الهندسة'), findsOneWidget);
    expect(find.textContaining('وصلت في الطريق'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/chat_thread.png').writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the support thread shows both sides', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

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
          home: SupportPage(api: _FakeSupportApi()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('الأتوبيس اتأخر'), findsOneWidget);
    expect(find.textContaining('كورنيش النيل'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_shotKey));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/support_thread.png').writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
