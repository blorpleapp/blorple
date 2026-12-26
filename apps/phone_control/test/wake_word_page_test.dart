import 'package:blorple_phone_control/l10n/app_localizations.dart';
import 'package:blorple_phone_control/services/wake_word.dart';
import 'package:blorple_phone_control/wake_word_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = lookupAppLocalizations(const Locale('en'));
  late List<MethodCall> calls;
  late List<(String, int)> recordings;
  var allowed = true;

  setUp(() {
    calls = [];
    allowed = true;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('blorple_control/wake'),
      (call) async {
        calls.add(call);
        if (call.method == 'record') {
          await Future<void>.delayed(const Duration(seconds: 1));
          final (outcome, count) = recordings.removeAt(0);
          return {'outcome': outcome, 'count': count};
        }
        return switch (call.method) {
          'allow' => allowed,
          'state' || 'learn' => const {'trained': true, 'on': true},
          _ => null,
        };
      },
    );
  });

  List<String> methods() => [for (final call in calls) call.method];

  Future<void> open(WidgetTester tester) => tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: WakeWordPage(words: 'Hello Blorple'),
          ),
        ),
      );

  testWidgets('learns the name after five good recordings', (tester) async {
    recordings = [
      ('ok', 1),
      ('quiet', 1),
      ('ok', 2),
      ('different', 2),
      ('ok', 3),
      ('ok', 4),
      ('ok', 5),
    ];
    await open(tester);
    await tester.enterText(find.byType(EditableText), ' Hey Bob ');
    await tester.tap(find.text(l10n.phoneStart));
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.wakeSay('Hey Bob')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(l10n.wakeQuiet), findsOneWidget);
    expect(methods(), isNot(contains('learn')));

    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    expect(find.text(l10n.wakeDone('Hey Bob')), findsOneWidget);
    expect(calls.last.method, 'learn');
    expect(calls.last.arguments, {'words': 'Hey Bob'});
    expect(methods(), contains('begin'));
    expect(WakeWord.recordings, 5);
  });

  testWidgets('a name that is too short can be changed', (tester) async {
    recordings = [('short', 0), ('short', 0)];
    await open(tester);
    await tester.tap(find.text(l10n.phoneStart));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    // The first one may only have been cut off.
    expect(find.text(l10n.wakeQuiet), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text(l10n.wakeShort), findsOneWidget);
    expect(find.byType(EditableText), findsOneWidget);
    expect(methods().last, 'leave');
  });

  testWidgets('nothing is recorded without the permission', (tester) async {
    allowed = false;
    await open(tester);
    await tester.tap(find.text(l10n.phoneStart));
    await tester.pump();
    await tester.pump();
    expect(find.text(l10n.wakeAllow), findsOneWidget);
    expect(methods(), ['state', 'allow']);
  });

  testWidgets('leaving the page gives the microphone back', (tester) async {
    recordings = [('ok', 1), ('ok', 2)];
    await open(tester);
    await tester.tap(find.text(l10n.phoneStart));
    await tester.pump();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(methods().last, 'leave');
  });
}
