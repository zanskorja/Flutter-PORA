import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_platform_demo/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('platform demo exercises shared UI and native APIs', (
    WidgetTester tester,
  ) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.textContaining('Platform:'), findsOneWidget);
    expect(find.text('Counter: 0'), findsOneWidget);
    await tester.tap(find.text('Increment'));
    await tester.pumpAndSettle();
    expect(find.text('Counter: 1'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Counter: 0'), findsOneWidget);

    await tester.ensureVisible(find.text('Read battery'));
    await tester.tap(find.text('Read battery'));
    await tester.pumpAndSettle();
    final batteryText = tester
        .widget<Text>(find.textContaining('Battery level: '))
        .data!;
    expect(
      batteryText,
      anyOf(
        matches(RegExp(r'^Battery level: \d+%$')),
        startsWith('Battery level: battery_unavailable:'),
      ),
    );

    await tester.ensureVisible(find.text('Check'));
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
    final permissionText = tester
        .widget<Text>(find.textContaining('Status: '))
        .data!;
    expect(
      permissionText,
      isIn([
        'Status: Granted',
        'Status: Denied',
        'Status: Permanently denied',
        'Status: Restricted',
        'Status: Limited',
      ]),
    );

    expect(find.text('App state: resumed'), findsOneWidget);
    expect(find.text('• Widget initState'), findsOneWidget);
  });
}
