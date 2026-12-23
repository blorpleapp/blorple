import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/chat/domain/models/skill.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _Storage extends StorageService {
  final values = <String, dynamic>{};
  final sessions = <ChatSession>[];

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      values[key] = value;

  @override
  Future<void> deleteSetting(String key) async => values.remove(key);

  @override
  List<Skill> getSkills() => const [];

  @override
  List<ChatPersona> getPersonas() => const [];

  @override
  List<ChatSession> getChatSessions() => sessions;

  @override
  ChatSession? getChatSession(String id) =>
      sessions.where((s) => s.id == id).firstOrNull;

  @override
  Future<void> saveChatSession(ChatSession session, {bool log = true}) async {
    sessions
      ..removeWhere((s) => s.id == session.id)
      ..add(session);
  }

  @override
  Future<void> deleteChatSession(String id, {bool log = true}) async =>
      sessions.removeWhere((s) => s.id == id);
}

/// Hands each reply its own stream, so a test decides when words arrive.
class _Inference extends Fake implements InferenceService {
  final replies = <StreamController<ChatToken>>[];

  @override
  Stream<ChatToken> chatStream(ChatRequest request) {
    final reply = StreamController<ChatToken>();
    replies.add(reply);
    return reply.stream;
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<List<LLMModel>> listModels() async => const [];

  @override
  Future<void> loadModel(String modelId,
      {ProgressCallback? onProgress}) async {}

  @override
  Future<InferenceMetrics> getMetrics() async => const InferenceMetrics();
}

void main() {
  late _Storage storage;
  late _Inference inference;
  late ProviderContainer container;
  late ChatNotifier chat;

  ChatState state() => container.read(chatProvider);
  Future<void> settle() => Future<void>.delayed(
        const Duration(milliseconds: 60),
      );

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(done(), isTrue);
  }

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    storage = _Storage();
    inference = _Inference();
    container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        generationPipelineProvider.overrideWithValue(
          GenerationPipeline(resolveInference: (_) async => inference),
        ),
      ],
    );
    addTearDown(container.dispose);
    chat = container.read(chatProvider.notifier)..setModel('server-model');
    if (state().useTools) chat.toggleTools();
  });

  test('a reply left for a new chat stays in its own chat', () async {
    unawaited(chat.sendMessage('First question please'));
    await until(() => inference.replies.length == 1);
    inference.replies[0].add(const ChatToken(text: 'Half an answer'));
    await until(() => state().streamingContent.isNotEmpty);
    final first = state().currentSessionId!;

    chat.newChat();
    expect(state().isGenerating, isFalse);
    expect(state().messages, isEmpty);

    unawaited(chat.sendMessage('Second question please'));
    await until(() => inference.replies.length == 2);
    // The reply that was left is still talking.
    inference.replies[0].add(const ChatToken(text: ' that kept going'));
    unawaited(inference.replies[0].close());
    await settle();
    expect(state().isGenerating, isTrue);
    expect(state().messages, hasLength(1));

    inference.replies[1].add(const ChatToken(text: 'Second answer'));
    unawaited(inference.replies[1].close());
    await until(() => !state().isGenerating);

    expect(
      [for (final m in state().messages) m.content],
      ['Second question please', 'Second answer'],
    );
    expect(
      [for (final m in storage.getChatSession(first)!.messages) m.content],
      ['First question please', 'Half an answer'],
    );
    expect(storage.sessions, hasLength(2));
  });

  test('opening a saved chat mid-reply does not change it', () async {
    final saved = ChatSession(
      id: 'saved',
      title: 'Saved',
      model: 'server-model',
      messages: [
        ChatMessage(
          role: 'user',
          content: 'Old question',
          timestamp: DateTime(2026),
        ),
      ],
      createdAt: DateTime(2026),
    );
    storage.sessions.add(saved);
    unawaited(chat.sendMessage('First question please'));
    await until(() => inference.replies.length == 1);

    chat.loadSession(saved);
    inference.replies[0].add(const ChatToken(text: 'Late answer'));
    unawaited(inference.replies[0].close());
    await settle();

    expect(state().isGenerating, isFalse);
    expect(state().messages.single.content, 'Old question');
    expect(storage.getChatSession('saved')!.messages, hasLength(1));
  });

  test('deleting the chat being answered does not bring it back', () async {
    unawaited(chat.sendMessage('First question please'));
    await until(() => inference.replies.length == 1);
    inference.replies[0].add(const ChatToken(text: 'Half an answer'));
    await until(() => state().streamingContent.isNotEmpty);

    await chat.deleteSessionById(state().currentSessionId!);
    unawaited(inference.replies[0].close());
    await settle();

    expect(storage.sessions, isEmpty);
    expect(state().messages, isEmpty);
  });

  test('the Knowledge Base and tools switches stay with their chat', () async {
    ChatSession saved(String id) => ChatSession(
          id: id,
          title: id,
          model: 'local-model',
          messages: [
            ChatMessage(
              role: 'user',
              content: 'Question',
              timestamp: DateTime(2026),
            ),
          ],
          createdAt: DateTime(2026),
        );
    storage.sessions.addAll([saved('a'), saved('b')]);

    chat.loadSession(storage.getChatSession('a')!);
    chat.toggleRag();
    chat.toggleTools();
    await settle();

    chat.loadSession(storage.getChatSession('b')!);
    expect((state().useRag, state().useTools), (false, true));

    chat.loadSession(storage.getChatSession('a')!);
    expect((state().useRag, state().useTools), (true, false));
  });
}
