// Measures what query rewriting, HyDE and reranking do to document search,
// with a real chat model and the questions in test/fixtures/rag_eval.
//
//   MODEL_FILE=path/to/model.gguf flutter test tool/certify/rag_quality_test.dart
//
// The setup is the same as for certify_model_test.dart. Search runs in keyword
// mode, so no embedding model is needed. Times are from this computer; a phone
// is slower.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/features/rag/domain/document.dart';
import 'package:pocketllm_lite/features/rag/domain/rag_models.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/document_ingestion_service.dart';
import 'package:pocketllm_lite/services/embedding_service.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/rag_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/vector_store_service.dart';

const _fixtures = 'test/fixtures/rag_eval';

const _variants = <String, RagSearchOptions>{
  'off': RagSearchOptions(),
  'rewrite': RagSearchOptions(queryRewriteEnabled: true),
  'hyde': RagSearchOptions(hydeEnabled: true),
  'rerank': RagSearchOptions(rerankingEnabled: true),
  'rewrite+rerank': RagSearchOptions(
    queryRewriteEnabled: true,
    rerankingEnabled: true,
  ),
};

class _InMemoryStorage extends StorageService {
  final Map<String, dynamic> _values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      _values.containsKey(key) ? _values[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      _values[key] = value;

  @override
  Future<void> deleteSetting(String key) async => _values.remove(key);
}

void main() {
  final path = Platform.environment['MODEL_FILE'] ?? '';

  test(
    'document search with ${p.basename(path)}',
    () async {
      final id = p.basenameWithoutExtension(path);
      final root = Directory.systemTemp.createTempSync('rag_quality');
      final folder = Directory(p.join(root.path, 'models', id))
        ..createSync(recursive: true);
      final target = p.join(folder.path, p.basename(path));
      final linked = Platform.isWindows
          ? Process.runSync('cmd', [
              '/c',
              'mklink',
              '/H',
              target,
              File(path).absolute.path,
            ]).exitCode
          : Process.runSync('ln', [File(path).absolute.path, target]).exitCode;
      if (linked != 0) File(path).copySync(target);

      Hive.init(p.join(root.path, 'hive'));
      final model = LlamaCppInferenceService(
        contextSize: 4096,
        modelsDirectory: () async => folder.parent,
      );
      final tasks = BackgroundTaskService();
      await tasks.init();
      final store = VectorStoreService();
      var calls = 0;
      final rag = RAGService(
        DocumentIngestionService(),
        EmbeddingService.custom(
          resolveService: (_) async => model,
          isModelInstalled: (_) async => false,
        ),
        store,
        _InMemoryStorage(),
        tasks,
        loadChatModel: model.loadModel,
        // As backgroundModelCallProvider in the app.
        textGenerator: ({
          required systemPrompt,
          required userPrompt,
          required modelId,
          int maxTokens = 160,
        }) async {
          calls++;
          final text = StringBuffer();
          await for (final token in model.chatStream(ChatRequest(
            modelId: modelId,
            systemPrompt: systemPrompt,
            messages: [ChatRequestMessage(role: 'user', content: userPrompt)],
            temperature: 0.0,
            topP: 0.9,
            topK: 20,
            maxTokens: maxTokens,
            enableThinking: false,
            isBackground: true,
          ))) {
            if (!token.isThinking) text.write(token.text);
          }
          return text.toString();
        },
      );

      try {
        await rag.configure(mode: RagRetrievalMode.keyword);
        for (final name in ['docs', 'extended_docs']) {
          for (final file
              in Directory('$_fixtures/$name').listSync().whereType<File>()) {
            await rag.ingestDocument(file);
          }
        }
        await store.storeDocument(
          IngestedDocument(
            id: 'distractors',
            title: 'Distractor Notes',
            filename: 'distractors.md',
            totalChunks: 4,
            sizeBytes: 256,
            ingestedAt: DateTime.utc(2026, 1, 1),
            metadata: const {'retrievalMode': 'keyword'},
          ),
          [
            for (final (index, text) in const [
              'How long should freshly oiled walnut wait before placing heavy '
                  'objects on top summary.',
              'When should the outdoor valve be drained before winter freeze '
                  'checklist note.',
              'What happens when the bench toggle trips with a heater running '
                  'summary note.',
              'What relative moisture target keeps the basement gauge dry '
                  'overview note.',
            ].indexed)
              DocumentChunk(
                id: 'distractor-$index',
                documentId: 'distractors',
                index: index,
                content: text,
                metadata: const {'filename': 'distractors.md'},
              ),
          ],
          null,
        );
        await model.loadModel(id);

        final quality = jsonDecode(
          File('$_fixtures/quality_questions.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        final sets = <String, List<dynamic>>{
          'plain': jsonDecode(
            File('$_fixtures/questions.json').readAsStringSync(),
          ) as List<dynamic>,
          'other words': quality['vocabularyMismatch'] as List<dynamic>,
          'distractors': quality['rerankDistractors'] as List<dynamic>,
        };
        for (final MapEntry(key: setName, value: questions) in sets.entries) {
          for (final MapEntry(key: name, value: options) in _variants.entries) {
            var hits = 0;
            var reciprocal = 0.0;
            calls = 0;
            final watch = Stopwatch()..start();
            for (final question in questions.cast<Map<String, dynamic>>()) {
              final found = await rag.retrieveContext(
                question['question'] as String,
                topK: 3,
                chatModelId: id,
                optionsOverride: options,
              );
              final phrase = (question['answerPhrase'] as String).toLowerCase();
              final rank = found.results.indexWhere(
                (result) => result.chunk.content
                    .toLowerCase()
                    .replaceAll(RegExp(r'\s+'), ' ')
                    .contains(phrase),
              );
              if (rank < 0) continue;
              hits++;
              reciprocal += 1 / (rank + 1);
            }
            // ignore: avoid_print
            print('RAG ${jsonEncode({
                  'model': id,
                  'set': setName,
                  'variant': name,
                  'questions': questions.length,
                  'hitAt3': hits,
                  'mrr': double.parse(
                    (reciprocal / questions.length).toStringAsFixed(2),
                  ),
                  'modelCalls': calls,
                  'msPerQuestion':
                      watch.elapsedMilliseconds ~/ questions.length,
                })}');
            if (options != const RagSearchOptions()) {
              expect(calls, greaterThan(0));
            }
          }
        }
      } finally {
        await model.unloadAll();
        await Hive.close();
        try {
          root.deleteSync(recursive: true);
        } on FileSystemException {
          // Windows can hold the model file a moment longer; it is a link.
        }
      }
    },
    skip: path.isEmpty ? 'Set MODEL_FILE to a GGUF file.' : false,
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
