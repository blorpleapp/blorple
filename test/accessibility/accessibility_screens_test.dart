import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';

import 'accessibility_harness.dart';

void main() {
  final harness = AccessibilityHarness();

  setUpAll(() async {
    await harness.setUp();
    // The test font is much wider than the real one and would report texts that
    // do not fit although they do.
    final fonts = '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    final roboto = FontLoader('Roboto');
    final wanted = RegExp(r'roboto-(regular|medium|bold)\.ttf$');
    for (final file in Directory(fonts).listSync().whereType<File>()) {
      if (!wanted.hasMatch(file.path.toLowerCase())) continue;
      final bytes = await file.readAsBytes();
      roboto.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await roboto.load();
  });

  for (final route in accessibilityRoutes) {
    testWidgets('$route: everything fits, is big enough and has a name',
        (tester) async {
      // Icons in a row under a reply only get the full width for a screen
      // reader (TapTarget.inRow).
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await harness.check(tester, route, AppTheme.lightTheme, [
        androidTapTargetGuideline,
        labeledTapTargetGuideline,
      ]);
    });
  }
}
