import 'package:flutter_test/flutter_test.dart';
import 'package:deen/main.dart';

void main() {
  testWidgets('DEEN app starts and bottom navigation opens Files',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const DeenApp(home: MainShell(initializeServices: false)),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Files'), findsOneWidget);

    await tester.tap(find.text('Files'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Personal Files'), findsOneWidget);
  });
}
