import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/services/chat_diagnostics.dart';
import 'package:pocketllm_lite/services/chat_template_presets.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

void main() {
  group('ChatTemplatePreset definitions', () {
    test('ships all eight named presets with expected Jinja tokens', () {
      expect(ChatTemplatePreset.values, hasLength(8));
      expect(ChatTemplatePreset.fromFile.jinjaTemplate, isNull);
      expect(ChatTemplatePreset.fromFile.isOverride, isFalse);

      expect(ChatTemplatePreset.chatml.jinjaTemplate, contains('<|im_start|>'));
      expect(ChatTemplatePreset.chatml.jinjaTemplate, contains('<|im_end|>'));
      expect(
        ChatTemplatePreset.chatml.jinjaTemplate,
        contains('add_generation_prompt'),
      );

      expect(
        ChatTemplatePreset.llama3.jinjaTemplate,
        contains('<|begin_of_text|>'),
      );
      expect(
        ChatTemplatePreset.llama3.jinjaTemplate,
        contains('<|start_header_id|>'),
      );
      expect(ChatTemplatePreset.llama3.jinjaTemplate, contains('<|eot_id|>'));

      expect(ChatTemplatePreset.mistral.jinjaTemplate, contains('[INST]'));
      expect(ChatTemplatePreset.mistral.jinjaTemplate, contains('[/INST]'));

      expect(
        ChatTemplatePreset.gemma.jinjaTemplate,
        contains('<start_of_turn>'),
      );
      expect(
        ChatTemplatePreset.gemma.jinjaTemplate,
        contains('<end_of_turn>'),
      );

      expect(ChatTemplatePreset.phi.jinjaTemplate, contains('<|end|>'));
      expect(
        ChatTemplatePreset.phi.jinjaTemplate,
        contains('<|assistant|>'),
      );

      expect(
        ChatTemplatePreset.alpaca.jinjaTemplate,
        contains('### Instruction:'),
      );
      expect(
        ChatTemplatePreset.alpaca.jinjaTemplate,
        contains('### Response:'),
      );

      final plain = ChatTemplatePreset.plain.jinjaTemplate!;
      expect(plain, contains("message['content']"));
      expect(plain, isNot(contains('<|im_start|>')));
      expect(plain, isNot(contains('[INST]')));
      expect(plain, isNot(contains('### Instruction')));
    });

    test('disables native tools only for Alpaca and Plain completion', () {
      for (final preset in ChatTemplatePreset.values) {
        final expected = preset == ChatTemplatePreset.alpaca ||
            preset == ChatTemplatePreset.plain;
        expect(preset.disablesNativeTools, expected);
      }
    });
  });

  group('LlamaCppInferenceService chat template reload & tool gating', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('llama_template_test_');
      File(p.join(root.path, 'qwen.gguf'))
        ..createSync(recursive: true)
        ..writeAsBytesSync([...'GGUF'.codeUnits, ...List.filled(16, 1)]);
    });

    tearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });

    test('passes template on load, reuses if unchanged, reloads on change',
        () async {
      var activePreset = ChatTemplatePreset.fromFile;
      final loadedTemplates = <String?>[];
      final engines = <_FakeTemplateEngine>[];

      final service = LlamaCppInferenceService(
        contextSize: 2048,
        modelsDirectory: () async => root,
        chatTemplateResolver: (_) => activePreset,
        templatedLoader: (path, ctx, proj,
            {cacheTypeK = KvCacheType.f16,
            cacheTypeV = KvCacheType.f16,
            computeDevice = ComputeDevice.auto,
            isLiteRtLm = false,
            chatTemplate}) async {
          loadedTemplates.add(chatTemplate);
          final engine = _FakeTemplateEngine();
          engines.add(engine);
          return engine;
        },
      );

      await service.loadModel('qwen');
      await service.loadModel('qwen');
      expect(loadedTemplates, [null]);
      expect(service.isLoadedAndCurrent('qwen'), isTrue);

      activePreset = ChatTemplatePreset.chatml;
      expect(service.isLoadedAndCurrent('qwen'), isFalse);

      await service.loadModel('qwen');
      expect(loadedTemplates, [null, ChatTemplatePreset.chatml.jinjaTemplate]);
      expect(engines.first.disposed, isTrue);
      expect(service.isLoadedAndCurrent('qwen'), isTrue);
    });

    test('turns native tool schemas off for Plain completion and Alpaca',
        () async {
      var activePreset = ChatTemplatePreset.plain;
      late _FakeTemplateEngine engine;
      final service = LlamaCppInferenceService(
        contextSize: 2048,
        modelsDirectory: () async => root,
        chatTemplateResolver: (_) => activePreset,
        templatedLoader: (path, ctx, proj,
            {cacheTypeK = KvCacheType.f16,
            cacheTypeV = KvCacheType.f16,
            computeDevice = ComputeDevice.auto,
            isLiteRtLm = false,
            chatTemplate}) async {
          engine = _FakeTemplateEngine();
          return engine;
        },
      );

      const tools = [
        ToolSchema(
          name: 'calculator',
          description: 'Compute math',
          parameters: {
            'type': 'object',
            'properties': {
              'expression': {'type': 'string'},
            },
          },
        ),
      ];

      await service
          .chatStream(
            const ChatRequest(
              modelId: 'qwen',
              messages: [ChatRequestMessage(role: 'user', content: '2+2')],
              tools: tools,
            ),
          )
          .drain<void>();
      expect(engine.lastTools, isNull);

      activePreset = ChatTemplatePreset.chatml;
      await service
          .chatStream(
            const ChatRequest(
              modelId: 'qwen',
              messages: [ChatRequestMessage(role: 'user', content: '2+2')],
              tools: tools,
            ),
          )
          .drain<void>();
      expect(engine.lastTools, isNotNull);
      expect(engine.lastTools, hasLength(1));
    });
  });

  group('Diagnostics & backup for chat template', () {
    test('diagnostics records only short preset id and rejects raw Jinja', () {
      final valid = ChatDiagnosticEntry(
        timestampUtc: DateTime.utc(2026, 12, 22),
        appVersion: '1.0.69',
        modelName: 'qwen',
        backend: 'llama.cpp',
        promptTokens: 10,
        completionTokens: 5,
        totalTimeMs: 100,
        outcome: ChatDiagnosticOutcome.completed,
        historyMessageCount: 1,
        chatTemplate: 'llama3',
      );
      expect(valid.chatTemplate, 'llama3');
      final roundTrip = ChatDiagnosticEntry.tryFromJson(valid.toJson())!;
      expect(roundTrip.chatTemplate, 'llama3');
      expect(
        ChatDiagnosticsReport.toMarkdown([roundTrip]),
        contains('**Chat template:** llama3'),
      );

      final rawJinja = ChatDiagnosticEntry(
        timestampUtc: DateTime.utc(2026, 12, 22),
        appVersion: '1.0.69',
        modelName: 'qwen',
        backend: 'llama.cpp',
        promptTokens: 10,
        completionTokens: 5,
        totalTimeMs: 100,
        outcome: ChatDiagnosticOutcome.completed,
        historyMessageCount: 1,
        chatTemplate: chatMlJinjaTemplate,
      );
      expect(rawJinja.chatTemplate, isNull);
    });

    test('model chat template is backed up and restored with model settings',
        () async {
      final dir = await Directory.systemTemp.createTemp('blorple_tpl_backup_');
      try {
        final storage = StorageService();
        await storage.init(testPath: dir.path);
        const key = '${AppConstants.modelSettingsPrefixKey}qwen3';
        await storage.saveSetting(key, {
          'systemPrompt': 'Hi',
          'temperature': 0.7,
          'chatTemplate': ChatTemplatePreset.mistral.id,
        });

        final backup = storage.exportBackupData();
        await storage.deleteSetting(key);
        expect(ChatTemplatePreset.readForModel(storage, 'qwen3'),
            ChatTemplatePreset.fromFile);

        await storage.restoreBackupDataAtomically(backup);
        expect(
          ChatTemplatePreset.readForModel(storage, 'qwen3'),
          ChatTemplatePreset.mistral,
        );
      } finally {
        await Hive.close();
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    });
  });
}

class _FakeTemplateEngine implements LlamaEngine {
  bool disposed = false;
  List<ToolDefinition>? lastTools;

  @override
  Future<int> getTokenCount(String text) async => (text.length / 4).ceil();

  @override
  Stream<LlamaCompletionChunk> create(
    List<LlamaChatMessage> messages, {
    GenerationParams? params,
    List<ToolDefinition>? tools,
    ToolChoice? toolChoice,
    bool parallelToolCalls = false,
    bool enableThinking = true,
    Map<String, dynamic>? responseFormat,
    String? sourceLangCode,
    String? targetLangCode,
    Map<String, dynamic>? chatTemplateKwargs,
    DateTime? templateNow,
  }) async* {
    lastTools = tools;
    yield LlamaCompletionChunk(
      id: 'tpl-1',
      object: 'chat.completion.chunk',
      created: 0,
      model: 'fake',
      choices: [
        LlamaCompletionChunkChoice(
          index: 0,
          delta: LlamaCompletionChunkDelta(content: 'ok'),
          finishReason: 'stop',
        ),
      ],
    );
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Unexpected call: ${invocation.memberName}');
}
