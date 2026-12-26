import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/features/phone_control/presentation/phone_control_screen.dart';
import 'package:pocketllm_lite/features/phone_control/providers/phone_control_provider.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('pocketllm_lite/phone_control');
  final l10n = lookupAppLocalizations(const Locale('en'));
  late Directory home;
  late StorageService storage;
  late List<String> calls;
  var enabled = false;

  setUp(() async {
    home = Directory.systemTemp.createTempSync('blorple_phone_ui');
    storage = StorageService();
    await storage.init(testPath: home.path);
    calls = [];
    enabled = false;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) {
      calls.add(call.method);
      return Future.value(
        call.method == 'status'
            ? {'supported': true, 'enabled': enabled}
            : call.method == 'apps'
                ? const <Object?>[]
                : null,
      );
    });
  });

  tearDown(() async {
    await Hive.close();
    home.deleteSync(recursive: true);
  });

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          phoneModelProvider.overrideWithValue(
            (
              all: const <UnifiedModel>[],
              picked: UnifiedModel(
                id: 'm',
                name: 'Small model',
                isLocal: false,
                size: 1,
                backend: 'Ollama',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: const PhoneControlScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('says what it does first, then helps with the switch',
      (tester) async {
    await open(tester);
    expect(find.text(l10n.phoneIntroTitle), findsOneWidget);
    expect(find.text(l10n.phoneIntroModel), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(l10n.phoneTurnOn),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(l10n.phoneTurnOn));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text(l10n.phoneTurnOn));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.text(l10n.phoneSwitchTitle), findsOneWidget);
    expect(calls, isNot(contains('openSettings')));
    await tester.tap(find.text(l10n.phoneOpenSettings));
    expect(calls, contains('openSettings'));
  });

  testWidgets('asks before it turns the Android switch off', (tester) async {
    await tester.runAsync(
      () => storage.saveSetting('phone_control_agreed', true),
    );
    enabled = true;
    await open(tester);
    expect(find.text(l10n.phoneHero), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(l10n.phoneTurnOff),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(l10n.phoneTurnOff));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(l10n.phoneTurnOffConfirm), findsOneWidget);
    await tester.tap(find.text(l10n.cancel));
    await tester.pump(const Duration(milliseconds: 400));
    expect(calls, isNot(contains('turnOff')));
  });

  testWidgets('fits double text and meets touch and label guidelines',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.runAsync(
      () => storage.saveSetting('phone_control_agreed', true),
    );
    enabled = true;
    await open(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });
}
