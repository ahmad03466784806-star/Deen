import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deen/main.dart';

void main() {
  testWidgets('DEEN app starts and bottom navigation opens Files',
      (WidgetTester tester) async {
    await tester.pumpWidget(const DeenApp());

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Assalamu Alaikum'), findsOneWidget);

    await tester.tap(find.text('Files'));
    // The app has continuously updating UI, so pump a bounded interval
    // instead of waiting for every animation/ticker to become idle.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Personal Files'), findsOneWidget);
  });
}
