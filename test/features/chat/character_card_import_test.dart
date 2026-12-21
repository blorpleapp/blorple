import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/presentation/screens/persona_management_screen.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _PersonaBox extends Fake implements Box<ChatPersona> {}

class _EmptyStorage extends StorageService {
  @override
  final ValueNotifier<Box<ChatPersona>> personaBoxListenable =
      ValueNotifier(_PersonaBox());

  @override
  List<ChatPersona> getPersonas() => const [];
}

class _CardPicker extends FilePicker {
  _CardPicker(this.json);

  final String json;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    final bytes = utf8.encode(json);
    return FilePickerResult([
      PlatformFile(name: 'card.json', size: bytes.length, bytes: bytes),
    ]);
  }
}

void main() {
  Future<void> preview(WidgetTester tester, String json) async {
    FilePicker.platform = _CardPicker(json);
    addTearDown(FilePickerIO.registerWith);
    final storage = _EmptyStorage();
    addTearDown(storage.personaBoxListenable.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(storage)],
        child: const MaterialApp(home: PersonaManagementScreen()),
      ),
    );
    await tester.tap(find.byTooltip('Import Character Card (PNG / JSON)'));
    await tester.pumpAndSettle();
    expect(find.text('Import Character Card'), findsOneWidget);
  }

  testWidgets('a V1 card without a creator has a version-free subtitle',
      (tester) async {
    await preview(tester, '{"name":"Mira","description":"A gardener."}');

    expect(find.text('Character Card'), findsOneWidget);
    expect(find.text('Character Card V2'), findsNothing);
  });

  testWidgets('a card with a creator still credits them', (tester) async {
    await preview(tester, '{"data":{"name":"Mira","creator":"Garden Club"}}');

    expect(find.text('By Garden Club'), findsOneWidget);
  });
}
