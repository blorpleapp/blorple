import 'package:blorple_phone_control/l10n/app_localizations.dart';
import 'package:blorple_phone_control/main.dart';
import 'package:blorple_phone_control/services/blorple_link.dart';
import 'package:blorple_phone_control/services/updater.dart';
import 'package:blorple_phone_control/settings.dart';
import 'package:blorple_phone_control/blorple_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Link extends BlorpleLink {
  LinkResult result = LinkResult.ok;
  List<BlorpleModel> list = const [
    BlorpleModel(id: 'a', name: 'First model'),
    BlorpleModel(id: 'b', name: 'Chat model', selected: true),
  ];
  var asked = 0;
  var _open = false;

  @override
  bool get isConnected => _open;

  @override
  Future<LinkResult> connect() async {
    asked++;
    _open = result == LinkResult.ok;
    return result;
  }

  @override
  Future<List<BlorpleModel>> models() async => list;
}

class _NoUpdates extends Updater {
  @override
  Future<void> check() async {}
}

class _Update extends _NoUpdates {
  @override
  UpdateState build() => (
        update: AppUpdate(
          version: '1.2.3',
          url: Uri.https('github.com'),
          sha256: '',
        ),
        step: UpdateStep.needsPermission,
        progress: 0,
      );
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = lookupAppLocalizations(const Locale('en'));
  late List<String> calls;
  late _Link link;
  var isOn = false;

  setUp(() {
    calls = [];
    link = _Link();
    isOn = false;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('blorple_control/phone'),
      (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'isOn' => isOn,
          'apps' => const <Object?>[],
          _ => null,
        };
      },
    );
  });

  Future<void> open(
    WidgetTester tester, {
    Map<String, Object> saved = const {},
    double textScale = 1,
    Updater Function() updater = _NoUpdates.new,
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider
              .overrideWithValue(await SharedPreferences.getInstance()),
          blorpleLinkProvider.overrideWithValue(link),
          updaterProvider.overrideWith(updater),
        ],
        child: const PhoneControlApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(text));
    await tester.pump();
    await tester.tap(find.text(text));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  const ready = {'agreed': true, 'blorple_connected': true};

  testWidgets('explains itself, connects, then helps with the switch',
      (tester) async {
    await open(tester);
    expect(find.text(l10n.phoneIntroTitle), findsOneWidget);
    expect(find.text(l10n.phoneIntroModel), findsOneWidget);
    expect(link.asked, 0);

    await tapText(tester, l10n.phoneTurnOn);
    expect(find.text(l10n.linkConnectTitle), findsOneWidget);
    await tapText(tester, l10n.linkConnectButton);
    expect(link.asked, 1);

    expect(find.text(l10n.phoneSwitchTitle), findsOneWidget);
    expect(calls, isNot(contains('openSettings')));
    await tapText(tester, l10n.phoneOpenSettings);
    expect(calls, contains('openSettings'));
  });

  testWidgets('connects by itself once Blorple allowed it', (tester) async {
    isOn = true;
    await open(tester, saved: ready);
    expect(link.asked, 1);
    expect(find.text(l10n.phoneHero), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Chat model'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets('says what is missing in Blorple', (tester) async {
    isOn = true;
    link.result = LinkResult.missing;
    await open(tester, saved: ready);
    expect(find.text(l10n.linkGetTitle), findsOneWidget);

    link.result = LinkResult.old;
    await tapText(tester, l10n.phoneContinue);
    expect(find.text(l10n.linkOld), findsOneWidget);

    link
      ..result = LinkResult.ok
      ..list = const [];
    await tapText(tester, l10n.phoneContinue);
    expect(find.text(l10n.phoneNoModel), findsOneWidget);
    expect(find.text(l10n.linkOpen), findsOneWidget);
  });

  testWidgets('offers an update and says what Android needs', (tester) async {
    await open(tester, updater: _Update.new);
    expect(find.text(l10n.updateTo('1.2.3')), findsOneWidget);
    expect(find.text(l10n.updateAllow), findsOneWidget);
  });

  testWidgets('asks before it turns the Android switch off', (tester) async {
    isOn = true;
    await open(tester, saved: ready);
    await tapText(tester, l10n.phoneTurnOff);
    expect(find.text(l10n.phoneTurnOffConfirm), findsOneWidget);
    await tester.tap(find.text(l10n.cancel));
    await tester.pump(const Duration(milliseconds: 400));
    expect(calls, isNot(contains('turnOff')));
  });

  for (final (name, saved, on) in [
    ('first page', const <String, Object>{}, false),
    ('connect page', const <String, Object>{'agreed': true}, false),
    ('switch page', ready, false),
    ('task page', ready, true),
  ]) {
    testWidgets('$name fits double text and meets the guidelines',
        (tester) async {
      final semantics = tester.ensureSemantics();
      isOn = on;
      await open(tester, saved: saved, textScale: 2);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
