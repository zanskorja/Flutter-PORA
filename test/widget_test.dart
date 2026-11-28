import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_platform_demo/main.dart';

void main() {
  testWidgets('counter increments and resets on the shared screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterPlatformDemo());

    expect(find.text('Counter: 0'), findsOneWidget);
    await tester.tap(find.text('Increment'));
    await tester.pump();
    expect(find.text('Counter: 1'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(find.text('Counter: 0'), findsOneWidget);
  });

  testWidgets('screen identifies the selected Flutter platform', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlutterPlatformDemo());
    expect(find.textContaining('Platform:'), findsOneWidget);
  });

  testWidgets('battery channel reports a missing native implementation', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      const channel = MethodChannel('pora.platform/battery');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => throw MissingPluginException(),
          );
      await tester.pumpWidget(const FlutterPlatformDemo());

      await tester.ensureVisible(find.text('Read battery'));
      await tester.tap(find.text('Read battery'));
      await tester.pumpAndSettle();

      expect(
        find.text('Battery level: Native implementation missing'),
        findsOneWidget,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('battery channel displays a platform exception', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      const channel = MethodChannel('pora.platform/battery');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => throw PlatformException(
              code: 'battery_unavailable',
              message: 'Battery state unavailable',
            ),
          );
      await tester.pumpWidget(const FlutterPlatformDemo());

      await tester.ensureVisible(find.text('Read battery'));
      await tester.tap(find.text('Read battery'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Battery level: battery_unavailable: Battery state unavailable',
        ),
        findsOneWidget,
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
