import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/features/connected_apps/connected_apps_provider.dart';
import 'package:pocketllm_lite/features/connected_apps/phone_control_app.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/intent_action_service.dart';

class _Phone extends PlatformIntentActionService {
  _Phone(this.installed);

  final bool installed;
  final opened = <String>[];

  @override
  Future<Map<String, String>> apps() async =>
      {if (installed) 'app.blorple.control': 'Phone Control'};

  @override
  Future<AppOpened> openApp(String package, {String search = ''}) async {
    opened.add(package);
    return AppOpened.opened;
  }

  @override
  Future<bool> openPhoneHistory() async {
    opened.add('history');
    return true;
  }
}

class _Apps extends ConnectedAppsNotifier {
  _Apps(this.apps);

  final List<ConnectedApp> apps;

  @override
  Future<List<ConnectedApp>> build() async => apps;

  @override
  Future<void> remove(String package) async => state = const AsyncData([]);
}

UnifiedModel _model(String name, {String state = 'ready'}) => UnifiedModel(
      id: name,
      name: name,
      isLocal: true,
      size: 1,
      backend: 'local',
      availabilityState: state,
    );

void main() {
  Future<_Phone> open(
    WidgetTester tester, {
    required bool installed,
    required bool connected,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final phone = _Phone(installed);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          phoneControlIntentsProvider.overrideWithValue(phone),
          connectedAppsProvider.overrideWith(
            () => _Apps([
              if (connected)
                (package: 'app.blorple.control', label: 'Phone Control'),
            ]),
          ),
          unifiedModelsProvider.overrideWith(
            (ref) async => [
              _model('Qwen'),
              _model('Signed out', state: 'sign_in'),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const PhoneControlPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return phone;
  }

  testWidgets('without the app it offers the download', (tester) async {
    await open(tester, installed: false, connected: true);
    expect(find.text('Get it'), findsOneWidget);
    expect(find.text('History'), findsNothing);
    expect(find.text('Qwen'), findsNothing);
  });

  testWidgets('an app that is not connected gets no models', (tester) async {
    final phone = await open(tester, installed: true, connected: false);
    expect(find.text('Qwen'), findsNothing);
    await tester.tap(find.text('Connect'));
    expect(phone.opened, ['app.blorple.control']);
  });

  testWidgets('connected: its models and history, and no task', (tester) async {
    final phone = await open(tester, installed: true, connected: true);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('Qwen'), findsOneWidget);
    expect(find.text('Signed out'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('History'));
    expect(phone.opened, ['history']);
  });

  testWidgets('it can be removed after a second yes', (tester) async {
    await open(tester, installed: true, connected: true);
    await tester.tap(find.text('Remove Phone Control'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Connect'), findsOneWidget);
    expect(find.text('Qwen'), findsNothing);
  });

  testWidgets('fits double text and meets the guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, installed: true, connected: true, textScale: 2);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });
}
