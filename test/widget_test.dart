import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:bustrcker/features/app/presentation/app.dart';

void main() {
  testWidgets('BusTrack app boots', (tester) async {
    await tester.pumpWidget(const BusTrackApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
