// What a chat model has to do before Blorple calls it certified. The same
// checks run on a phone (integration_test/model_certification_test.dart) and
// on a computer (tool/certify/certify_model_test.dart).

import 'dart:io';

import 'package:llamadart/llamadart.dart' show KvCacheType;
import 'package:pocketllm_lite/services/device_spec_service.dart';
import 'package:pocketllm_lite/services/gguf_header_parser.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/memory_estimator.dart';

/// One question the model was asked and whether the reply was acceptable.
class CheckResult {
  const CheckResult(this.name, this.passed, this.reply, {this.needed = true});

  final String name;
  final bool passed;

  /// Whether a failure keeps the model from being certified. The others
  /// describe what the model can do.
  final bool needed;
  final String reply;

  Map<String, Object> toJson() => {
        'name': name,
        'passed': passed,
        'needed': needed,
        'reply': reply.length > 160 ? '${reply.substring(0, 160)}...' : reply,
      };
}

class _Reply {
  _Reply(this.text, this.thought, this.tokens, this.firstMs, this.speed);

  final String text;
  final String thought;
  final int tokens;
  final int firstMs;
  final double speed;
}

/// Pieces of a chat template that must never reach the reader.
final _leaked = RegExp(
  r'<\|[a-z_]+\|>|<\/?(start_of_turn|end_of_turn|think|s|bos|eos)>|\[\/?INST\]',
);

/// The runtime streams reasoning inside these tags, in front of the answer.
final _reasoning = RegExp(r'<think>(.*?)(</think>|$)', dotAll: true);

/// Phones by total memory, for the "from" column of the report.
const phoneTiersGb = [4, 6, 8, 12, 16];

class ModelCertifier {
  ModelCertifier(this.service, this.modelId, {this.contextSize = 2048});

  final LlamaCppInferenceService service;
  final String modelId;
  final int contextSize;

  Future<Map<String, Object?>> run(File model) async {
    final load = Stopwatch()..start();
    await service.loadModel(modelId);
    load.stop();

    final checks = <CheckResult>[];
    final speeds = <double>[];
    final firsts = <int>[];

    Future<void> check(
      String name,
      List<ChatRequestMessage> messages,
      bool Function(_Reply) accept, {
      String? system,
      int maxTokens = 256,
      bool thinking = false,
      bool needed = true,
      List<ToolSchema> tools = const [],
    }) async {
      try {
        final reply = await _ask(
          messages,
          system: system,
          maxTokens: maxTokens,
          thinking: thinking,
          tools: tools,
        );
        if (reply.tokens >= 8) speeds.add(reply.speed);
        firsts.add(reply.firstMs);
        final ok = !_leaked.hasMatch(reply.text) && accept(reply);
        checks.add(CheckResult(name, ok, reply.text.trim(), needed: needed));
      } catch (error) {
        checks.add(CheckResult(name, false, 'Error: $error', needed: needed));
      }
    }

    bool has(_Reply r, String word) =>
        r.text.toLowerCase().contains(word.toLowerCase());

    await check(
      'Answers a question',
      [_user('What is the capital of France? Answer in one sentence.')],
      (r) => has(r, 'Paris'),
    );
    await check(
      'Stops when the answer is done',
      [_user('Reply with only the word: ready')],
      (r) => has(r, 'ready') && r.tokens < 256,
    );
    await check(
      'Follows the system prompt',
      [_user('What is your name?')],
      (r) => has(r, 'Zorblax'),
      system: 'You are Zorblax, a friendly robot. '
          'When asked, say that your name is Zorblax.',
    );
    await check(
      'Remembers earlier messages',
      [
        _user('My cat is called Pistachio.'),
        _assistant('What a lovely name for a cat!'),
        _user('What is my cat called?'),
      ],
      (r) => has(r, 'Pistachio'),
    );
    await check(
      'Answers when the chat opens with the assistant',
      [
        _assistant('Welcome, traveller. Ask me anything.'),
        _user('What is 2 + 3? Answer with the number.'),
      ],
      (r) => has(r, '5') || has(r, 'five'),
    );
    await check(
      'Finds a fact in a long message',
      [
        _user(
          'Read these notes.\n'
          '${List.generate(30, (i) => 'Note ${i + 1}: shelf ${i + 1} was dusted and the labels were checked.').join('\n')}\n'
          'Note 31: the spare key is under the blue flowerpot.\n'
          '${List.generate(30, (i) => 'Note ${i + 32}: box ${i + 1} was moved to the cellar.').join('\n')}\n'
          'Where is the spare key?',
        ),
      ],
      (r) => has(r, 'flowerpot') || has(r, 'flower pot'),
    );
    await check(
      'Writes accents and emoji intact',
      [_user('Repeat exactly this text: Grüße aus Köln 🌧️')],
      (r) => r.text.contains('Köln') && !r.text.contains('\uFFFD'),
    );
    checks.add(await _stopsOnRequest());

    await check(
      'Thinks before it answers',
      [
        _user(
          'I buy one pen for 2 euros and one book for 5 euros. '
          'How many euros do I pay in total?',
        ),
      ],
      (r) => r.thought.trim().isNotEmpty && has(r, '7'),
      thinking: true,
      maxTokens: 900,
      needed: false,
    );
    await check(
      'Calls a tool',
      [_user('What is the weather in Oslo right now?')],
      (r) => has(r, 'get_weather') && has(r, 'Oslo'),
      needed: false,
      tools: const [
        ToolSchema(
          name: 'get_weather',
          description: 'Current weather in a city',
          parameters: {
            'type': 'object',
            'properties': {
              'city': {'type': 'string', 'description': 'Name of the city'},
            },
            'required': ['city'],
          },
        ),
      ],
    );

    final header = await const GgufHeaderParser().parseFile(model);
    RuntimeMemoryEstimate memory(int phoneGb) =>
        const RuntimeMemoryEstimator().estimate(
          modelBytes: model.lengthSync(),
          contextSize: contextSize,
          header: header,
          device: _phone(phoneGb),
          cacheTypeK: KvCacheType.q8_0,
          cacheTypeV: KvCacheType.q8_0,
        );
    int? smallest;
    for (final gb in phoneTiersGb) {
      final verdict = memory(gb).verdict;
      if (verdict == MemoryFitVerdict.safe ||
          verdict == MemoryFitVerdict.tight) {
        smallest = gb;
        break;
      }
    }
    speeds.sort();
    firsts.sort();
    return {
      'model': modelId,
      'architecture': header?.architecture,
      'bytes': model.lengthSync(),
      'context': contextSize,
      'certified': checks.every((c) => c.passed || !c.needed),
      'loadMs': load.elapsedMilliseconds,
      'tokensPerSecond': speeds.isEmpty ? 0 : speeds[speeds.length ~/ 2],
      'firstTokenMs': firsts.isEmpty ? 0 : firsts[firsts.length ~/ 2],
      'memoryGb': double.parse(memory(8).totalGb.toStringAsFixed(2)),
      'smallestPhoneGb': smallest,
      'checks': [for (final c in checks) c.toJson()],
    };
  }

  /// A reader can stop a reply, and the next message still gets an answer.
  Future<CheckResult> _stopsOnRequest() async {
    const name = 'Can be stopped and asked again';
    try {
      var seen = 0;
      await for (final _ in service.chatStream(
        _request([_user('Write a long story about the sea.')], maxTokens: 400),
      )) {
        if (++seen == 5) break;
      }
      final next = await _ask([_user('What is the capital of France?')]);
      return CheckResult(
        name,
        seen == 5 && next.text.toLowerCase().contains('paris'),
        next.text.trim(),
      );
    } catch (error) {
      return CheckResult(name, false, 'Error: $error');
    }
  }

  ChatRequest _request(
    List<ChatRequestMessage> messages, {
    String? system,
    int maxTokens = 256,
    bool thinking = false,
    List<ToolSchema> tools = const [],
  }) =>
      ChatRequest(
        modelId: modelId,
        messages: messages,
        systemPrompt: system,
        maxTokens: maxTokens,
        temperature: 0,
        enableThinking: thinking,
        tools: tools,
      );

  Future<_Reply> _ask(
    List<ChatRequestMessage> messages, {
    String? system,
    int maxTokens = 256,
    bool thinking = false,
    List<ToolSchema> tools = const [],
  }) async {
    final text = StringBuffer();
    final thought = StringBuffer();
    final watch = Stopwatch()..start();
    var first = -1;
    await for (final token in service.chatStream(
      _request(
        messages,
        system: system,
        maxTokens: maxTokens,
        thinking: thinking,
        tools: tools,
      ),
    )) {
      if (first < 0) first = watch.elapsedMilliseconds;
      (token.isThinking ? thought : text).write(token.text);
    }
    final metrics = await service.getMetrics();
    final streamed = '$text';
    return _Reply(
      streamed.replaceAll(_reasoning, ''),
      '$thought${_reasoning.firstMatch(streamed)?.group(1) ?? ''}',
      metrics.completionTokens,
      first,
      double.parse(metrics.tokensPerSecond.toStringAsFixed(1)),
    );
  }

  static ChatRequestMessage _user(String text) =>
      ChatRequestMessage(role: 'user', content: text);

  static ChatRequestMessage _assistant(String text) =>
      ChatRequestMessage(role: 'assistant', content: text);

  static DeviceHardwareProfile _phone(int gb) => DeviceHardwareProfile(
        totalRamGB: gb.toDouble(),
        availableRamGB: null,
        cpuArchitecture: 'arm64-v8a',
        cpuCores: 8,
        hasGpuAcceleration: null,
        availableStorageGB: null,
        thermalState: null,
      );
}
