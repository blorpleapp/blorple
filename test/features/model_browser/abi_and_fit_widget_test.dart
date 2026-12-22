import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/model_browser/presentation/widgets/model_fit_badge.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/storage_settings_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/models/local_model.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/device_model_fit_service.dart';
import 'package:pocketllm_lite/services/model_download_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _StubModelStorageService extends ModelStorageService {
  _StubModelStorageService(this.root, {required this.freeSpace})
      : super(directoryProvider: () async => root);

  final Directory root;
  final int freeSpace;

  @override
  Future<int> getAvailableDiskSpace() async => freeSpace;
}

class _StaticModelManagerNotifier extends ModelManagerNotifier {
  _StaticModelManagerNotifier(this._initial);

  final ModelManagerState _initial;

  @override
  ModelManagerState build() => _initial;

  @override
  Future<void> scanLocalModels() async {}
}

Widget _wrapWithL10n(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
}

/// Real file access and the widgets waiting for it take turns: every step of a
/// chain of file calls needs its own real delay and frame.
Future<void> _settleIo(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('ModelFitBadge', () {
    testWidgets('renders estimate labels and Unknown for unknown fit',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithL10n(
          const Column(
            children: [
              ModelFitBadge(
                fit: PreDownloadFitResult(status: PreDownloadFitStatus.fits),
              ),
              ModelFitBadge(
                fit: PreDownloadFitResult(status: PreDownloadFitStatus.tight),
              ),
              ModelFitBadge(
                fit: PreDownloadFitResult(
                  status: PreDownloadFitStatus.tooLarge,
                ),
              ),
              ModelFitBadge(
                fit: PreDownloadFitResult(status: PreDownloadFitStatus.unknown),
              ),
            ],
          ),
        ),
      );

      expect(find.text('Fits (est.)'), findsOneWidget);
      expect(find.text('Tight (est.)'), findsOneWidget);
      expect(find.text('Too large (est.)'), findsOneWidget);
      expect(find.text('Unknown'), findsOneWidget);
    });
  });

  group('UnsupportedAbiBanner', () {
    testWidgets('shows unsupported notice and providers button on armeabi-v7a',
        (tester) async {
      var openedProviders = false;
      final support = DeviceAbiRuntimeSupport.fromCpuArchitecture(
        'armeabi-v7a, armeabi',
      );

      await tester.pumpWidget(
        _wrapWithL10n(
          UnsupportedAbiBanner(
            support: support,
            onOpenProviders: () => openedProviders = true,
          ),
        ),
      );

      expect(find.text('On-device models unavailable'), findsOneWidget);
      expect(find.textContaining('armeabi-v7a'), findsOneWidget);
      await tester.tap(find.text('Open Providers'));
      await tester.pump();
      expect(openedProviders, isTrue);
    });

    testWidgets('shows Cactus notice on x86_64 for Cactus bundles only',
        (tester) async {
      final support = DeviceAbiRuntimeSupport.fromCpuArchitecture('x86_64');

      await tester.pumpWidget(
        _wrapWithL10n(
          UnsupportedAbiBanner(
            support: support,
            cactusOnly: true,
            onOpenProviders: () {},
          ),
        ),
      );

      expect(find.text('Cactus runtime unavailable'), findsOneWidget);
      expect(find.textContaining('x86_64'), findsOneWidget);
    });

    testWidgets('renders nothing on supported arm64-v8a phones',
        (tester) async {
      final support = DeviceAbiRuntimeSupport.fromCpuArchitecture(
        'arm64-v8a, armeabi-v7a',
      );

      await tester.pumpWidget(
        _wrapWithL10n(
          UnsupportedAbiBanner(
            support: support,
            onOpenProviders: () {},
          ),
        ),
      );

      expect(find.text('On-device models unavailable'), findsNothing);
      expect(find.text('Cactus runtime unavailable'), findsNothing);
    });
  });

  group('StorageSettingsScreen', () {
    late Directory tempDir;
    late StorageService appStorage;
    late BackgroundTaskService taskService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('blorple_storage_ui_');
      appStorage = StorageService();
      await appStorage.init(testPath: p.join(tempDir.path, 'hive'));
      taskService = BackgroundTaskService();
      await taskService.init();
    });

    tearDown(() async {
      await taskService.dispose();
      await Hive.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets(
      'shows free space, model details, orphan partial, verify and delete confirm',
      (tester) async {
        final modelStorage = _StubModelStorageService(
          Directory(p.join(tempDir.path, 'app_docs')),
          freeSpace: 12 * 1024 * 1024 * 1024,
        );
        // File access never finishes inside the fake clock of testWidgets.
        late final File orphan;
        await tester.runAsync(() async {
          final modelsRoot = await modelStorage.getModelDirectory();
          final modelFile = File(
            p.join(modelsRoot.path, 'custom-q4', 'Custom-Q4_K_M.gguf'),
          );
          await modelFile.parent.create(recursive: true);
          await modelFile.writeAsBytes(const [0x47, 0x47, 0x55, 0x46, 1, 2, 3]);
          orphan = File(
            p.join(modelsRoot.path, 'orphan-dir', 'leftover.gguf.partial'),
          );
          await orphan.parent.create(recursive: true);
          await orphan.writeAsBytes(const [1, 2, 3, 4, 5]);
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(appStorage),
              backgroundTaskServiceProvider.overrideWithValue(taskService),
              modelStorageServiceProvider.overrideWithValue(modelStorage),
              modelDownloadServiceProvider.overrideWithValue(
                ModelDownloadService(
                  tasks: taskService,
                  storage: modelStorage,
                ),
              ),
              modelManagerProvider.overrideWith(
                () => _StaticModelManagerNotifier(
                  const ModelManagerState(models: <String, LocalModel>{}),
                ),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: StorageSettingsScreen(),
            ),
          ),
        );

        await tester.pump();
        await _settleIo(tester);

        expect(find.text('Storage'), findsOneWidget);
        expect(find.text('12.00 GB'), findsOneWidget);
        expect(find.text('Custom-Q4_K_M'), findsOneWidget);
        expect(find.textContaining('Q4_K_M · GGUF'), findsOneWidget);
        expect(find.text('No hash known'), findsOneWidget);
        expect(find.text('leftover.gguf.partial'), findsOneWidget);

        // Verify file reports no trusted hash when none is known.
        await tester.tap(find.text('Verify file'));
        await _settleIo(tester);
        expect(
          find.text('No trusted SHA-256 hash is known for this file'),
          findsOneWidget,
        );

        // Deleting a leftover partial asks for confirmation and cancels safely.
        await tester.tap(find.byTooltip('Delete').first);
        await tester.pumpAndSettle();
        expect(find.text('Delete partial file?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(orphan.existsSync(), isTrue);

        // Confirming deletes the leftover partial from disk.
        await tester.tap(find.byTooltip('Delete').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await _settleIo(tester);
        expect(orphan.existsSync(), isFalse);
      },
    );
  });
}
