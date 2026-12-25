import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/design_system/pages/app_pages.dart';

/// Routes a newer page took over. Their routes stay for old links.
const _replaced = {
  '/model-browser', // Model Store
  '/settings/model-help', // Documentation
  '/settings/customization', // Appearance & Themes
};

/// The same for pages without a route.
const _replacedClasses = {'FirstModelSetupPage'}; // Model setup sheet

void main() {
  final sources = [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        (path: file.path, text: file.readAsStringSync()),
  ];

  test('every route is opened from somewhere in the app', () {
    final callers = [
      for (final source in sources)
        if (!source.path.endsWith('app_pages.dart') &&
            !source.path.endsWith('router.dart'))
          source.text,
    ];
    final unreachable = [
      for (final page in appPages)
        if (!_replaced.contains(page.route) &&
            !callers.any(
              (text) => RegExp(
                '[\'"]${RegExp.escape(page.route.split('/:').first)}[\'"/?\$]',
              ).hasMatch(text),
            ))
          page.route,
    ];
    expect(unreachable, isEmpty);
  });

  test('every page class is used', () {
    final all = sources.map((source) => source.text).join('\n');
    final unused = [
      for (final match
          in RegExp(r'^class ([A-Z]\w*(?:Screen|Page))\b', multiLine: true)
              .allMatches(all))
        // One hit is the constructor, and a second one is a use.
        if (!_replacedClasses.contains(match[1]) &&
            RegExp('\\b${match[1]}\\(').allMatches(all).length < 2)
          match[1]!,
    ];
    expect(unused, isEmpty);
  });
}
