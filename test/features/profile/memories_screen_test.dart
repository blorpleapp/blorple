import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/profile/presentation/screens/memory_inspector_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/local_memory_service.dart';
import 'package:pocketllm_lite/services/rag_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _Storage extends StorageService {
  final values = <String, dynamic>{};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      values[key] = value;
}

class _Rag extends Fake implements RAGService {}

void main() {
  testWidgets('a memory can be added, changed and deleted', (tester) async {
    final storage = _Storage();
    await LocalMemoryService().init(storage);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          ragServiceProvider.overrideWithValue(_Rag()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MemoryInspectorScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No memories yet'), findsOneWidget);

    await tester.tap(find.byTooltip('Add memory'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Likes short answers');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Likes short answers'), findsOneWidget);

    await tester.tap(find.text('Likes short answers'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Likes long answers');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Likes long answers'), findsOneWidget);
    expect(LocalMemoryService().getMemories(), hasLength(1));

    await tester.tap(find.text('Likes long answers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No memories yet'), findsOneWidget);
    expect(LocalMemoryService().getMemories(), isEmpty);
  });
}
