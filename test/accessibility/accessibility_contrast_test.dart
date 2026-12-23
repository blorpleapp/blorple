import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';

import 'accessibility_harness.dart';

/// Uses the test font on purpose. The colour check looks at single pixels:
/// thin letters have none in their own colour, the solid boxes of the test
/// font do. It is too wide for some rows, so layout is not checked here.
void main() {
  final harness = AccessibilityHarness();
  setUpAll(harness.setUp);

  for (final route in accessibilityRoutes) {
    for (final (name, theme) in [
      ('light', AppTheme.lightTheme),
      ('dark', AppTheme.darkTheme),
    ]) {
      testWidgets('$route: text is readable in the $name theme',
          (tester) async {
        await harness.check(tester, route, theme, [textContrastGuideline]);
        tester.takeException();
      });
    }
  }
}
