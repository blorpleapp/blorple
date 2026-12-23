import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/device_tool_action_service.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

/// Answers each request with the next of [replies].
class _ScriptedInference implements InferenceService {
  _ScriptedInference(this.replies);

  final List<String> replies;
  final List<String> requests = [];

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    // The loop keeps adding to the same list, so copy what is sent now.
    requests.add(request.messages.map((m) => m.content).join('\n'));
    yield ChatToken(text: replies[requests.length - 1]);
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
  final List<String> done = [];

  @override
  Future<Map<String, dynamic>> createNote(String title, String content) async {
    done.add('note: $content');
    return {'id': '1', 'title': title};
  }

  @override
  Future<void> openEmailDraft({
    required String recipient,
    required String subject,
    required String body,
  }) async =>
      done.add('draft: $body');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

String _call(String tool, Map<String, String> arguments) =>
    jsonEncode({'tool': tool, 'arguments': arguments});

/// "Read the contract, note the risk and draft an email": three tools in one
/// reply, each fed with what the one before returned.
void main() {
  late _ScriptedInference inference;
  late _Actions actions;
  late List<String> asked;

  setUp(() {
    actions = _Actions();
    asked = [];
    inference = _ScriptedInference([
      _call('local_rag_search', {'query': 'contract risks'}),
      _call('notes', {'title': 'Risk', 'content': 'Notice is 90 days'}),
      _call('draft_email', {
        'recipient': 'sam@example.com',
        'subject': 'Contract',
        'body': 'The notice period is 90 days.',
      }),
      'Noted the risk and opened a draft.',
    ]);
  });

  Future<String> run({Set<String> refuse = const {}}) async {
    final reply = StringBuffer();
    await for (final token in GenerationPipeline(
      resolveInference: (_) async => inference,
      toolService: ToolCallingService(
        deviceActions: actions,
        ragSearchHandler: (query) async => 'Clause 7: notice is 90 days.',
      ),
    ).stream(
      const ChatRequest(
        modelId: 'verified-model',
        messages: [
          ChatRequestMessage(
            role: 'user',
            content: 'Read the contract, note the risk and draft an email.',
          ),
        ],
      ),
      options: GenerationOptions(
        enableTools: true,
        allowedTools: const {'local_rag_search', 'notes', 'draft_email'},
        confirmTool: (tool, call) async {
          asked.add(call.name);
          return !refuse.contains(call.name);
        },
      ),
    )) {
      reply.write(token.text);
    }
    return reply.toString();
  }

  test('reads a document, writes a note and drafts an email', () async {
    final reply = await run();

    expect(actions.done, [
      'note: Notice is 90 days',
      'draft: The notice period is 90 days.',
    ]);
    expect(inference.requests[1], contains('Clause 7: notice is 90 days.'));
    expect(asked, containsAllInOrder(['notes', 'draft_email']));
    expect(reply, contains('Noted the risk and opened a draft.'));
  });

  test('a refused step does not run, and the model is told', () async {
    await run(refuse: {'notes'});

    expect(actions.done, ['draft: The notice period is 90 days.']);
    expect(inference.requests[2], contains('not confirmed by the user'));
  });
}
