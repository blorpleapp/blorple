import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/code/domain/code_models.dart';
import 'package:pocketllm_lite/features/code/domain/usage_models.dart';
import 'package:pocketllm_lite/features/code/presentation/screens/code_usage_screen.dart';
import 'package:pocketllm_lite/features/code/providers/code_providers.dart';
import 'package:pocketllm_lite/features/code/services/bridge_client.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _Devices extends CodeDevicesNotifier {
  @override
  CodeDevicesState build() => const CodeDevicesState(
        devices: [
          BridgeDevice(
            id: 'd1',
            name: 'Termux',
            backend: ShellBackendType.termux,
          ),
        ],
        activeDeviceId: 'd1',
      );

  @override
  Future<String?> tokenForDevice(String deviceId) async => 'tok';
}

class _Storage extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    values[key] = value;
  }
}

String _limits(DateTime reset) => jsonEncode({
      'checkedAt': DateTime.now().toUtc().toIso8601String(),
      'agents': [
        {
          'id': 'opencode',
          'name': 'OpenCode',
          'state': 'not_reported',
        },
        {
          'id': 'claude',
          'name': 'Claude Agent',
          'state': 'ok',
          'plan': 'pro',
          'groups': [
            {
              'limits': [
                {
                  'id': 'five_hour',
                  'windowMinutes': 300,
                  'usedPercent': 10.4,
                  'resetsAt': reset.toUtc().toIso8601String(),
                },
              ],
            },
          ],
        },
        {
          'id': 'agy',
          'name': 'Antigravity',
          'state': 'ok',
          'groups': [
            {
              'name': 'Gemini Models',
              'models': ['Gemini Neon', 'Gemini Carbon'],
              'limits': [
                {'id': 'w', 'windowMinutes': 10080, 'usedPercent': 97},
              ],
            },
          ],
        },
      ],
    });

final _tokens = jsonEncode({
  'checkedAt': DateTime.now().toUtc().toIso8601String(),
  'today': '2026-12-22',
  'days': [
    {
      'agent': 'claude',
      'model': 'claude-opus-5-6',
      'day': '2026-12-22',
      'input': 1000,
      'output': 500,
      'cacheRead': 8000,
      'cacheWrite': 500,
    },
    {
      'agent': 'claude',
      'model': 'claude-haiku-5-5',
      'day': '2026-12-01',
      'input': 90000,
      'output': 0,
      'cacheRead': 0,
      'cacheWrite': 0,
    },
  ],
});

void main() {
  late _Storage storage;
  setUp(() => storage = _Storage());

  Future<List<Uri>> open(
    WidgetTester tester,
    Future<http.Response> Function(http.Request) answer, {
    Size size = const Size(400, 1400),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final asked = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          codeDevicesProvider.overrideWith(_Devices.new),
          storageServiceProvider.overrideWithValue(storage),
          localBridgeClientProvider.overrideWithValue(
            LocalBridgeClient(
              httpClient: MockClient((request) {
                asked.add(request.url);
                return answer(request);
              }),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
            ),
            child: child!,
          ),
          home: const CodeUsageScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
    return asked;
  }

  Future<http.Response> good(http.Request request) async => http.Response(
        request.url.path.endsWith('limits')
            ? _limits(DateTime.now().add(const Duration(hours: 4, minutes: 12)))
            : _tokens,
        200,
      );

  testWidgets('shows what is left, agents with limits first, and saves it',
      (tester) async {
    await open(tester, good);

    expect(find.text('Claude Agent'), findsOneWidget);
    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('5 hours'), findsOneWidget);
    expect(find.text('89% left'), findsOneWidget);
    expect(find.textContaining('Resets in 4h'), findsOneWidget);
    expect(find.text('Gemini Neon · Gemini Carbon'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('3% left'), findsOneWidget);
    expect(find.text('Does not report limits'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Claude Agent')).dy,
      lessThan(tester.getTopLeft(find.text('OpenCode')).dy),
    );
    expect(
      storage.values['${AppConstants.codeUsagePrefixKey}d1'],
      contains('five_hour'),
    );
  });

  testWidgets('adds up tokens by model for the chosen period', (tester) async {
    await open(tester, good);
    await tester.tap(find.text('By model'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('10K tokens'), findsOneWidget);
    expect(find.text('claude-opus-5-6'), findsOneWidget);
    expect(find.text('claude-haiku-5-5'), findsNothing);
    // Cache writes count as input.
    expect(find.text('1.5K in · 500 out · 8K cached'), findsWidgets);
    expect(
      find.text('Antigravity does not report tokens by model'),
      findsOneWidget,
    );

    await tester.tap(find.text('30 days'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('100K tokens'), findsOneWidget);
    expect(find.text('claude-haiku-5-5'), findsOneWidget);
  });

  testWidgets('keeps the last reading when the device is unreachable',
      (tester) async {
    storage.values['${AppConstants.codeUsagePrefixKey}d1'] = jsonEncode({
      'limits': jsonDecode(
        _limits(DateTime.now().subtract(const Duration(minutes: 1))),
      ),
    });
    await open(tester, (_) async => throw http.ClientException('refused'));

    expect(find.text('Could not reach Termux'), findsOneWidget);
    expect(find.text('Claude Agent'), findsOneWidget);
    // Its window ended since, so the old number is not shown as current.
    expect(find.text('89% left'), findsNothing);
    expect(find.text('Has reset. Refresh to check.'), findsOneWidget);
  });

  testWidgets('an old bridge asks for the update', (tester) async {
    await open(tester, (_) async => http.Response('404 page not found', 404));
    expect(find.text('Update the bridge to see usage'), findsOneWidget);
  });

  testWidgets('Strict Offline Mode never asks for limits', (tester) async {
    storage.values[AppConstants.strictOfflineModeKey] = true;
    final asked = await open(tester, good);
    expect(asked.map((u) => u.path), ['/v1/usage/tokens']);
    expect(
      find.text('Strict Offline Mode is on, so limits are not checked'),
      findsOneWidget,
    );
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await open(tester, good, size: const Size(320, 640), textScale: 1.8);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('By model'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  test('days cross a month and an unknown reply is empty, not a crash', () {
    final snapshot = CodeUsageSnapshot.fromReplies(
      tokens: {'today': '2026-12-02', 'days': 'nonsense'},
      limits: {
        'agents': [7]
      },
    );
    expect(snapshot.lastDays(3), ['2026-11-30', '2026-12-01', '2026-12-02']);
    expect(snapshot.byAgent(30), isEmpty);
    expect(snapshot.agents, isEmpty);
  });
}
