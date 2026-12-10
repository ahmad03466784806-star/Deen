import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:deen/janaza_page.dart';

void main() {
  testWidgets('Janazah page shows the four-stage visual summary',
      (WidgetTester tester) async {
    await tester.view.setPhysicalSize(const Size(900, 1600));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: JanazaPage()),
    );
    await tester.pump();

    expect(find.text('Visual step summary'), findsOneWidget);
    expect(find.text('Pehli takbeer'), findsOneWidget);
    expect(find.text('Doosri takbeer'), findsOneWidget);
    expect(find.text('Teesri takbeer'), findsOneWidget);
    expect(find.text('Chauthi takbeer'), findsOneWidget);
  });
}
