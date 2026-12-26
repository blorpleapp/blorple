import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';
import 'package:pocketllm_lite/design_system/components/glass_app_bar.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/system_prompt.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/reply_settings_sheet.dart';
import 'package:pocketllm_lite/features/profile/presentation/screens/profile_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/tool_permissions_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/device_telemetry_service.dart';
import 'package:pocketllm_lite/services/local_app_connector_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _StubStorage extends StorageService {
  final Map<String, dynamic> settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings.containsKey(key) ? settings[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    settings[key] = value;
  }

  @override
  List<ChatPersona> getPersonas() => [
        ChatPersona(
          id: 'general_assistant',
          name: 'General',
          systemPrompt: 'Helpful',
          avatarSeed: 'av1_12345678',
        ),
      ];
}

void main() {
  testWidgets(
      'Connectors screen and M3AppBar always expose a consistent Back button',
      (tester) async {
    final storage = _StubStorage();
    final connectors = LocalAppConnectorService(
      invoker: (method, [args]) async {
        if (method == 'resolveApps') return <String, dynamic>{};
        if (method == 'getPermissionStatuses') return <String, dynamic>{};
        return null;
      },
    );
    final telemetry = DeviceTelemetryService(probe: () async => const {});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          localAppConnectorServiceProvider.overrideWithValue(connectors),
          deviceTelemetryServiceProvider.overrideWithValue(telemetry),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ToolPermissionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Connectors uses the detached Liquid Glass bar with the glass back circle.
    expect(find.byType(LiquidGlassDetachedAppBar), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets(
      'reply settings hold the prompt, context, knowledge base and tools of the chat, for every model',
      (tester) async {
    final tempDir = Directory.systemTemp.createTempSync('chat_settings_test_');
    final storage = StorageService();
    await tester.runAsync(() async {
      await storage.init(testPath: tempDir.path);
      await storage.saveSystemPrompt(
        SystemPrompt(
          id: 'custom_coder',
          title: 'Concise Coder',
          content: 'Always write clean modular Dart code with full tests.',
        ),
      );
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await Hive.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showReplySettingsSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.text('open')),
    );
    ChatState chat() => container.read(chatProvider);
    // The ChatGPT plan has no settings for its replies, but the chat has.
    container.read(chatProvider.notifier).setModel('chatgpt_plan::gpt-5');
    final tools = chat().useTools;

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Temperature'), findsNothing);
    expect(find.text('Context'), findsOneWidget);
    expect(find.text('Knowledge Base'), findsOneWidget);

    await tester.tap(find.text('Persona default'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Concise Coder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concise Coder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    // Nothing changes before the user applies it.
    expect(chat().systemPromptId, isNull);
    expect(chat().useTools, tools);

    await tester.runAsync(() async {
      await tester.tap(find.text('Apply'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(chat().systemPromptId, 'custom_coder');
    expect(chat().systemPrompt, contains('clean modular Dart'));
    expect(chat().useTools, !tools);

    // Reset goes back to the persona's own prompt.
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Concise Coder'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Reset'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(chat().systemPromptId, isNull);
    expect(chat().systemPrompt, isNot(contains('clean modular Dart')));
    expect(find.text('Persona default'), findsOneWidget);
  });

  testWidgets(
      'LiquidGlassDetachedAppBar skips empty spacers, centers title symmetrically, and wraps cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: LiquidGlassDetachedAppBar(
            title: 'Customize Profile',
            actions: [
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Save',
                onPressed: () {},
                icon: const Icon(Icons.check),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1 back button + 1 title capsule + 1 action slot (empty SizedBoxes skipped).
    expect(find.byType(GlassPanel), findsNWidgets(3));

    final panels = find.byType(GlassPanel);
    final lefts = [
      for (var i = 0; i < 3; i++) tester.getRect(panels.at(i)),
    ]..sort((a, b) => a.left.compareTo(b.left));
    final backRect = lefts.first;
    final actionRect = lefts.last;
    final titleRect = tester.getRect(find.text('Customize Profile'));

    // Symmetric horizontal screen margins (14dp left and 14dp right).
    expect(backRect.left, closeTo(14.0, 0.5));
    expect(360.0 - actionRect.right, closeTo(14.0, 0.5));
    // Title is horizontally centered on the 360dp bar.
    expect(titleRect.center.dx, closeTo(180.0, 1.0));
    // The tiles are 42 dp, the area that can be tapped is larger.
    expect(backRect.size, const Size(42, 42));
    expect(
      tester.getSize(find.byType(LiquidGlassSquareButton)),
      const Size(48, 48),
    );
  });

  testWidgets(
      'ProfileScreen renders title-only app bar with single Save action and avatar controls on preview card',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = _StubStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final appBar = tester.widget<LiquidGlassDetachedAppBar>(
      find.byType(LiquidGlassDetachedAppBar),
    );
    expect(appBar.title, 'Customize Profile');
    expect(appBar.subtitle, isNull);
    expect(appBar.actions, hasLength(1));

    expect(find.text('Up to date'), findsNothing);
    expect(find.text('Unsaved changes'), findsNothing);
    expect(find.byTooltip('Randomize avatar'), findsOneWidget);
    expect(find.byTooltip('Upload photo'), findsOneWidget);
    expect(find.byTooltip('Change backdrop color'), findsOneWidget);
    expect(find.byTooltip('No changes to save'), findsOneWidget);
    expect(find.text('Folks'), findsOneWidget);
    expect(find.text('Ink'), findsOneWidget);
    expect(find.text('Hair'), findsOneWidget);

    // Profile avatar and trait grid sit directly on the page canvas (no
    // GlassPanel card wrapping the hero, and GridView clears MediaQuery padding).
    expect(
      find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(GlassPanel),
      ),
      findsNothing,
    );
    final traitGrid = tester.widget<GridView>(find.byType(GridView));
    expect(traitGrid.padding, EdgeInsets.zero);

    await tester.tap(find.byTooltip('Randomize avatar'));
    await tester.pump();
    expect(find.byTooltip('Save profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
      'AppTheme light and dark schemes use neutral surfaces without purple tint',
      () {
    for (final scheme in [
      AppTheme.lightTheme.colorScheme,
      AppTheme.darkTheme.colorScheme,
    ]) {
      expect(scheme.surfaceTint, Colors.transparent);
      for (final color in [
        scheme.primary,
        scheme.surfaceContainerLow,
        scheme.surfaceContainer,
        scheme.surfaceContainerHigh,
        scheme.surfaceContainerHighest,
      ]) {
        final hsl = HSLColor.fromColor(color);
        expect(hsl.saturation, lessThanOrEqualTo(0.05));
      }
    }
  });

  testWidgets(
      'LiquidGlassDetachedAppBar adapts multi-action groups, expandTitle, and custom leading on 360dp',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // 4 actions auto-group into 1 shared glass capsule (3 GlassPanels total).
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: LiquidGlassDetachedAppBar(
            title: 'History',
            actions: [
              IconButton(
                tooltip: 'Search',
                onPressed: () {},
                icon: const Icon(Icons.search),
              ),
              IconButton(
                tooltip: 'Filter',
                onPressed: () {},
                icon: const Icon(Icons.filter_list),
              ),
              IconButton(
                tooltip: 'Archive',
                onPressed: () {},
                icon: const Icon(Icons.archive_outlined),
              ),
              IconButton(
                tooltip: 'Manage',
                onPressed: () {},
                icon: const Icon(Icons.checklist),
              ),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassPanel), findsNWidgets(3));
    expect(find.text('History'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // expandTitle + custom leading + titleWidget TextField fits cleanly.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: LiquidGlassDetachedAppBar(
            expandTitle: true,
            leading: IconButton(
              tooltip: 'Close search',
              onPressed: () {},
              icon: const Icon(Icons.arrow_back),
            ),
            titleWidget: const TextField(
              decoration: InputDecoration(
                hintText: 'Search chats...',
                filled: false,
                isDense: true,
                border: InputBorder.none,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Clear',
                onPressed: () {},
                icon: const Icon(Icons.clear),
              ),
            ],
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassPanel), findsNWidgets(3));
    expect(find.byTooltip('Close search'), findsOneWidget);
    expect(find.text('Search chats...'), findsOneWidget);
    expect(find.byTooltip('Clear'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
