import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/features/chat/domain/models/system_prompt.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/activity_log_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/benchmark_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/docs_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/network_audit_log_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/notes_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/privacy_network_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/prompt_lab_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/prompt_management_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/system_prompt_details_screen.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/template_management_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _LocalizedTestStorage extends StorageService {
  final Map<String, dynamic> settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings.containsKey(key) ? settings[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    settings[key] = value;
  }

  @override
  List<Map<String, dynamic>> getLocalNotes() => const [];

  @override
  List<Map<String, String>> getMessageTemplates() => const [];

  @override
  List<Map<String, dynamic>> getActivityLogs() => const [];
}

class _BoxStorage extends _LocalizedTestStorage {
  _BoxStorage({this.settingsBox, this.activityBox, this.promptBox});

  final Box? settingsBox;
  final Box? activityBox;
  final Box<SystemPrompt>? promptBox;

  @override
  ValueListenable<Box> get settingsBoxListenable => settingsBox!.listenable();

  @override
  ValueListenable<Box> get activityLogBoxListenable =>
      activityBox!.listenable();

  @override
  ValueListenable<Box<SystemPrompt>> get promptBoxListenable =>
      promptBox!.listenable();
}

Future<void> _pumpLocalized(
  WidgetTester tester,
  Widget home, {
  Widget Function(Widget app)? wrap,
}) async {
  final app = MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.lightTheme,
    home: home,
  );
  await tester.pumpWidget(wrap == null ? app : wrap(app));
  await tester.pumpAndSettle();
}

Future<Box<T>> _openBox<T>(WidgetTester tester, String name) async {
  final tempDir = Directory.systemTemp.createTempSync('settings_l10n_');
  addTearDown(() async {
    await tester.runAsync(() async {
      await Hive.close();
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
  });
  late Box<T> box;
  await tester.runAsync(() async {
    Hive.init(tempDir.path);
    box = await Hive.openBox<T>(name);
  });
  return box;
}

void main() {
  testWidgets('Docs app bar title is localized while tab names stay intact',
      (tester) async {
    await _pumpLocalized(tester, const Docs());
    expect(find.text('Documentación'), findsOneWidget);
    expect(find.text('Termux'), findsOneWidget);
    expect(find.text('Ollama'), findsOneWidget);
  });

  testWidgets('NetworkAuditLogScreen renders localized chrome and empty state',
      (tester) async {
    await _pumpLocalized(tester, const NetworkAuditLogScreen());
    expect(find.text('Registro de auditoría de red'), findsOneWidget);
    expect(find.byTooltip('Actualizar'), findsOneWidget);
    expect(
      find.text('No se han registrado conexiones externas en esta sesión.'),
      findsOneWidget,
    );
  });

  testWidgets('NotesScreen renders localized chrome and empty state',
      (tester) async {
    final storage = _LocalizedTestStorage();
    await _pumpLocalized(
      tester,
      const NotesScreen(),
      wrap: (app) => ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: app,
      ),
    );
    expect(find.text('Notas'), findsOneWidget);
    expect(find.text('Aún no hay notas'), findsOneWidget);
  });

  testWidgets('SystemPromptDetailsScreen renders localized new prompt form',
      (tester) async {
    await _pumpLocalized(
      tester,
      const SystemPromptDetailsScreen(promptId: 'new'),
    );
    expect(find.text('Nuevo prompt del sistema'), findsOneWidget);
    expect(find.text('Detalles del prompt'), findsOneWidget);
    expect(find.text('Título'), findsOneWidget);
    expect(find.text('Instrucciones'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
  });

  testWidgets('PromptLabScreen renders localized title and empty model state',
      (tester) async {
    await _pumpLocalized(
      tester,
      const PromptLabScreen(),
      wrap: (app) => ProviderScope(
        overrides: [
          unifiedModelsProvider.overrideWith((ref) async => const []),
        ],
        child: app,
      ),
    );
    expect(find.text('Laboratorio de prompts'), findsOneWidget);
    expect(find.text('No hay ningún modelo ejecutable'), findsOneWidget);
  });

  testWidgets('BenchmarkScreen renders localized labels and keeps defaults',
      (tester) async {
    final storage = _LocalizedTestStorage();
    await _pumpLocalized(
      tester,
      const BenchmarkScreen(),
      wrap: (app) => ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          unifiedModelsProvider.overrideWith((ref) async => const []),
        ],
        child: app,
      ),
    );
    expect(find.text('Evaluación de rendimiento'), findsOneWidget);
    expect(find.text('Modelo objetivo de la evaluación'), findsOneWidget);
    expect(find.text('Escenario de la evaluación'), findsOneWidget);
    expect(find.text('Prueba rápida'), findsOneWidget);
    expect(find.text('Razonamiento complejo'), findsOneWidget);
    expect(find.text('Prompt personalizado'), findsOneWidget);
    expect(find.text('Iniciar prueba de rendimiento'), findsOneWidget);

    await tester.tap(find.text('Prompt personalizado'));
    await tester.pumpAndSettle();
    expect(
      find.text(
          'Escribe brevemente un lema de tres palabras para un programa de IA.'),
      findsOneWidget,
    );
    expect(
      find.text('Escribe un prompt de prueba personalizado...'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('No hay ejecuciones anteriores'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Historial de evaluaciones'), findsOneWidget);
    expect(find.text('No hay ejecuciones anteriores'), findsOneWidget);
  });

  testWidgets('PrivacyNetworkScreen renders localized sections',
      (tester) async {
    final storage = _LocalizedTestStorage();
    await _pumpLocalized(
      tester,
      const PrivacyNetworkScreen(),
      wrap: (app) => ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: app,
      ),
    );
    expect(find.text('Privacidad y red'), findsOneWidget);
    expect(find.text('Modo sin conexión estricto'), findsOneWidget);
    expect(find.text('Conexiones y servicios externos'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Registro de auditoría de red'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Registro de auditoría de red'), findsOneWidget);
  });

  testWidgets('ActivityLogScreen renders localized chrome and empty state',
      (tester) async {
    final box = await _openBox<dynamic>(tester, 'activity_l10n');
    final storage = _BoxStorage(activityBox: box);
    await _pumpLocalized(
      tester,
      const ActivityLogScreen(),
      wrap: (app) => ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: app,
      ),
    );
    expect(find.text('Registro de actividad'), findsOneWidget);
    expect(find.text('Todo'), findsOneWidget);
    expect(find.text('Aún no hay registros de actividad'), findsOneWidget);
    expect(find.byTooltip('Exportar registros'), findsOneWidget);
    expect(find.byTooltip('Borrar registros'), findsOneWidget);
  });

  testWidgets('TemplateManagementScreen renders localized title',
      (tester) async {
    final box = await _openBox<dynamic>(tester, 'settings_l10n');
    final storage = _BoxStorage(settingsBox: box);
    await _pumpLocalized(
      tester,
      const TemplateManagementScreen(),
      wrap: (app) => ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: app,
      ),
    );
    expect(find.text('Plantillas de mensajes'), findsOneWidget);
  });

  testWidgets('PromptManagementScreen renders localized library empty state',
      (tester) async {
    final box = await _openBox<SystemPrompt>(tester, 'prompts_l10n');
    final storage = _BoxStorage(promptBox: box);
    await _pumpLocalized(
      tester,
      const PromptManagementScreen(),
      wrap: (app) => ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: app,
      ),
    );
    expect(find.text('Biblioteca de prompts del sistema'), findsOneWidget);
    expect(find.text('Aún no hay prompts guardados'), findsOneWidget);
    expect(find.text('Crear prompt'), findsOneWidget);
    expect(find.byTooltip('Añadir nuevo prompt'), findsOneWidget);
  });
}
