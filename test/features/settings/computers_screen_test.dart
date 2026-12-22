import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/settings/presentation/providers/paired_computers_provider.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/computers_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/widgets/connect_device_sheet.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/models/local_model.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/paired_host.dart';
import 'package:pocketllm_lite/services/paired_host_finder.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';

final _fingerprint = 'ab' * 32;
final _key = 'blrm_${'a' * 64}';

class _Registry extends RemoteProviderRegistry {
  _Registry([List<RemoteProviderConfig> saved = const []]) : saved = [...saved];

  final List<RemoteProviderConfig> saved;

  @override
  Future<List<RemoteProviderConfig>> load() async => [...saved];
  @override
  Future<void> save(RemoteProviderConfig config) async {
    await delete(config.id);
    saved.add(config);
  }

  @override
  Future<void> delete(String id) async =>
      saved.removeWhere((item) => item.id == id);
}

class _Models extends ModelManagerNotifier {
  @override
  ModelManagerState build() => const ModelManagerState(
        models: {
          'phone': LocalModel(
            id: 'phone',
            name: 'Phone model',
            downloadUrl: '',
            fileSizeInBytes: 1,
            status: DownloadStatus.downloaded,
          ),
        },
      );
}

void main() {
  RemoteProviderConfig saved({String? url, String? fallback = 'phone'}) =>
      RemoteProviderConfig(
        id: 'computer-${_fingerprint.substring(0, 12)}',
        name: 'Desk',
        baseUrl: url ?? 'https://192.168.1.20:8766',
        apiKey: _key,
        modelId: 'big',
        paired: true,
        certificateSha256: _fingerprint,
        fallbackModelId: fallback,
      );

  Future<void> open(
    WidgetTester tester,
    _Registry registry, {
    PairedHostLink? link,
    List<FoundHost> onNetwork = const [],
    String? wantedKey,
    bool answers = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final client = MockClient((request) async {
      if (!answers) throw http.ClientException('gone');
      final sent = request.headers['Authorization'];
      if (wantedKey != null && sent != 'Bearer $wantedKey') {
        return http.Response('{}', 401);
      }
      return http.Response(
        jsonEncode({
          'data': [
            {'id': 'big'},
            {'id': 'small'},
          ],
        }),
        200,
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remoteProviderRegistryProvider.overrideWithValue(registry),
          modelManagerProvider.overrideWith(_Models.new),
          localNetworkAddressesProvider
              .overrideWith((_) async => ['192.168.1.4']),
          pairedHostServiceProvider.overrideWithValue(
            (config) => PairedHostInferenceService(
              config,
              network: NetworkGateway(client: client),
            ),
          ),
          pairedHostFinderProvider.overrideWithValue(
            () => PairedHostFinder(
              isOpen: (address, port, _) async => onNetwork.any(
                (h) => h.baseUrl.host == address && h.baseUrl.port == port,
              ),
              identify: (address, port) async => onNetwork.firstWhere(
                (h) => h.baseUrl.host == address && h.baseUrl.port == port,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ComputersScreen(link: link),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  PairedHostLink link() => PairedHostLink(
        baseUrl: Uri.parse('https://192.168.1.20:8766'),
        key: _key,
        name: 'Desk',
        fingerprint: _fingerprint,
      );

  testWidgets('a code only pairs after the person agrees', (tester) async {
    final registry = _Registry();
    await open(tester, registry, link: link());

    expect(find.text('Desk'), findsOneWidget);
    expect(find.textContaining('Encrypted'), findsOneWidget);
    expect(find.text('2 models'), findsOneWidget);
    expect(find.textContaining(_key), findsNothing);
    expect(registry.saved, isEmpty);

    await tester.tap(find.text('Pair'));
    await tester.pumpAndSettle();
    final computer = registry.saved.single;
    expect(computer.paired, isTrue);
    expect(computer.certificateSha256, _fingerprint);
    expect(computer.pairedModels, ['big', 'small']);
    expect(computer.fallbackModelId, 'phone');
    expect(find.text('Connected'), findsOneWidget);
  });

  testWidgets('pairing again keeps the choices made', (tester) async {
    final registry = _Registry([
      saved(fallback: null).copyWith(name: 'My desk', supportsVision: true),
    ]);
    await open(tester, registry, link: link());
    await tester.tap(find.text('Pair'));
    await tester.pumpAndSettle();
    final computer = registry.saved.single;
    expect(computer.name, 'My desk');
    expect(computer.supportsVision, isTrue);
    expect(computer.fallbackModelId, isNull);
  });

  testWidgets('a computer that is off cannot be paired', (tester) async {
    final registry = _Registry();
    await open(tester, registry, link: link(), answers: false);
    expect(find.text('Not reachable'), findsOneWidget);
    expect(find.text('Pair'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
    expect(registry.saved, isEmpty);
  });

  testWidgets('finds a server, warns about encryption and asks for its key',
      (tester) async {
    final registry = _Registry();
    await open(
      tester,
      registry,
      onNetwork: [
        FoundHost(
          baseUrl: Uri.parse('http://192.168.1.30:1234'),
          name: 'LM Studio',
          needsKey: true,
        ),
      ],
      wantedKey: 'right-key',
    );
    await tester.tap(find.text('Find on this network'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LM Studio'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not encrypted'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).last, 'right-key');
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pair').last);
    await tester.pumpAndSettle();
    expect(registry.saved.single.apiKey, 'right-key');
    expect(registry.saved.single.certificateSha256, isNull);
  });

  testWidgets('follows a paired computer to its new address', (tester) async {
    final registry = _Registry([saved()]);
    await open(
      tester,
      registry,
      onNetwork: [
        FoundHost(
          baseUrl: Uri.parse('https://192.168.1.77:8766'),
          name: 'Blorple',
          fingerprint: _fingerprint,
          needsKey: true,
        ),
      ],
    );
    await tester.tap(find.text('Find on this network'));
    await tester.pumpAndSettle();
    expect(registry.saved.single.baseUrl, 'https://192.168.1.77:8766');
    expect(registry.saved.single.apiKey, _key);
    expect(find.text('Paired'), findsOneWidget);
  });

  testWidgets('says so when nothing is found', (tester) async {
    await open(tester, _Registry());
    expect(find.text('No computers yet'), findsOneWidget);
    await tester.tap(find.text('Find on this network'));
    await tester.pumpAndSettle();
    expect(find.text('No model server found'), findsOneWidget);
  });

  testWidgets('changes what happens when it is off, and removes it',
      (tester) async {
    final registry = _Registry([saved()]);
    await open(tester, registry);
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    expect(find.text('small'), findsOneWidget);

    await tester.tap(find.text('Phone model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show a message').last);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 20)); // Closes the sheet.
    await tester.pumpAndSettle();
    expect(registry.saved.single.fallbackModelId, isNull);

    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Desk?'), findsOneWidget);
    await tester.tap(find.text('Remove').last);
    await tester.pumpAndSettle();
    expect(registry.saved, isEmpty);
    expect(find.text('No computers yet'), findsOneWidget);
  });
}
