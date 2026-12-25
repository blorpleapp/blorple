import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/router.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/error_log_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

/// Every screen that is checked. Add the route of a new screen here.
const accessibilityRoutes = [
  '/chat',
  '/code',
  '/translator',
  '/image-studio',
  '/document-manager',
  '/automations',
  '/phone-control',
  '/cloud-backup',
  '/settings',
  '/settings/model-catalog',
  '/settings/notes',
  '/settings/computers',
  '/settings/storage',
  '/settings/voice',
  '/settings/error-log',
  '/settings/prompts',
  '/settings/templates',
  '/settings/docs',
  '/settings/tool-permissions',
  '/settings/customization',
  '/settings/activity-log',
  '/settings/statistics',
  '/settings/starred-messages',
  '/settings/tags',
  '/settings/profile',
  '/settings/benchmark',
  '/settings/diagnostics',
  '/settings/personas',
  '/settings/lorebooks',
  '/settings/privacy-network',
  '/settings/network-audit',
  '/settings/model-comparison',
  '/settings/memory-inspector',
  '/settings/audio-transcription',
  '/settings/prompt-lab',
  '/settings/skills',
];

/// Opens whole screens through the app's own router and runs Flutter's
/// accessibility checks on them.
class AccessibilityHarness {
  late Directory folder;
  late StorageService storage;
  late ErrorLogService errorLog;

  Future<void> setUp() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    folder = await Directory.systemTemp.createTemp('blorple_a11y');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'),
      (_) async => null,
    );
    PackageInfo.setMockInitialValues(
      appName: 'Blorple',
      packageName: 'app.blorple.android',
      version: '1.0.69',
      buildNumber: '4069',
      buildSignature: '',
    );
    storage = StorageService();
    await storage.init(testPath: '${folder.path}/hive');
    errorLog = ErrorLogService();
    await errorLog.init();
  }

  Future<void> check(
    WidgetTester tester,
    String route,
    ThemeData theme,
    List<AccessibilityGuideline> guidelines,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        errorLogServiceProvider.overrideWithValue(errorLog),
        backgroundTaskServiceProvider
            .overrideWithValue(BackgroundTaskService()),
      ],
    );
    final router = container.read(routerProvider)..go(route);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    final problems = <String>[];
    for (final guideline in guidelines) {
      final result = await guideline.evaluate(tester);
      if (!result.passed) problems.add('${result.reason}');
    }
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 30));
    handle.dispose();
    expect(problems, isEmpty, reason: problems.join('\n'));
  }
}
