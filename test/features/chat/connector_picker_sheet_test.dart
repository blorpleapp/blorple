import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/connector_picker_sheet.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/folder_connector_service.dart';
import 'package:pocketllm_lite/services/mcp_client_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _Storage extends StorageService {
  final settings = <String, dynamic>{};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      settings[key] = value;
}

void main() {
  const channel = MethodChannel('test/picker_folders');

  testWidgets('adding and removing a folder switches its tools',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    addTearDown(tester.view.reset);
    var picked = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      switch (call.method) {
        case 'pick':
          return picked = true;
        case 'remove':
          picked = false;
          return true;
        default:
          return [
            if (picked) {'name': 'Vault', 'uri': 'content://v'},
          ];
      }
    });
    final container = ProviderContainer(overrides: [
      storageServiceProvider.overrideWithValue(_Storage()),
      folderConnectorServiceProvider.overrideWithValue(
        FolderConnectorService(channel: channel, supported: true),
      ),
    ]);
    addTearDown(container.dispose);
    await container.read(mcpToolRegistryProvider).upsertServer(
          const McpToolServerConfig(
            id: 'notion',
            name: 'Notion',
            url: 'https://mcp.notion.com/mcp',
          ),
        );

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ConnectorPickerSheet(forChat: false, onConnected: () {}),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // A connected service is not offered again.
    expect(find.byKey(const ValueKey('connector-notion')), findsOneWidget);
    expect(find.byKey(const ValueKey('connector-add-notion')), findsNothing);
    expect(find.byKey(const ValueKey('connector-add-linear')), findsOneWidget);

    final store = container.read(toolPermissionStoreProvider);
    expect(store.isToolEnabled('folder_read'), isFalse);
    await tester.tap(find.byKey(const ValueKey('connector-add-folder')));
    await tester.pumpAndSettle();
    expect(find.text('Vault'), findsOneWidget);
    expect(store.isToolEnabled('folder_read'), isTrue);

    await tester.tap(find.byTooltip('Remove folder'));
    await tester.pumpAndSettle();
    expect(find.text('Vault'), findsNothing);
    expect(store.isToolEnabled('folder_read'), isFalse);
  });

  testWidgets('tapping a connected row turns it off for this chat',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      storageServiceProvider.overrideWithValue(_Storage()),
      folderConnectorServiceProvider.overrideWithValue(
        FolderConnectorService(channel: channel, supported: false),
      ),
    ]);
    addTearDown(container.dispose);
    await container.read(mcpToolRegistryProvider).upsertServer(
          const McpToolServerConfig(
            id: 'notion',
            name: 'Notion',
            url: 'https://mcp.notion.com/mcp',
          ),
        );
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ConnectorPickerSheet(forChat: true, onConnected: () {}),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Notion'));
    await tester.pumpAndSettle();
    expect(container.read(chatProvider).offConnectors, {'notion'});

    await tester.tap(find.text('Notion'));
    await tester.pumpAndSettle();
    expect(container.read(chatProvider).offConnectors, isEmpty);
  });
}
