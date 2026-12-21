import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Tests run in debug mode, so they cannot see failures that only happen in a
/// release build. These checks read the source instead.
void main() {
  final sources = {
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        file.path: file.readAsStringSync(),
  };

  test('app code does not read debug-only render object state', () {
    // These getters are only assigned inside an assert. In a release build
    // they throw "LateInitializationError: Local 'result' has not been
    // initialized" (#448).
    final debugOnly = RegExp(
      r'\.debugNeeds(Layout|Paint|CompositedLayerUpdate|SemanticsUpdate)\b',
    );
    expect(
      [
        for (final MapEntry(key: path, value: source) in sources.entries)
          for (final match in debugOnly.allMatches(source))
            '$path: ${match[0]}',
      ],
      isEmpty,
    );
  });

  test('every pop callback checks didPop', () {
    // A callback that pops again for a pop that already happened completes the
    // route twice: "Bad state: Future already completed" (#412).
    final callback =
        RegExp(r'onPopInvokedWithResult:\s*\((\w+),\s*\w+\)([\s\S]{0,160})');
    var found = 0;
    for (final MapEntry(key: path, value: source) in sources.entries) {
      for (final match in callback.allMatches(source)) {
        found++;
        expect(match[1], 'didPop', reason: path);
        expect(match[2], contains('didPop'), reason: path);
      }
    }
    expect(found, greaterThan(0));
  });
}
