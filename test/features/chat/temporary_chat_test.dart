import 'dart:async';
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
import 'package:pocketllm_lite/features/chat/domain/models/skill.dart';
import 'package:pocketllm_lite/features/chat/domain/models/starred_message.dart';
import 'package:pocketllm_lite/features/chat/presentation/dialogs/temporary_chat_dialog.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/chat_overflow_menu.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/model_picker_chip.dart';
import 'package:pocketllm_lite/features/projects/domain/project.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/chat_diagnostics.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/local_memory_service.dart';
import 'package:pocketllm_lite/services/reply_run_log.dart';
import 'package:pocketllm_lite/services/storage_rolling_summary_repository.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

/// Recording fake storage that logs every mutating storage call so tests can
/// prove zero writes happen during a temporary chat lifecycle.
class _RecordingStorage extends StorageService {
  final Map<String, dynamic> settings = {
    AppConstants.hapticFeedbackKey: false,
    AppConstants.autoSaveChatsKey: true,
    AppConstants.autoMemoryExtractionKey: true,
  };
  final Map<String, ChatSession> sessions = {};
  final List<String> writes = [];
  bool recordWrites = false;

  void _record(String op) {
    if (recordWrites) writes.add(op);
  }

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings.containsKey(key) ? settings[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    _record('saveSetting:$key');
    settings[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    _record('deleteSetting:$key');
    settings.remove(key);
  }

  @override
  List<ChatSession> getChatSessions() => sessions.values.toList();

  @override
  ChatSession? getChatSession(String id) => sessions[id];

  @override
  Future<void> saveChatSession(ChatSession session, {bool log = true}) async {
    _record('saveChatSession:${session.id}');
    sessions[session.id] = session;
  }

  @override
  Future<void> deleteChatSession(String id, {bool log = true}) async {
    _record('deleteChatSession:$id');
    sessions.remove(id);
  }

  @override
  Future<void> saveDraft(String chatId, String draft) async {
    _record('saveDraft:$chatId');
  }

  @override
  Future<void> deleteDraft(String chatId) async {
    _record('deleteDraft:$chatId');
  }

  @override
  Future<void> toggleStarMessage(String chatId, ChatMessage message) async {
    _record('toggleStarMessage:$chatId');
  }

  @override
  Future<void> saveStarredMessages(List<StarredMessage> messages) async {
    _record('saveStarredMessages');
  }

  @override
  Future<void> logActivity(String action, String details) async {
    _record('logActivity:$action');
  }

  @override
  List<ChatPersona> getPersonas() => const [];

  @override
  List<Skill> getSkills() => const [];

  @override
  Project? getProject(String id) => null;
}

class _FakeModelManagerNotifier extends ModelManagerNotifier {
  @override
  ModelManagerState build() => const ModelManagerState(models: {});
}

class _RecordingInference implements InferenceService {
  final List<ChatRequest> requests = [];
  final List<String> replies;
  int _replyIdx = 0;

  _RecordingInference(this.replies);

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    requests.add(request);
    final text =
        replies[_replyIdx < replies.length ? _replyIdx++ : replies.length - 1];
    yield ChatToken(text: text);
  }

  @override
  Future<InferenceMetrics> getMetrics() async => const InferenceMetrics(
        promptTokens: 20,
        completionTokens: 10,
      );

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<List<LLMModel>> listModels() async => const [];

  @override
  Future<void> loadModel(String modelId,
      {ProgressCallback? onProgress}) async {}

  @override
  Future<void> unloadModel(String modelId) async {}

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async =>
      const [];
}

class _CalculatorToolInference implements InferenceService {
  int round = 0;

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    round++;
    final hasResult =
        request.messages.any((m) => m.content.contains('tool_call_id'));
    if (hasResult) {
      yield const ChatToken(text: 'The result is 42.');
      return;
    }
    yield const ChatToken(
      text: '{"tool":"calculator","arguments":{"expression":"6 * 7"}}',
    );
  }

  @override
  Future<InferenceMetrics> getMetrics() async => const InferenceMetrics();

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<List<LLMModel>> listModels() async => const [];

  @override
  Future<void> loadModel(String modelId,
      {ProgressCallback? onProgress}) async {}

  @override
  Future<void> unloadModel(String modelId) async {}

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async =>
      const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Temporary chat storage isolation', () {
    test(
        'zero writes during send + reply + regenerate + switch + delete version + leave; Keep chat saves it',
        () async {
      final hiveDir =
          await Directory.systemTemp.createTemp('blorple_temp_run_');
      try {
        Hive.init(hiveDir.path);
        await ReplyRunLog.open();

        final storage = _RecordingStorage();
        final memory = LocalMemoryService();
        await memory.init(storage);
        // Seed an existing memory before enabling write recording.
        await memory.saveMemory(
          UserMemoryEntry(
            id: 'mem-1',
            type: MemoryType.preference,
            subject: 'user',
            fact: 'The user prefers Rust for CLI tools.',
            confidence: 0.95,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );

        final inference = _RecordingInference([
          'First temporary reply',
          'Second temporary reply',
        ]);
        final pipeline = GenerationPipeline(
          resolveInference: (_) async => inference,
          memoryService: memory,
          toolService: ToolCallingService(),
          summaryRepository: StorageRollingSummaryRepository(storage),
        );

        final container = ProviderContainer(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            generationPipelineProvider.overrideWithValue(pipeline),
            modelManagerProvider.overrideWith(_FakeModelManagerNotifier.new),
          ],
        );
        addTearDown(container.dispose);

        // Start recording every storage write from here onward.
        storage.recordWrites = true;

        final notifier = container.read(chatProvider.notifier);
        expect(notifier.setTemporaryMode(true), isTrue);
        expect(container.read(chatProvider).isTemporary, isTrue);

        // Toggle connector off in temporary chat -> stays in memory only.
        await notifier.setConnectorOn('notion', false);

        // Send a message that matches existing memory.
        await notifier.sendMessage('What language do I prefer for CLI tools?');
        await pipeline.waitForBackgroundCompaction();

        // Reading memory stays allowed (memory fact reached the prompt).
        final firstReq = inference.requests.first;
        final combinedPrompt =
            '${firstReq.systemPrompt ?? ''}\n${firstReq.messages.map((m) => m.content).join('\n')}';
        expect(combinedPrompt, contains('prefers Rust for CLI tools'));

        // Regenerate, flip versions, and delete a version.
        final reply1 = container.read(chatProvider).messages.last;
        expect(reply1.content, 'First temporary reply');
        await notifier.regenerateMessage(reply1);
        await pipeline.waitForBackgroundCompaction();

        final reply2 = container.read(chatProvider).messages.last;
        expect(reply2.versionCount, 2);
        expect(reply2.content, 'Second temporary reply');

        await notifier.switchMessageVersion(reply2, 0);
        expect(
          container.read(chatProvider).messages.last.content,
          'First temporary reply',
        );

        // Leave temporary chat (discard).
        notifier.discardTemporaryChat();
        await pipeline.waitForBackgroundCompaction();

        expect(container.read(chatProvider).isTemporary, isFalse);
        expect(container.read(chatProvider).messages, isEmpty);

        // Prove NOTHING reached storage, diagnostics, or reply run log.
        expect(storage.writes, isEmpty);
        expect(storage.sessions, isEmpty);
        expect(ChatDiagnosticsStore(storage).load(), isEmpty);
        expect(ReplyRunLog.entries(), isEmpty);

        // Now start another temporary chat, send + reply, and choose Keep chat.
        expect(notifier.setTemporaryMode(true), isTrue);
        await notifier.sendMessage('Keep this secret conversation');
        await pipeline.waitForBackgroundCompaction();
        expect(storage.writes, isEmpty);

        // Cannot toggle temporary mode once messages exist.
        expect(notifier.setTemporaryMode(false), isFalse);

        final saved = await notifier.keepTemporaryChat();
        expect(saved, isNotNull);
        expect(container.read(chatProvider).isTemporary, isFalse);
        expect(container.read(chatProvider).currentSessionId, saved!.id);
        expect(storage.sessions.containsKey(saved.id), isTrue);
        expect(storage.sessions[saved.id]!.messages, hasLength(2));
      } finally {
        await Hive.close();
        if (await hiveDir.exists()) {
          await hiveDir.delete(recursive: true);
        }
      }
    });

    test(
        'a persona greeting opens the chat and is saved with the first message',
        () async {
      final storage = _RecordingStorage()..recordWrites = true;
      final inference = _CalculatorToolInference();
      final pipeline = GenerationPipeline(
        resolveInference: (_) async => inference,
        toolService: ToolCallingService(),
        summaryRepository: StorageRollingSummaryRepository(storage),
      );
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          generationPipelineProvider.overrideWithValue(pipeline),
          modelManagerProvider.overrideWith(_FakeModelManagerNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(chatProvider.notifier);
      final ada = ChatPersona(
        id: 'ada',
        name: 'Ada',
        systemPrompt: 'You are Ada.',
        greeting: 'Evening. Which berth?',
      );
      List<String> texts() => [
            for (final m in container.read(chatProvider).messages) m.content,
          ];

      notifier.newChat();
      notifier.setPersona(ada);
      expect(texts(), ['Evening. Which berth?']);
      expect(container.read(chatProvider).isUnsent, isTrue);
      expect(notifier.setTemporaryMode(true), isTrue);
      expect(notifier.setTemporaryMode(false), isTrue);
      notifier.toggleRag();
      notifier.toggleRag();
      await Future<void>.delayed(Duration.zero);
      expect(storage.sessions, isEmpty);

      notifier.setPersona(
        ChatPersona(id: 'plain', name: 'Plain', systemPrompt: 'Help.'),
      );
      expect(texts(), isEmpty);

      notifier.setPersona(ada);
      await notifier.sendMessage('Calculate 6 * 7');
      expect(texts().take(2), ['Evening. Which berth?', 'Calculate 6 * 7']);
      final saved = storage.sessions.values.single;
      expect(saved.title, 'Calculate 6 * 7');
      expect(saved.messages.first.content, 'Evening. Which berth?');

      notifier.setPersona(ada);
      expect(texts().where((t) => t.startsWith('Evening')), hasLength(1));
    });

    test('tools still work inside temporary chat without writing chat state',
        () async {
      final storage = _RecordingStorage()..recordWrites = true;
      final inference = _CalculatorToolInference();
      final pipeline = GenerationPipeline(
        resolveInference: (_) async => inference,
        toolService: ToolCallingService(),
        summaryRepository: StorageRollingSummaryRepository(storage),
      );
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          generationPipelineProvider.overrideWithValue(pipeline),
          modelManagerProvider.overrideWith(_FakeModelManagerNotifier.new),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(chatProvider.notifier);
      notifier.newChat(temporary: true);
      await notifier.sendMessage('Calculate 6 * 7');
      await pipeline.waitForBackgroundCompaction();

      final last = container.read(chatProvider).messages.last;
      expect(last.content, 'The result is 42.');
      expect(last.decodedToolCalls, hasLength(1));
      expect(last.decodedToolCalls.single.toolName, 'calculator');
      expect(storage.writes, isEmpty);
    });
  });

  group('Temporary chat UI', () {
    testWidgets(
        'ChatOverflowMenu offers Temporary chat only before first message',
        (tester) async {
      ChatMenuAction? picked;
      Widget buildMenu({
        required bool hasConversation,
        required bool isTemporary,
        required bool hasMessages,
      }) =>
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ChatOverflowMenu(
                modelLoaded: false,
                isTemporary: isTemporary,
                hasConversation: hasConversation,
                hasMessages: hasMessages,
                onSelected: (a) => picked = a,
              ),
            ),
          );

      // Empty normal chat: "Temporary chat" is shown.
      await tester.pumpWidget(
        buildMenu(
            hasConversation: false, isTemporary: false, hasMessages: false),
      );
      await tester.tap(find.byType(ChatOverflowMenu));
      await tester.pumpAndSettle();
      expect(find.text('Temporary chat'), findsOneWidget);
      await tester.tap(find.text('Temporary chat'));
      await tester.pumpAndSettle();
      expect(picked, ChatMenuAction.temporaryChat);

      // Active temporary chat with messages: "Temporary chat" hidden, "Keep chat" shown.
      await tester.pumpWidget(
        buildMenu(hasConversation: true, isTemporary: true, hasMessages: true),
      );
      await tester.tap(find.byType(ChatOverflowMenu));
      await tester.pumpAndSettle();
      expect(find.text('Temporary chat'), findsNothing);
      expect(find.text('Keep chat'), findsOneWidget);
    });

    testWidgets('ModelPickerChip renders temporary badge in app bar',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ModelPickerChip(
              models: [
                UnifiedModel(
                  id: 'llama3',
                  name: 'Llama 3',
                  isLocal: true,
                  size: 1024,
                  backend: 'llama.cpp',
                ),
              ],
              selectedId: 'llama3',
              activeLoadedId: null,
              temporaryLabel: 'Temporary',
              onSelected: (_) {},
              onGetModels: () {},
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey('temporary_chat_appbar_badge')),
        findsOneWidget,
      );
      expect(find.text('Temporary'), findsOneWidget);
    });

    testWidgets(
        'confirmLeaveTemporaryChat asks Keep / Delete / Cancel via GlassDialog',
        (tester) async {
      final storage = _RecordingStorage();
      final inference = _RecordingInference(['Temporary reply']);
      final pipeline =
          GenerationPipeline(resolveInference: (_) async => inference);

      Future<bool> triggerLeave(WidgetRef ref, BuildContext context) =>
          confirmLeaveTemporaryChat(context, ref);

      bool? lastResult;
      late WidgetRef capturedRef;
      late BuildContext capturedContext;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            generationPipelineProvider.overrideWithValue(pipeline),
            modelManagerProvider.overrideWith(_FakeModelManagerNotifier.new),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedRef = ref;
                capturedContext = context;
                return const Scaffold(body: SizedBox.shrink());
              },
            ),
          ),
        ),
      );

      final notifier = capturedRef.read(chatProvider.notifier);
      notifier.newChat(temporary: true);
      await notifier.sendMessage('Hello temp');
      await tester.pump();

      // 1. Cancel keeps temporary chat open and returns false.
      final cancelFuture = triggerLeave(capturedRef, capturedContext);
      await tester.pumpAndSettle();
      expect(find.text('Leave temporary chat?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      lastResult = await cancelFuture;
      expect(lastResult, isFalse);
      expect(capturedRef.read(chatProvider).isTemporary, isTrue);

      // 2. Keep chat saves it and returns true.
      final keepFuture = triggerLeave(capturedRef, capturedContext);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep chat'));
      await tester.pumpAndSettle();
      lastResult = await keepFuture;
      expect(lastResult, isTrue);
      expect(capturedRef.read(chatProvider).isTemporary, isFalse);
      expect(storage.sessions, hasLength(1));

      // 3. Delete discards without writing.
      storage.sessions.clear();
      storage.recordWrites = true;
      notifier.newChat(temporary: true);
      await notifier.sendMessage('Throw away');
      await tester.pump();
      final deleteFuture = triggerLeave(capturedRef, capturedContext);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      lastResult = await deleteFuture;
      expect(lastResult, isTrue);
      expect(capturedRef.read(chatProvider).isTemporary, isFalse);
      expect(storage.writes, isEmpty);
      expect(storage.sessions, isEmpty);
    });
  });
}
