import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:llamadart/llamadart.dart' hide ChatSession;
import 'package:pocketllm_lite/features/chat/domain/models/chat_message.dart';
import 'package:pocketllm_lite/features/chat/domain/models/chat_session.dart';
import 'package:pocketllm_lite/features/chat/domain/models/sampler_settings.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/ollama_inference_service.dart';
import 'package:pocketllm_lite/services/ollama_service.dart';
import 'package:pocketllm_lite/services/openai_compatible_inference_service.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

void main() {
  group('supportedSamplerSettings backend map', () {
    test('llama.cpp supports all except frequencyPenalty', () {
      final supported = supportedSamplerSettings(SamplerBackend.llamaCpp);
      expect(
        supported,
        {
          SamplerSettingKey.temperature,
          SamplerSettingKey.minP,
          SamplerSettingKey.topP,
          SamplerSettingKey.topK,
          SamplerSettingKey.repeatPenalty,
          SamplerSettingKey.presencePenalty,
          SamplerSettingKey.seed,
          SamplerSettingKey.maxTokens,
        },
      );
      expect(supported.contains(SamplerSettingKey.frequencyPenalty), isFalse);
    });

    test('LiteRT-LM supports temperature, topK, topP, seed only', () {
      expect(
        supportedSamplerSettings(SamplerBackend.liteRtLm),
        {
          SamplerSettingKey.temperature,
          SamplerSettingKey.topK,
          SamplerSettingKey.topP,
          SamplerSettingKey.seed,
        },
      );
    });

    test('Cactus supports temperature, topK, topP, maxTokens only', () {
      expect(
        supportedSamplerSettings(SamplerBackend.cactus),
        {
          SamplerSettingKey.temperature,
          SamplerSettingKey.topK,
          SamplerSettingKey.topP,
          SamplerSettingKey.maxTokens,
        },
      );
    });

    test('Ollama supports all nine settings', () {
      expect(
        supportedSamplerSettings(SamplerBackend.ollama),
        SamplerSettingKey.values.toSet(),
      );
    });

    test(
        'OpenAI-compatible supports temperature, topP, penalties, seed, maxTokens',
        () {
      expect(
        supportedSamplerSettings(SamplerBackend.openAiCompatible),
        {
          SamplerSettingKey.temperature,
          SamplerSettingKey.topP,
          SamplerSettingKey.presencePenalty,
          SamplerSettingKey.frequencyPenalty,
          SamplerSettingKey.seed,
          SamplerSettingKey.maxTokens,
        },
      );
    });

    test('ChatGPT sign-in and coding agents expose no sampler settings', () {
      expect(supportedSamplerSettings(SamplerBackend.chatGptPlan), isEmpty);
      expect(supportedSamplerSettings(SamplerBackend.agent), isEmpty);
    });
  });

  group('SamplerSettings precedence & value semantics', () {
    test('resolves chat > persona > model > default', () {
      final resolved = SamplerSettings.resolve(
        chat: const SamplerSettings(temperature: 1.1, seed: 7),
        persona: const SamplerSettings(temperature: 0.4, topP: 0.8),
        model: const SamplerSettings(
          temperature: 0.2,
          topP: 0.7,
          topK: 20,
          minP: 0.1,
        ),
      );
      expect(resolved.temperature, 1.1);
      expect(resolved.seed, 7);
      expect(resolved.topP, 0.8);
      expect(resolved.topK, 20);
      expect(resolved.minP, 0.1);
      expect(resolved.repeatPenalty, SamplerSettings.defaultRepeatPenalty);
      expect(resolved.presencePenalty, SamplerSettings.defaultPresencePenalty);
      expect(resolved.maxTokens, SamplerSettings.defaultMaxTokens);
    });

    test('copyWith clears nullable fields explicitly', () {
      const s = SamplerSettings(temperature: 0.9, seed: 42);
      final cleared = s.copyWith(seed: null);
      expect(cleared.temperature, 0.9);
      expect(cleared.seed, isNull);
    });
  });

  group('Backend parameter forwarding', () {
    test(
        'llama.cpp GGUF applies sampler fields while LiteRT-LM ignores unsupported ones',
        () {
      const defaults = GenerationParams();
      const sampler = SamplerSettings(
        temperature: 1.2,
        topP: 0.85,
        topK: 32,
        minP: 0.12,
        repeatPenalty: 1.25,
        presencePenalty: 0.4,
        frequencyPenalty: 0.9,
        seed: 12345,
        maxTokens: 1024,
      );

      final gguf = LlamaCppInferenceService.buildChatGenerationParams(
        maxTokens: 1024,
        temperature: 0.7,
        topK: 40,
        topP: 0.9,
        isLiteRtLm: false,
        sampler: sampler,
      );
      expect(gguf.temp, 1.2);
      expect(gguf.topP, 0.85);
      expect(gguf.topK, 32);
      expect(gguf.minP, 0.12);
      expect(gguf.penalty, 1.25);
      expect(gguf.presencePenalty, 0.4);
      expect(gguf.seed, 12345);
      expect(gguf.maxTokens, 1024);

      final liteRt = LlamaCppInferenceService.buildChatGenerationParams(
        maxTokens: 512,
        temperature: 0.7,
        topK: 40,
        topP: 0.9,
        isLiteRtLm: true,
        sampler: sampler,
      );
      expect(liteRt.temp, 1.2);
      expect(liteRt.topP, 0.85);
      expect(liteRt.topK, 32);
      expect(liteRt.seed, 12345);
      expect(liteRt.minP, defaults.minP);
      expect(liteRt.penalty, defaults.penalty);
      expect(liteRt.presencePenalty, defaults.presencePenalty);
    });

    test('Ollama forwards all supported sampler options', () async {
      Map<String, dynamic>? sentBody;
      final client = MockClient((request) async {
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          '${jsonEncode({
                'message': {'content': 'hi'},
                'done': false,
              })}\n'
          '${jsonEncode({'done': true, 'eval_count': 1})}\n',
          200,
        );
      });
      final ollama = OllamaInferenceService(
        OllamaService(baseUrl: 'http://127.0.0.1:11434', client: client),
        savedContextLength: () => 4096,
      );

      final out = await ollama
          .chatStream(
            const ChatRequest(
              modelId: 'llama3',
              messages: [ChatRequestMessage(role: 'user', content: 'hi')],
              sampler: SamplerSettings(
                temperature: 0.6,
                topP: 0.88,
                topK: 30,
                minP: 0.08,
                repeatPenalty: 1.15,
                presencePenalty: 0.3,
                frequencyPenalty: 0.2,
                seed: 99,
                maxTokens: 768,
              ),
            ),
          )
          .map((t) => t.text)
          .join();

      expect(out, 'hi');
      final options = sentBody!['options'] as Map<String, dynamic>;
      expect(options['temperature'], 0.6);
      expect(options['top_p'], 0.88);
      expect(options['top_k'], 30);
      expect(options['min_p'], 0.08);
      expect(options['repeat_penalty'], 1.15);
      expect(options['presence_penalty'], 0.3);
      expect(options['frequency_penalty'], 0.2);
      expect(options['seed'], 99);
      expect(options['num_predict'], 768);
      expect(options['num_ctx'], 4096);
    });

    test('OpenAI-compatible sends sampler fields only when explicitly set',
        () async {
      final sentBodies = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        sentBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'ok'}
              }
            ],
          }),
          200,
        );
      });
      final service = OpenAiCompatibleInferenceService(
        const RemoteProviderConfig(
          id: 'p1',
          name: 'Server',
          baseUrl: 'http://127.0.0.1:1234',
          modelId: 'gpt-x',
          streaming: false,
        ),
        network: NetworkGateway(client: client),
      );

      // A chat where nothing was set sends no sampling values.
      await service
          .chatStream(
            const ChatRequest(
              modelId: 'remote::p1::gpt-x',
              messages: [ChatRequestMessage(role: 'user', content: 'hi')],
              sampler: SamplerSettings.empty,
            ),
          )
          .drain<void>();

      final unsetBody = sentBodies.first;
      for (final key in const [
        'temperature',
        'top_p',
        'presence_penalty',
        'frequency_penalty',
        'seed',
      ]) {
        expect(unsetBody.containsKey(key), isFalse);
      }
      expect(unsetBody['max_tokens'], 512);

      // A background step has no sampler and keeps its own values.
      await service
          .chatStream(
            const ChatRequest(
              modelId: 'remote::p1::gpt-x',
              messages: [ChatRequestMessage(role: 'user', content: 'hi')],
              temperature: 0,
              maxTokens: 96,
            ),
          )
          .drain<void>();
      expect(sentBodies.last['temperature'], 0);
      expect(sentBodies.last['max_tokens'], 96);

      // Only temperature and seed set: send only those two.
      await service
          .chatStream(
            const ChatRequest(
              modelId: 'remote::p1::gpt-x',
              messages: [ChatRequestMessage(role: 'user', content: 'hi')],
              sampler: SamplerSettings(
                temperature: 0.4,
                seed: 7,
                minP: 0.1,
                topK: 20,
                repeatPenalty: 1.2,
              ),
            ),
          )
          .drain<void>();

      final partialBody = sentBodies.last;
      expect(partialBody['temperature'], 0.4);
      expect(partialBody['seed'], 7);
      expect(partialBody.containsKey('top_p'), isFalse);
      expect(partialBody.containsKey('presence_penalty'), isFalse);
      expect(partialBody.containsKey('frequency_penalty'), isFalse);
      expect(partialBody.containsKey('min_p'), isFalse);
      expect(partialBody.containsKey('top_k'), isFalse);
    });
  });

  group('ChatSession persistence & backup round-trip', () {
    test('persists extended sampler fields through Hive and backup/restore',
        () async {
      final dir =
          await Directory.systemTemp.createTemp('blorple_sampler_store_');
      try {
        final storage = StorageService();
        await storage.init(testPath: dir.path);

        final session = ChatSession(
          id: 'chat-sampler-1',
          title: 'Sampler test',
          model: 'qwen3',
          messages: [
            ChatMessage(
              role: 'user',
              content: 'hello',
              timestamp: DateTime.utc(2026, 12, 22),
            ),
          ],
          createdAt: DateTime.utc(2026, 12, 22),
          temperature: 0.85,
          topP: 0.92,
          topK: 50,
          minP: 0.08,
          repeatPenalty: 1.18,
          presencePenalty: 0.25,
          frequencyPenalty: 0.15,
          seed: 4242,
          maxTokens: 1536,
          lorebookOverrides: const {'lb_1': true, 'lb_2': false},
        );

        await storage.saveChatSession(session, log: false);
        final reloaded = storage.getChatSession('chat-sampler-1')!;
        expect(reloaded.samplerSettings, session.samplerSettings);
        expect(reloaded.lorebookOverrides, {'lb_1': true, 'lb_2': false});

        final backup = storage.exportBackupData();
        await storage.clearAllChats();
        expect(storage.getChatSession('chat-sampler-1'), isNull);

        await storage.restoreBackupDataAtomically(backup);
        final restored = storage.getChatSession('chat-sampler-1')!;
        expect(restored.samplerSettings, session.samplerSettings);
        expect(restored.lorebookOverrides, {'lb_1': true, 'lb_2': false});
      } finally {
        await Hive.close();
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    });
  });
}
