import 'package:blorple_phone_control/connect_globe.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget globe({required bool open, required VoidCallback onOpened}) =>
      MaterialApp(
        home: Scaffold(
          body: ConnectGlobe(
            label: 'Connecting',
            open: open,
            onOpened: onOpened,
          ),
        ),
      );

  testWidgets('it turns while connecting and opens once', (tester) async {
    var opened = 0;
    await tester.pumpWidget(globe(open: false, onOpened: () => opened++));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Connecting'), findsOneWidget);
    expect(opened, 0);

    await tester.pumpWidget(globe(open: true, onOpened: () => opened++));
    await tester.pump(const Duration(milliseconds: 700));
    expect(opened, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(opened, 1);
  });

  testWidgets('without animations it opens at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    var opened = 0;
    await tester.pumpWidget(globe(open: false, onOpened: () => opened++));
    await tester.pumpWidget(globe(open: true, onOpened: () => opened++));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });
}
