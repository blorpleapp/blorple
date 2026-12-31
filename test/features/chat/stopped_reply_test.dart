import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_persona.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/features/chat/domain/models/skill.dart';
import 'package:pocketllm_lite/features/chat/domain/models/tool_call_record.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/chat_provider.dart';
import 'package:pocketllm_lite/features/projects/domain/project.dart';
import 'package:pocketllm_lite/providers/model_manager_provider.dart';
import 'package:pocketllm_lite/services/device_tool_action_service.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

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

/// Plays one stream per request.
class _Inference implements InferenceService {
  _Inference(this.replies);

  final List<Stream<ChatToken> Function()> replies;
  final List<List<ChatRequestMessage>> requests = [];

  @override
  Stream<ChatToken> chatStream(ChatRequest request) {
    requests.add([...request.messages]);
    return replies[requests.length - 1]();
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
      const [1, 0];
}

class _Actions implements DeviceToolActionService {
  int notes = 0;

  @override
  Future<Map<String, dynamic>> createNote(String title, String content) async {
    notes++;
    return {'id': '1', 'title': title};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Stream<ChatToken> _say(String text) => Stream.value(ChatToken(text: text));

Stream<ChatToken> _call(String tool, Map<String, String> arguments) =>
    _say(jsonEncode({'tool': tool, 'arguments': arguments}));

Stream<ChatToken> _note() =>
    _call('notes', {'title': 'Lamp', 'content': 'Lamp check is due'});

Stream<ChatToken> _email() => _call('draft_email',
    {'recipient': 'sam@example.com', 'subject': 'Lamp', 'body': 'Due.'});

/// A reply that ends early keeps what it wrote and shows what it did.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _InMemoryStorage storage;
  late _Actions actions;
  late ProviderContainer container;

  ChatNotifier open(_Inference inference) {
    storage = _InMemoryStorage();
    actions = _Actions();
    container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        generationPipelineProvider.overrideWithValue(GenerationPipeline(
          resolveInference: (_) async => inference,
          toolService: ToolCallingService(deviceActions: actions),
        )),
        modelManagerProvider.overrideWith(_FakeModelManagerNotifier.new),
      ],
    );
    addTearDown(container.dispose);
    return container.read(chatProvider.notifier);
  }

  ChatState state() => container.read(chatProvider);

  Future<ToolCallRecord> question(String tool) async {
    for (var i = 0; i < 200; i++) {
      final waiting = state().activeToolCalls.where((call) =>
          call.toolName == tool &&
          call.status == ToolCallStatus.awaitingConfirmation);
      if (waiting.isNotEmpty) return waiting.first;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('$tool never asked');
  }

  List<ToolCallStatus> steps(ChatMessage reply) => [
        for (final call in reply.toolCalls ?? const <String>[])
          ToolCallRecord.tryDecode(call)!.status,
      ];

  test('Stop keeps the step that ran and cancels the one that waited',
      () async {
    final inference = _Inference([_note, _email, () => _say('Hello')]);
    final chat = open(inference);

    final sending = chat.sendMessage('Save a note and draft an email to Sam');
    chat.resolveToolConfirmation((await question('notes')).id, true);
    await question('draft_email');
    chat.cancelGeneration();
    await sending;

    expect(actions.notes, 1);
    final reply = state().messages.last;
    expect(reply.role, 'assistant');
    expect(steps(reply), [ToolCallStatus.success, ToolCallStatus.cancelled]);
    expect(state().isGenerating, isFalse);
    expect(
        storage.sessions.values.single.messages.last.toolCalls, hasLength(2));

    // It has no words, so the next request does not carry it.
    await chat.sendMessage('Hi there');
    expect(
      inference.requests.last.where((m) => m.content.trim().isEmpty),
      isEmpty,
    );
  });

  test('Stop keeps the words written so far', () async {
    final written = Completer<void>();
    final release = Completer<void>();
    final chat = open(_Inference([
      () async* {
        yield const ChatToken(text: 'The lamp is ');
        yield const ChatToken(text: 'by the door');
        written.complete();
        await release.future;
      },
    ]));

    final sending = chat.sendMessage('Where is the lamp?');
    await written.future;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    chat.cancelGeneration();
    release.complete();
    await sending;

    expect(state().messages.last.content, 'The lamp is by the door');
  });

  test('Stop before anything was written adds no message', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final chat = open(_Inference([
      () async* {
        started.complete();
        await release.future;
      },
    ]));

    final sending = chat.sendMessage('Where is the lamp?');
    await started.future;
    chat.cancelGeneration();
    release.complete();
    await sending;

    expect(state().messages.map((m) => '${m.role}: ${m.content}'),
        ['user: Where is the lamp?']);
  });

  test('an error keeps the step that ran and says what went wrong', () async {
    final chat = open(_Inference([
      _note,
      () => Stream.error(Exception('connection lost')),
    ]));

    final sending = chat.sendMessage('Save a note about the lamp');
    chat.resolveToolConfirmation((await question('notes')).id, true);
    await sending;

    final reply = state().messages.last;
    expect(steps(reply), [ToolCallStatus.success]);
    expect(reply.content, startsWith('⚠️'));
  });

  test('a connection that breaks off mid-reply keeps the words and says so',
      () async {
    final chat = open(_Inference([
      () async* {
        yield const ChatToken(text: 'The lamp is ');
        throw const SocketException('Software caused connection abort');
      },
    ]));

    await chat.sendMessage('Where is the lamp?');

    final reply = state().messages.last;
    expect(reply.content, startsWith('The lamp is'));
    expect(reply.content, contains('The connection broke off'));
    expect(reply.content, isNot(contains('Could not reach')));
  });
}
