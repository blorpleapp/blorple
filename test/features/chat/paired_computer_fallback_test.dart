import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/features/chat/domain/models/reply_fallback.dart';
import 'package:pocketllm_lite/features/chat/domain/models/skill.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/citation_chips.dart';
import 'package:pocketllm_lite/features/projects/domain/project.dart';
import 'package:pocketllm_lite/models/local_model.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/paired_host.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:pocketllm_lite/services/storage_rolling_summary_repository.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

final _computerModel =
    RemoteProviderConfig.encodeSelection('computer-1', 'big');

class _Storage extends StorageService {
  final settings = <String, dynamic>{AppConstants.hapticFeedbackKey: false};
  final sessions = <String, ChatSession>{};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings.containsKey(key) ? settings[key] : defaultValue;
  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      settings[key] = value;
  @override
  Future<void> deleteSetting(String key) async => settings.remove(key);
  @override
  List<ChatSession> getChatSessions() => sessions.values.toList();
  @override
  ChatSession? getChatSession(String id) => sessions[id];
  @override
  Future<void> saveChatSession(ChatSession session, {bool log = true}) async =>
      sessions[session.id] = session;
  @override
  Future<void> deleteChatSession(String id, {bool log = true}) async =>
      sessions.remove(id);
  @override
  List<ChatPersona> getPersonas() => const [];
  @override
  List<Skill> getSkills() => const [];
  @override
  Project? getProject(String id) => null;
  @override
  Future<void> logActivity(String action, String details) async {}
}

class _Models extends ModelManagerNotifier {
  _Models(this.installed);

  final bool installed;

  @override
  ModelManagerState build() => ModelManagerState(
        models: {
          if (installed)
            'phone': const LocalModel(
              id: 'phone',
              name: 'Phone model',
              downloadUrl: '',
              fileSizeInBytes: 1,
              status: DownloadStatus.downloaded,
            ),
        },
      );
}

class _Registry extends RemoteProviderRegistry {
  const _Registry(this.fallback);

  final String? fallback;

  @override
  Future<List<RemoteProviderConfig>> load() async => [
        RemoteProviderConfig(
          id: 'computer-1',
          name: 'Desk',
          baseUrl: 'https://192.168.1.20:8766',
          apiKey: 'k',
          modelId: 'big',
          paired: true,
          fallbackModelId: fallback,
        ),
      ];
}

/// The computer says [before] and is then gone; the phone answers.
class _Inference implements InferenceService {
  _Inference({this.before, this.reachable = false});

  final String? before;
  bool reachable;
  final asked = <String>[];

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    asked.add(request.modelId);
    if (request.modelId == 'phone') {
      yield const ChatToken(text: 'Phone answer');
      return;
    }
    if (reachable) {
      yield const ChatToken(text: 'Computer answer');
      return;
    }
    if (before != null) yield ChatToken(text: before!);
    throw PairedHostUnreachableError('Desk');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      switch (invocation.memberName) {
        #isAvailable => Future.value(true),
        #listModels => Future.value(const <LLMModel>[]),
        #getMetrics => Future.value(const InferenceMetrics()),
        _ => Future<void>.value(),
      };
}

ProviderContainer _container(
  _Storage storage,
  InferenceService inference, {
  String? fallback = 'phone',
  bool installed = true,
}) {
  final container = ProviderContainer(
    overrides: [
      storageServiceProvider.overrideWithValue(storage),
      generationPipelineProvider.overrideWithValue(
        GenerationPipeline(
          resolveInference: (_) async => inference,
          summaryRepository: StorageRollingSummaryRepository(storage),
        ),
      ),
      modelManagerProvider.overrideWith(() => _Models(installed)),
      remoteProviderRegistryProvider.overrideWithValue(_Registry(fallback)),
    ],
  );
  addTearDown(container.dispose);
  container.read(chatProvider.notifier).setModel(_computerModel);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the phone answers, says why, and the chat keeps its model', () async {
    final storage = _Storage();
    final inference = _Inference(before: 'half of a');
    final container = _container(storage, inference);
    final notifier = container.read(chatProvider.notifier);

    await notifier.sendMessage('Hello');

    var state = container.read(chatProvider);
    expect(inference.asked, [_computerModel, 'phone']);
    expect(state.isGenerating, isFalse);
    expect(state.selectedModel, _computerModel);
    expect(state.messages.map((m) => m.role), ['user', 'assistant']);
    expect(state.messages.last.content, 'Phone answer');
    final note = ReplyFallback.tryDecode(state.messages.last.fallback)!;
    expect((note.computer, note.model), ('Desk', 'Phone model'));

    // The computer is back.
    inference.reachable = true;
    await notifier.sendMessage('Again');
    state = container.read(chatProvider);
    expect(state.messages.last.content, 'Computer answer');
    expect(state.messages.last.fallback, isNull);
  });

  test('without a model to take over, the words so far stay', () async {
    for (final (fallback, installed) in [
      (null, true), // "Show a message" was chosen.
      ('phone', false), // The model was deleted since.
    ]) {
      final inference = _Inference(before: 'half of a');
      final container = _container(
        _Storage(),
        inference,
        fallback: fallback,
        installed: installed,
      );
      await container.read(chatProvider.notifier).sendMessage('Hello');
      final state = container.read(chatProvider);
      expect(inference.asked, [_computerModel]);
      expect(state.isGenerating, isFalse);
      expect(state.messages, hasLength(2));
      expect(state.messages.last.content, startsWith('half of a'));
      expect(state.messages.last.content, contains('Desk did not answer'));
    }
  });

  test('writing a reply again falls back too and keeps the first', () async {
    final inference = _Inference(reachable: true);
    final container = _container(_Storage(), inference);
    final notifier = container.read(chatProvider.notifier);
    await notifier.sendMessage('Hello');
    inference.reachable = false;
    await notifier
        .regenerateMessage(container.read(chatProvider).messages.last);

    final reply = container.read(chatProvider).messages.last;
    expect(reply.content, 'Phone answer');
    expect(reply.fallback, isNotNull);
    expect(reply.versionCount, 2);
    final first = reply.switchToVersion(0);
    expect(first.content, 'Computer answer');
    expect(first.fallback, isNull);
    expect(first.switchToVersion(1).fallback, reply.fallback);
  });

  test('the note is stored and backed up', () async {
    final dir = await Directory.systemTemp.createTemp('blorple_fallback_');
    final storage = StorageService();
    await storage.init(testPath: dir.path);
    final note = const ReplyFallback(computer: 'Desk', model: 'M').encode();
    final session = ChatSession(
      id: 's',
      title: 'T',
      model: _computerModel,
      createdAt: DateTime.utc(2026),
      messages: [
        ChatMessage(
          role: 'assistant',
          content: 'x',
          timestamp: DateTime.utc(2026),
          fallback: note,
        ),
      ],
    );
    await storage.saveChatSession(session);
    expect(storage.getChatSession('s')!.messages.single.fallback, note);

    final backup = storage.exportBackupData();
    await storage.deleteChatSession('s');
    await storage.restoreBackupDataAtomically(backup);
    expect(storage.getChatSession('s')!.messages.single.fallback, note);
    await Hive.close();
    await dir.delete(recursive: true);
  });

  testWidgets('the note is readable under a reply', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ReplyNoticePill('Desk did not answer.')),
      ),
    );
    expect(find.text('Desk did not answer.'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(ReplyNoticePill)).label,
      'Desk did not answer.',
    );
  });
}
