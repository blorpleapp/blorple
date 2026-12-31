import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/features/chat/domain/models/message_citation.dart';
import 'package:pocketllm_lite/features/chat/domain/models/skill.dart';
import 'package:pocketllm_lite/features/chat/domain/models/tool_call_record.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/widgets/chat_bubble.dart';
import 'package:pocketllm_lite/features/cloud_backup/data/cloud_collections.dart';
import 'package:pocketllm_lite/features/projects/domain/project.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/chat_branch_service.dart';
import 'package:pocketllm_lite/services/context_compactor.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/pdf_export_service.dart';
import 'package:pocketllm_lite/services/storage_rolling_summary_repository.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _InMemoryStorage extends StorageService {
  final Map<String, dynamic> settings = {
    AppConstants.hapticFeedbackKey: false,
  };
  final Map<String, ChatSession> sessions = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings.containsKey(key) ? settings[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    settings[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    settings.remove(key);
  }

  @override
  List<ChatSession> getChatSessions() => sessions.values.toList();

  @override
  ChatSession? getChatSession(String id) => sessions[id];

  @override
  Future<void> saveChatSession(ChatSession session, {bool log = true}) async {
    sessions[session.id] = session;
  }

  @override
  Future<void> deleteChatSession(String id, {bool log = true}) async {
    sessions.remove(id);
  }

  @override
  List<ChatPersona> getPersonas() => const [];

  @override
  List<Skill> getSkills() => const [];

  @override
  Project? getProject(String id) => null;

  @override
  Future<void> logActivity(String action, String details) async {}
}

class _FakeModelManagerNotifier extends ModelManagerNotifier {
  @override
  ModelManagerState build() => const ModelManagerState(models: {});
}

class _ScriptedInference implements InferenceService {
  final List<FutureOr<List<String>> Function(ChatRequest)> handlers;
  final List<ChatRequest> receivedRequests = [];
  int _index = 0;

  _ScriptedInference(this.handlers);

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    receivedRequests.add(request);
    final handler =
        handlers[_index < handlers.length ? _index++ : handlers.length - 1];
    final chunks = await handler(request);
    for (final chunk in chunks) {
      yield ChatToken(text: chunk);
    }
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

class _SlowCancellableInference implements InferenceService {
  final Completer<void> started = Completer<void>();
  final Completer<void> release = Completer<void>();

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    if (!started.isCompleted) started.complete();
    await release.future;
    yield const ChatToken(text: 'should not arrive');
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

/// The boxes were last used inside the test's fake clock, so they have to be
/// closed while it still runs.
Future<void> _closeStorage(WidgetTester tester, Directory dir) async {
  var done = false;
  final closed = Hive.close().whenComplete(() => done = true);
  // A busy computer needs longer, so this waits for the result, not a time.
  for (var i = 0; i < 2000 && !done; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
  await closed;
  await tester.runAsync(() => dir.delete(recursive: true));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReplyVersion & ChatMessage model', () {
    test(
        'adding, switching, and deleting versions preserves per-version fields',
        () {
      final citation = const MessageCitation(
        filename: 'notes.md',
        excerpt: 'Important excerpt',
      ).encode();
      final tool = const ToolCallRecord(
        id: 'tc1',
        toolName: 'calculator',
        humanSummary: 'Calculated 2+2',
        status: ToolCallStatus.success,
        arguments: {'expression': '2+2'},
        rawOutput: '4',
      ).encode();

      final v1 = ChatMessage(
        role: 'assistant',
        content: 'First answer',
        timestamp: DateTime.utc(2026, 12, 22, 10, 0),
        thinkingContent: 'First thought',
        citations: [citation],
        toolCalls: [tool],
        tokensPerSecond: 14.2,
        avatarSeed: 'av1_11111111',
      );
      final v2Raw = ChatMessage(
        role: 'assistant',
        content: 'Second answer',
        timestamp: DateTime.utc(2026, 12, 22, 10, 1),
        tokensPerSecond: 21.5,
        avatarSeed: 'av1_22222222',
      );

      final twoVersions = v1.withAddedVersion(
        v2Raw,
        previousModelId: 'model-a',
        newModelId: 'model-b',
      );

      expect(twoVersions.versionCount, 2);
      expect(twoVersions.activeVersionIndex, 1);
      expect(twoVersions.content, 'Second answer');
      expect(twoVersions.thinkingContent, isNull);
      expect(twoVersions.citations, isNull);
      expect(twoVersions.toolCalls, isNull);
      expect(twoVersions.tokensPerSecond, 21.5);
      expect(twoVersions.avatarSeed, 'av1_22222222');
      expect(twoVersions.decodedOtherVersions.single.modelId, 'model-a');

      // Switch back to v1: restores v1's thinking, citations, tool calls & speed.
      final backToV1 = twoVersions.switchToVersion(0, activeModelId: 'model-b');
      expect(backToV1.activeVersionIndex, 0);
      expect(backToV1.content, 'First answer');
      expect(backToV1.thinkingContent, 'First thought');
      expect(backToV1.citations, [citation]);
      expect(backToV1.toolCalls, [tool]);
      expect(backToV1.tokensPerSecond, 14.2);
      expect(backToV1.avatarSeed, 'av1_11111111');

      // Delete active v1: neighbour v2 becomes the sole version.
      final afterDelete = backToV1.deleteActiveVersion();
      expect(afterDelete.versionCount, 1);
      expect(afterDelete.hasMultipleVersions, isFalse);
      expect(afterDelete.versions, isNull);
      expect(afterDelete.activeVersion, isNull);
      expect(afterDelete.content, 'Second answer');
      expect(afterDelete.thinkingContent, isNull);
    });

    test('caps versions at 10 and drops the oldest non-active version', () {
      var msg = ChatMessage(
        role: 'assistant',
        content: 'v0',
        timestamp: DateTime.utc(2026, 12, 22, 10, 0),
      );
      for (var i = 1; i < 12; i++) {
        msg = msg.withAddedVersion(
          ChatMessage(
            role: 'assistant',
            content: 'v$i',
            timestamp: DateTime.utc(2026, 12, 22, 10, i),
          ),
        );
      }

      expect(msg.versionCount, maxReplyVersions);
      expect(msg.activeVersionIndex, maxReplyVersions - 1);
      expect(msg.content, 'v11');
      final all = msg.allVersions();
      expect(all.map((v) => v.content).toList(), [
        'v2',
        'v3',
        'v4',
        'v5',
        'v6',
        'v7',
        'v8',
        'v9',
        'v10',
        'v11',
      ]);
    });

    test('equality, hashCode, and copyWith handle versions and activeVersion',
        () {
      final base = ChatMessage(
        role: 'assistant',
        content: 'v1',
        timestamp: DateTime.utc(2026, 12, 22, 10, 0),
      );
      final versioned = base.withAddedVersion(
        ChatMessage(
          role: 'assistant',
          content: 'v2',
          timestamp: DateTime.utc(2026, 12, 22, 10, 1),
        ),
      );
      final same = versioned.copyWith();
      final cleared = versioned.copyWith(versions: null, activeVersion: null);

      expect(same, versioned);
      expect(same.hashCode, versioned.hashCode);
      expect(cleared == versioned, isFalse);
      expect(cleared.versions, isNull);
      expect(cleared.activeVersion, isNull);
    });
  });

  group('Persistence, backup, export, cloud sync, and branching', () {
    test(
        'Hive adapter, backup/restore, JSON export, cloud sync, Markdown/PDF, and branching',
        () async {
      final dir = await Directory.systemTemp.createTemp('blorple_ver_test_');
      try {
        var storage = StorageService();
        await storage.init(testPath: dir.path);

        final v1 = ChatMessage(
          role: 'assistant',
          content: 'Old reply text',
          timestamp: DateTime.utc(2026, 12, 22, 11, 0),
          thinkingContent: 'Old reasoning',
          tokensPerSecond: 12.0,
        );
        final versioned = v1
            .withAddedVersion(
              ChatMessage(
                role: 'assistant',
                content: 'Active reply text',
                timestamp: DateTime.utc(2026, 12, 22, 11, 1),
                thinkingContent: 'New reasoning',
                tokensPerSecond: 18.5,
              ),
              previousModelId: 'qwen3',
              newModelId: 'qwen3',
            )
            .switchToVersion(0); // Make v1 active (1/2)

        final session = ChatSession(
          id: 'chat-ver-1',
          title: 'Versioned chat',
          model: 'qwen3',
          createdAt: DateTime.utc(2026, 12, 22, 11, 0),
          messages: [
            ChatMessage(
              role: 'user',
              content: 'Hello',
              timestamp: DateTime.utc(2026, 12, 22, 10, 59),
            ),
            versioned,
          ],
        );

        await storage.saveChatSession(session, log: false);

        // 1. Re-open Hive to verify binary adapter round-trip.
        await Hive.close();
        storage = StorageService();
        await storage.init(testPath: dir.path);

        final reloaded = storage.getChatSession('chat-ver-1')!;
        expect(reloaded.messages[1].content, 'Old reply text');
        expect(reloaded.messages[1].versionCount, 2);
        expect(reloaded.messages[1].activeVersionIndex, 0);
        expect(
          reloaded.messages[1].switchToVersion(1).content,
          'Active reply text',
        );

        // 2. Markdown & PDF export use active version only.
        final md = storage.exportToMarkdown(chatIds: ['chat-ver-1']);
        expect(md, contains('Old reply text'));
        expect(md, isNot(contains('Active reply text')));
        final pdfBytes = await PdfExportService().generateChatPdf(
          sessions: [reloaded],
        );
        expect(pdfBytes, isNotEmpty);

        // 3. Backup / restore preserves versions.
        final backup = storage.exportBackupData(chatIds: ['chat-ver-1']);
        await storage.deleteChatSession('chat-ver-1', log: false);
        expect(storage.getChatSession('chat-ver-1'), isNull);

        await storage.restoreBackupDataAtomically(backup);
        final restored = storage.getChatSession('chat-ver-1')!;
        expect(restored.messages[1].versionCount, 2);
        expect(restored.messages[1].activeVersionIndex, 0);
        expect(
          restored.messages[1].switchToVersion(1).content,
          'Active reply text',
        );

        // 4. Legacy JSON without versions loads cleanly.
        final legacySession = storage.chatSessionFromJson({
          'id': 'legacy-1',
          'title': 'Legacy',
          'model': 'llama3',
          'createdAt': DateTime.utc(2025, 1, 1).toIso8601String(),
          'messages': [
            {
              'role': 'assistant',
              'content': 'Legacy answer',
              'timestamp': DateTime.utc(2025, 1, 1).toIso8601String(),
            },
          ],
        });
        expect(legacySession.messages.single.versionCount, 1);
        expect(legacySession.messages.single.versions, isNull);
        expect(legacySession.messages.single.activeVersion, isNull);

        // 5. CloudChats includes versions in payload & hash, and restores them.
        final images = CloudImages((_) async => null);
        final cloudChats = CloudChats(storage, images, (_) => false);
        final itemBefore = await cloudChats.item('chat-ver-1');
        expect(itemBefore, isNotNull);
        final payload = await itemBefore!.load();
        final assistantPart = payload.parts![1];
        expect(assistantPart.data['versions'], isA<List>());
        expect(assistantPart.data['activeVersion'], 0);

        await storage.deleteChatSession('chat-ver-1', log: false);
        await cloudChats.apply('chat-ver-1', payload);
        final cloudRestored = storage.getChatSession('chat-ver-1')!;
        expect(cloudRestored.messages[1].versionCount, 2);
        expect(cloudRestored.messages[1].activeVersionIndex, 0);

        // Switching version changes the cloud item hash.
        await storage.saveChatSession(
          cloudRestored.copyWith(
            messages: [
              cloudRestored.messages[0],
              cloudRestored.messages[1].switchToVersion(1),
            ],
          ),
          log: false,
        );
        final itemAfter = await cloudChats.item('chat-ver-1');
        expect(itemAfter!.hash, isNot(itemBefore.hash));

        // 6. ChatBranchTree continues working with versioned messages.
        final tree = ChatBranchTree();
        tree.addMessage(reloaded.messages[0]);
        final rootId = tree.rootId!;
        tree.addMessage(reloaded.messages[1], parentId: rootId);
        expect(tree.getActiveBranch().last.versionCount, 2);
      } finally {
        await Hive.close();
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      }
    });
  });

  group('ChatNotifier reply versions', () {
    ProviderContainer makeContainer(
      _InMemoryStorage storage,
      InferenceService inference,
    ) {
      final pipeline = GenerationPipeline(
        resolveInference: (_) async => inference,
        summaryRepository: StorageRollingSummaryRepository(storage),
      );
      return ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          generationPipelineProvider.overrideWithValue(pipeline),
          modelManagerProvider.overrideWith(_FakeModelManagerNotifier.new),
        ],
      );
    }

    test('a reply from a server is protected while the app is left', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      const channel = MethodChannel('pocketllm_lite/keepalive');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        final kind = (call.arguments as Map?)?['kind'];
        calls.add([call.method, if (kind != null) kind].join(' '));
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final inference = _ScriptedInference([
        (_) {
          calls.add('reply');
          return ['Answer'];
        },
      ]);
      final container = makeContainer(_InMemoryStorage(), inference);
      addTearDown(container.dispose);
      await container.read(chatProvider.notifier).sendMessage('Question');

      expect(calls, ['start reply', 'reply', 'stop']);
    });

    test(
        'regenerate keeps old reply, active version is used as context, and switching invalidates summary',
        () async {
      final storage = _InMemoryStorage();
      final inference = _ScriptedInference([
        (_) => ['Answer A'],
        (_) => ['Answer B'],
        (_) => ['Follow-up'],
      ]);
      final container = makeContainer(storage, inference);
      addTearDown(container.dispose);

      final notifier = container.read(chatProvider.notifier);
      await notifier.sendMessage('Question 1');
      expect(container.read(chatProvider).messages.last.content, 'Answer A');

      final firstReply = container.read(chatProvider).messages.last;
      await notifier.regenerateMessage(firstReply);

      final afterRegen = container.read(chatProvider).messages.last;
      expect(afterRegen.versionCount, 2);
      expect(afterRegen.activeVersionIndex, 1);
      expect(afterRegen.content, 'Answer B');

      // Store a rolling summary covering message index 1.
      final sessionId = container.read(chatProvider).currentSessionId!;
      final summaryKey = '${AppConstants.rollingSummaryPrefixKey}$sessionId';
      await storage.saveSetting(
        summaryKey,
        CompactionCheckpoint(
          summary: 'Covered Answer B',
          compactedMessageCount: 2,
          updatedAt: DateTime.now().toUtc(),
        ).toJson(),
      );

      // Switch back to version 0 (Answer A) -> invalidates rolling summary & saves.
      await notifier.switchMessageVersion(afterRegen, 0);
      expect(container.read(chatProvider).messages.last.content, 'Answer A');
      expect(storage.settings.containsKey(summaryKey), isFalse);
      expect(
        storage.sessions[sessionId]!.messages.last.content,
        'Answer A',
      );

      // Next message sends the active version ("Answer A") as context.
      await notifier.sendMessage('Question 2');
      final thirdRequest = inference.receivedRequests[2];
      expect(
        thirdRequest.messages
            .where((m) => m.role == 'assistant')
            .map((m) => m.content)
            .toList(),
        ['Answer A'],
      );
    });

    test(
        'failed regeneration restores previous active version and following messages',
        () async {
      final storage = _InMemoryStorage();
      final inference = _ScriptedInference([
        (_) => ['First reply'],
        (_) => ['Second reply'],
        (_) => throw const InferenceError('backend failure'),
      ]);
      final container = makeContainer(storage, inference);
      addTearDown(container.dispose);

      final notifier = container.read(chatProvider.notifier);
      await notifier.sendMessage('Q1');
      await notifier.sendMessage('Q2');
      expect(container.read(chatProvider).messages, hasLength(4));

      // Regenerating the middle reply when inference fails restores all 4 messages.
      final middleReply = container.read(chatProvider).messages[1];
      await notifier.regenerateMessage(middleReply);

      final messages = container.read(chatProvider).messages;
      expect(messages, hasLength(4));
      expect(messages[1].content, 'First reply');
      expect(messages[3].content, 'Second reply');
      // The person still learns why nothing changed.
      expect(container.read(chatProvider).replyNotice, isNotEmpty);
    });

    test(
        'cancelling regeneration before any text restores previous active version',
        () async {
      final storage = _InMemoryStorage();
      final slow = _SlowCancellableInference();
      var calls = 0;
      final pipeline = GenerationPipeline(
        resolveInference: (_) async {
          calls++;
          if (calls == 1) {
            return _ScriptedInference([
              (_) => ['Original reply']
            ]);
          }
          return slow;
        },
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
      await notifier.sendMessage('Hi');
      final original = container.read(chatProvider).messages.last;
      expect(original.content, 'Original reply');

      final regenFuture = notifier.regenerateMessage(original);
      await slow.started.future;
      notifier.cancelGeneration();
      slow.release.complete();
      await regenFuture;

      expect(
          container.read(chatProvider).messages.last.content, 'Original reply');
      expect(container.read(chatProvider).messages.last.versionCount, 1);
    });
  });

  group('ChatBubble version UI', () {
    testWidgets(
        'shows arrows and counter only for multi-version replies and supports swipe',
        (tester) async {
      final dir = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('blorple_bubble_ver_')))!;
      try {
        final storage = StorageService();
        await tester.runAsync(() => storage.init(testPath: dir.path));

        final single = ChatMessage(
          role: 'assistant',
          content: 'Only one',
          timestamp: DateTime.utc(2026, 12, 22, 12, 0),
        );
        final multi = single
            .withAddedVersion(
              ChatMessage(
                role: 'assistant',
                content: 'Second version',
                timestamp: DateTime.utc(2026, 12, 22, 12, 1),
              ),
            )
            .withAddedVersion(
              ChatMessage(
                role: 'assistant',
                content: 'Third version',
                timestamp: DateTime.utc(2026, 12, 22, 12, 2),
              ),
            )
            .switchToVersion(1); // active 2/3

        int? selected;
        var deleted = false;

        Widget wrap(ChatBubble bubble) => ProviderScope(
              overrides: [
                storageServiceProvider.overrideWithValue(storage),
              ],
              child: MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(body: bubble),
              ),
            );

        // Single-version reply: no version switcher.
        await tester.pumpWidget(
          wrap(
            ChatBubble(
              message: single,
              onSelectVersion: (i) => selected = i,
              onDeleteVersion: () => deleted = true,
            ),
          ),
        );
        expect(
            find.byKey(const ValueKey('reply_version_counter')), findsNothing);

        // Multi-version reply: shows "2/3" with 48dp arrows.
        await tester.pumpWidget(
          wrap(
            ChatBubble(
              message: multi,
              onSelectVersion: (i) => selected = i,
              onDeleteVersion: () => deleted = true,
            ),
          ),
        );
        expect(find.text('2/3'), findsOneWidget);
        final prevSize =
            tester.getSize(find.byKey(const ValueKey('reply_version_prev')));
        final nextSize =
            tester.getSize(find.byKey(const ValueKey('reply_version_next')));
        expect(prevSize.width, greaterThanOrEqualTo(48));
        expect(prevSize.height, greaterThanOrEqualTo(48));
        expect(nextSize.width, greaterThanOrEqualTo(48));
        expect(nextSize.height, greaterThanOrEqualTo(48));

        await tester.tap(find.byKey(const ValueKey('reply_version_prev')));
        expect(selected, 0);

        await tester.tap(find.byKey(const ValueKey('reply_version_next')));
        expect(selected, 2);

        // Swipe left moves to next version (2).
        selected = null;
        await tester.fling(
            find.text('Second version'), const Offset(-200, 0), 800);
        await tester.pumpAndSettle();
        expect(selected, 2);

        // Swipe right moves to previous version (0).
        selected = null;
        await tester.fling(
            find.text('Second version'), const Offset(200, 0), 800);
        await tester.pumpAndSettle();
        expect(selected, 0);

        // Overflow menu contains "Delete this version".
        await tester.tap(find.byTooltip('More reply actions'));
        await tester.pumpAndSettle();
        expect(find.text('Delete this version'), findsOneWidget);
        await tester.tap(find.text('Delete this version'));
        await tester.pumpAndSettle();
        expect(deleted, isTrue);

        // Disabled while busy (reply being written).
        selected = null;
        await tester.pumpWidget(
          wrap(
            ChatBubble(
              message: multi,
              isBusy: true,
              onSelectVersion: (i) => selected = i,
              onDeleteVersion: () => deleted = true,
            ),
          ),
        );
        await tester.tap(find.byKey(const ValueKey('reply_version_prev')));
        await tester.fling(
            find.text('Second version'), const Offset(-200, 0), 800);
        expect(selected, isNull);
      } finally {
        await _closeStorage(tester, dir);
      }
    });
  });
}
