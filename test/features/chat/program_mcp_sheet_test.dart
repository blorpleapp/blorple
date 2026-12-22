import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/program_mcp_sheet.dart';
import 'package:pocketllm_lite/features/code/domain/code_models.dart';
import 'package:pocketllm_lite/features/code/providers/code_providers.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/app_secret_service.dart';
import 'package:pocketllm_lite/services/mcp_client_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

class _Storage extends StorageService {
  @override
  dynamic getSetting(String key, {dynamic defaultValue}) => defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {}
}

class _Registry extends McpToolRegistry {
  _Registry() : super(storage: _Storage(), secrets: AppSecretService());

  McpToolServerConfig? started;
  Map<String, String>? values;

  @override
  Future<McpToolServerConfig> connectProgram(
    McpToolServerConfig server, {
    Map<String, String>? environment,
    ToolCallingService? toolService,
  }) async {
    started = server;
    values = environment;
    return server.copyWith(cachedTools: [
      McpToolDescriptor(
        serverId: server.id,
        serverName: server.name,
        toolName: 'search_notes',
        description: '',
        inputSchema: const {},
      ),
    ]);
  }
}

class _Devices extends CodeDevicesNotifier {
  _Devices(this.devices);

  final List<BridgeDevice> devices;

  @override
  CodeDevicesState build() => CodeDevicesState(
        devices: devices,
        activeDeviceId: devices.firstOrNull?.id,
      );
}

void main() {
  const termux = BridgeDevice(
    id: 'dev',
    name: 'Termux',
    backend: ShellBackendType.termux,
  );

  Future<_Registry> open(
    WidgetTester tester, {
    List<BridgeDevice> devices = const [termux],
  }) async {
    tester.view.physicalSize = const Size(1080, 3000);
    addTearDown(tester.view.reset);
    final registry = _Registry();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(_Storage()),
        mcpToolRegistryProvider.overrideWithValue(registry),
        toolCallingServiceProvider.overrideWithValue(ToolCallingService()),
        codeDevicesProvider.overrideWith(() => _Devices(devices)),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ProgramMcpSheet()),
      ),
    ));
    await tester.pumpAndSettle();
    return registry;
  }

  Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(EditableText),
      );

  testWidgets('nothing runs before the exact command is approved',
      (tester) async {
    final registry = await open(tester);
    await tester.enterText(
      field('mcp-program-command'),
      'npx -y "notes server" --dir /sdcard',
    );
    await tester.enterText(field('mcp-program-environment'), 'KEY=hunter2');
    await tester.tap(find.byKey(const ValueKey('mcp-program-review')));
    await tester.pumpAndSettle();

    expect(registry.started, isNull);
    for (final part in ['npx', '-y', 'notes server', '--dir', '/sdcard']) {
      expect(find.text(part), findsOneWidget);
    }
    expect(find.textContaining('KEY='), findsOneWidget);
    expect(find.textContaining('hunter2'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('mcp-program-run')));
    await tester.pumpAndSettle();
    expect(registry.started!.command, [
      'npx', '-y', 'notes server', '--dir', '/sdcard', //
    ]);
    expect(registry.started!.deviceId, 'dev');
    expect(registry.started!.environmentNames, ['KEY']);
    expect(registry.values, {'KEY': 'hunter2'});
    expect(find.text('search_notes'), findsOneWidget);
  });

  testWidgets('a mistake in the command is explained', (tester) async {
    await open(tester);
    await tester.enterText(field('mcp-program-command'), 'npx "open');
    await tester.tap(find.byKey(const ValueKey('mcp-program-review')));
    await tester.pumpAndSettle();
    expect(find.text('A quote is not closed.'), findsOneWidget);
  });

  testWidgets('without a device it offers to connect one', (tester) async {
    await open(tester, devices: const []);
    expect(find.text('Connect a device'), findsOneWidget);
    expect(find.byKey(const ValueKey('mcp-program-command')), findsNothing);
  });
}
