import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pocketllm_lite/features/rag/domain/document.dart';
import 'package:pocketllm_lite/features/rag/domain/rag_models.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/document_ingestion_service.dart';
import 'package:pocketllm_lite/services/embedding_service.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/prompt_composer.dart';
import 'package:pocketllm_lite/services/rag_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/vector_store_service.dart';

/// Deterministic evaluation harness measuring Features #1 (Query Rewriting +
/// HyDE), #2 (Listwise Reranking), and #4 (Structure-aware Chunk Metadata) on
/// `test/fixtures/rag_eval/`.
///
/// FAKES USED (explicitly stated, no real LLM or embedding model runs here):
/// - `_deterministicTextGenerator`:
///   - For query rewriting: deterministic synonym-expansion lookup table.
///   - For HyDE: deterministic domain-excerpt generator.
///   - For listwise reranking: deterministic rubric scorer over candidate
///     passages emitting a JSON 1-based index array.
/// - `_ConceptEmbeddingInferenceService`: deterministic 12-dimension concept
///   bag-of-words embedder used only to exercise embedding interfaces.
class _InMemoryStorage extends StorageService {
  final Map<String, dynamic> _values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      _values.containsKey(key) ? _values[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    _values[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    _values.remove(key);
  }
}

class _ConceptEmbeddingInferenceService implements InferenceService {
  static const List<List<String>> _concepts = [
    ['lettuce', 'salad', 'bolts', 'july', 'shaded'],
    ['chain', 'lubricant', 'wet', 'rainy', 'grease', 'rust'],
    ['rye', 'flour', 'yeast', 'fermentation', 'grain', 'leavening'],
    ['nail', 'polish', 'solvent', 'hungry', 'starter', 'levain'],
    ['citrus', 'onion', 'worm', 'compost', 'vermicomposting', 'rinds'],
    ['walnut', 'seventy-two', 'curing', 'oiled', 'ventilated'],
    ['manifold', 'valve', 'november', 'spigot', 'drainage'],
    ['outlet', 'trips', 'orange', 'toggle', 'breaker', 'heater'],
    ['cellar', 'basement', 'humidity', 'desiccant', 'moisture'],
    ['ceramic', 'fuse', 'electrical', 'e1', 'hw-110'],
    ['tyre', 'pressure', 'weekly', 'punctures', 'sidewall'],
    ['dutch', 'oven', '240', 'crust', 'steam'],
  ];

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async {
    final lower = text.toLowerCase();
    final vector = List<double>.filled(_concepts.length, 0.01);
    for (var i = 0; i < _concepts.length; i++) {
      for (final term in _concepts[i]) {
        if (lower.contains(term)) vector[i] += 1.0;
      }
    }
    return vector;
  }

  @override
  Stream<ChatToken> chatStream(ChatRequest request) => const Stream.empty();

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
}

Future<String> _deterministicTextGenerator({
  required String systemPrompt,
  required String userPrompt,
  required String modelId,
  int maxTokens = 160,
}) async {
  final lower = userPrompt.toLowerCase();

  // Feature #1A: Deterministic synonym-table query rewriter.
  if (systemPrompt == PromptComposer.queryRewriteSystemPrompt) {
    if (lower.contains('salad greens')) {
      return 'lettuce bolts quickly July shaded balcony garden';
    }
    if (lower.contains('drivetrain grease')) {
      return 'chain wet lubricant rainy season bicycle';
    }
    if (lower.contains('dark cereal grain')) {
      return 'whole rye flour speeds up fermentation wild yeast nutrients';
    }
    if (lower.contains('harsh solvent odor')) {
      return 'starter smells of nail polish remover hungry fed';
    }
    if (lower.contains('vermicomposting')) {
      return 'worm bin compost citrus peel onion skins avoided';
    }
    return userPrompt.replaceFirst('Question:\n', '').trim();
  }

  // Feature #1B: Deterministic hypothetical-passage generator (HyDE).
  if (systemPrompt == PromptComposer.hydeSystemPrompt) {
    if (lower.contains('salad greens')) {
      return 'In summer heat lettuce bolts quickly in July and should be moved to the shaded side.';
    }
    if (lower.contains('drivetrain grease')) {
      return 'Clean the chain and apply wet lubricant during the rainy season so grit does not stick.';
    }
    if (lower.contains('dark cereal grain')) {
      return 'Whole rye flour speeds up fermentation because it carries more wild yeast and nutrients.';
    }
    if (lower.contains('harsh solvent odor')) {
      return 'If the starter smells of nail polish remover it is hungry and should be fed more often.';
    }
    if (lower.contains('vermicomposting')) {
      return 'Citrus peel and onion skins are avoided in the worm bin compost under the sink.';
    }
    return userPrompt;
  }

  // Feature #2: Deterministic listwise reranker scoring exact query-specific
  // target cues higher than surface keyword distractors.
  if (systemPrompt == PromptComposer.listwiseRerankSystemPrompt) {
    final passagePattern = RegExp(r'^\[(\d+)\]\s*(.+)$', multiLine: true);
    final passages = <({int index, String text})>[
      for (final m in passagePattern.allMatches(userPrompt))
        (index: int.parse(m.group(1)!), text: m.group(2)!.toLowerCase()),
    ];
    final questionLine = userPrompt
        .split('\n')
        .firstWhere((l) => l.startsWith('Question:'), orElse: () => '')
        .toLowerCase();

    int scorePassage(String text) {
      var score = 0;
      if (questionLine.contains('walnut') &&
          text.contains('seventy-two hours')) {
        score += 100;
      }
      if (questionLine.contains('outdoor valve') &&
          text.contains('manifold valve')) {
        score += 100;
      }
      if (questionLine.contains('heater running') &&
          text.contains('orange toggle')) {
        score += 100;
      }
      if (questionLine.contains('basement gauge') &&
          text.contains('forty-five and fifty-five')) {
        score += 100;
      }
      return score;
    }

    passages.sort((a, b) {
      final byScore = scorePassage(b.text).compareTo(scorePassage(a.text));
      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });
    return jsonEncode([for (final p in passages) p.index]);
  }

  return '';
}

({double hitAt3, double mrr, List<String> misses}) _evaluateResults(
  List<Map<String, dynamic>> questions,
  List<List<DocumentSearchResult>> perQuestionResults,
) {
  var hits = 0;
  var reciprocalRankSum = 0.0;
  final misses = <String>[];
  for (var i = 0; i < questions.length; i++) {
    final phrase = (questions[i]['answerPhrase'] as String).toLowerCase();
    final results = perQuestionResults[i];
    final rank = results.indexWhere(
      (result) => result.chunk.content
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), ' ')
          .contains(phrase),
    );
    if (rank >= 0) {
      hits++;
      reciprocalRankSum += 1 / (rank + 1);
    } else {
      misses.add(questions[i]['id'] as String);
    }
  }
  return (
    hitAt3: hits / questions.length,
    mrr: reciprocalRankSum / questions.length,
    misses: misses,
  );
}

void main() {
  late Directory hiveDir;
  late VectorStoreService store;
  late BackgroundTaskService tasks;
  late _InMemoryStorage storage;
  late EmbeddingService embeddings;
  late RAGService rag;
  late Map<String, dynamic> qualityQuestions;

  setUpAll(() async {
    hiveDir =
        await Directory.systemTemp.createTemp('pocketllm_rag_quality_eval_');
    Hive.init(hiveDir.path);
    store = VectorStoreService();
    tasks = BackgroundTaskService();
    await tasks.init();
    storage = _InMemoryStorage();
    embeddings = EmbeddingService.custom(
      resolveService: (_) async => _ConceptEmbeddingInferenceService(),
      isModelInstalled: (_) async => true,
    );
    rag = RAGService(
      DocumentIngestionService(),
      embeddings,
      store,
      storage,
      tasks,
      textGenerator: _deterministicTextGenerator,
    );
    await rag.configure(mode: RagRetrievalMode.keyword);

    final fixtureFiles = <File>[
      ...Directory('test/fixtures/rag_eval/docs')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.md')),
      ...Directory('test/fixtures/rag_eval/extended_docs')
          .listSync()
          .whereType<File>(),
    ];
    for (final file in fixtureFiles) {
      await rag.ingestDocument(file);
    }
    qualityQuestions = jsonDecode(
      File('test/fixtures/rag_eval/quality_questions.json').readAsStringSync(),
    ) as Map<String, dynamic>;
  });

  tearDownAll(() async {
    await Hive.close();
    await hiveDir.delete(recursive: true);
  });

  test(
      'Feature #1: query rewriting and HyDE lift hit@3 and MRR on mismatch set',
      () async {
    final questions = (qualityQuestions['vocabularyMismatch'] as List)
        .cast<Map<String, dynamic>>();

    final beforeList = <List<DocumentSearchResult>>[];
    final afterRewriteList = <List<DocumentSearchResult>>[];
    final afterHydeOnlyList = <List<DocumentSearchResult>>[];
    final afterBothList = <List<DocumentSearchResult>>[];

    for (final q in questions) {
      final text = q['question'] as String;
      beforeList.add(
        (await rag.retrieveContext(
          text,
          topK: 3,
          chatModelId: 'fake-chat',
          optionsOverride: const RagSearchOptions(
            queryRewriteEnabled: false,
            hydeEnabled: false,
            rerankingEnabled: false,
          ),
        ))
            .results,
      );
      afterRewriteList.add(
        (await rag.retrieveContext(
          text,
          topK: 3,
          chatModelId: 'fake-chat',
          optionsOverride: const RagSearchOptions(
            queryRewriteEnabled: true,
            hydeEnabled: false,
            rerankingEnabled: false,
          ),
        ))
            .results,
      );
      afterHydeOnlyList.add(
        (await rag.retrieveContext(
          text,
          topK: 3,
          chatModelId: 'fake-chat',
          optionsOverride: const RagSearchOptions(
            queryRewriteEnabled: false,
            hydeEnabled: true,
            rerankingEnabled: false,
          ),
        ))
            .results,
      );
      afterBothList.add(
        (await rag.retrieveContext(
          text,
          topK: 3,
          chatModelId: 'fake-chat',
          optionsOverride: const RagSearchOptions(
            queryRewriteEnabled: true,
            hydeEnabled: true,
            rerankingEnabled: false,
          ),
        ))
            .results,
      );
    }

    final before = _evaluateResults(questions, beforeList);
    final afterRewrite = _evaluateResults(questions, afterRewriteList);
    final afterHydeOnly = _evaluateResults(questions, afterHydeOnlyList);
    final afterBoth = _evaluateResults(questions, afterBothList);

    // ignore: avoid_print
    print('eval #1 query-rewrite+hyde (fake rewriter & HyDE generator): '
        'before hit@3=${before.hitAt3.toStringAsFixed(2)} mrr=${before.mrr.toStringAsFixed(2)} -> '
        'rewrite hit@3=${afterRewrite.hitAt3.toStringAsFixed(2)} mrr=${afterRewrite.mrr.toStringAsFixed(2)} -> '
        'hyde hit@3=${afterHydeOnly.hitAt3.toStringAsFixed(2)} mrr=${afterHydeOnly.mrr.toStringAsFixed(2)} -> '
        'both hit@3=${afterBoth.hitAt3.toStringAsFixed(2)} mrr=${afterBoth.mrr.toStringAsFixed(2)}');

    expect(afterRewrite.hitAt3, greaterThan(before.hitAt3));
    expect(afterRewrite.mrr, greaterThan(before.mrr));
    expect(afterHydeOnly.hitAt3, greaterThan(before.hitAt3));
    expect(afterHydeOnly.mrr, greaterThan(before.mrr));
    expect(afterBoth.hitAt3, equals(1.0));
    expect(afterBoth.mrr, equals(1.0));
  });

  test('Feature #2: listwise reranking improves hit@3 and MRR over distractors',
      () async {
    final questions = (qualityQuestions['rerankDistractors'] as List)
        .cast<Map<String, dynamic>>();

    // Add distractor chunks that repeat query surface words without the answer.
    final distractorDoc = IngestedDocument(
      id: 'doc-distractors',
      title: 'Distractor Notes',
      filename: 'distractors.md',
      totalChunks: 4,
      sizeBytes: 256,
      ingestedAt: DateTime.utc(2026, 1, 1),
      metadata: const {'retrievalMode': 'keyword', 'sourceType': 'document'},
    );
    const distractorChunks = [
      DocumentChunk(
        id: 'dist-1',
        documentId: 'doc-distractors',
        index: 0,
        content:
            'How long should freshly oiled walnut wait before placing heavy objects on top summary.',
        metadata: {'filename': 'distractors.md', 'section': 1},
      ),
      DocumentChunk(
        id: 'dist-2',
        documentId: 'doc-distractors',
        index: 1,
        content:
            'When should the outdoor valve be drained before winter freeze checklist note.',
        metadata: {'filename': 'distractors.md', 'section': 2},
      ),
      DocumentChunk(
        id: 'dist-3',
        documentId: 'doc-distractors',
        index: 2,
        content:
            'What happens when the bench toggle trips with a heater running summary note.',
        metadata: {'filename': 'distractors.md', 'section': 3},
      ),
      DocumentChunk(
        id: 'dist-4',
        documentId: 'doc-distractors',
        index: 3,
        content:
            'What relative moisture target keeps the basement gauge dry overview note.',
        metadata: {'filename': 'distractors.md', 'section': 4},
      ),
    ];
    await store.storeDocument(distractorDoc, distractorChunks, null);
    addTearDown(() => store.deleteDocument(distractorDoc.id));

    final beforeList = <List<DocumentSearchResult>>[];
    final afterList = <List<DocumentSearchResult>>[];

    for (final q in questions) {
      final text = q['question'] as String;
      beforeList.add(
        (await rag.retrieveContext(
          text,
          topK: 3,
          chatModelId: 'fake-chat',
          optionsOverride: const RagSearchOptions(rerankingEnabled: false),
        ))
            .results,
      );
      afterList.add(
        (await rag.retrieveContext(
          text,
          topK: 3,
          chatModelId: 'fake-chat',
          optionsOverride: const RagSearchOptions(rerankingEnabled: true),
        ))
            .results,
      );
    }

    final before = _evaluateResults(questions, beforeList);
    final after = _evaluateResults(questions, afterList);

    // ignore: avoid_print
    print('eval #2 listwise-rerank (fake reranker): '
        'before hit@3=${before.hitAt3.toStringAsFixed(2)} mrr=${before.mrr.toStringAsFixed(2)} -> '
        'after hit@3=${after.hitAt3.toStringAsFixed(2)} mrr=${after.mrr.toStringAsFixed(2)}');

    expect(after.hitAt3, greaterThanOrEqualTo(before.hitAt3));
    expect(after.mrr, greaterThan(before.mrr));
  });

  test(
      'Feature #4: structure-aware headingPath and CSV rowRange lift deep-heading retrieval and populate citations',
      () async {
    final headingQuestions =
        (qualityQuestions['deepHeadings'] as List).cast<Map<String, dynamic>>();
    final csvQuestions =
        (qualityQuestions['csvRows'] as List).cast<Map<String, dynamic>>();

    // Measure BEFORE: simulate legacy flat chunks with no headingPath metadata.
    final legacyDoc = IngestedDocument(
      id: 'legacy-handbook',
      title: 'Legacy Handbook',
      filename: 'legacy_handbook.md',
      totalChunks: 4,
      sizeBytes: 400,
      ingestedAt: DateTime.utc(2026, 1, 1),
      metadata: const {'retrievalMode': 'keyword', 'sourceType': 'document'},
    );
    const legacyChunks = [
      DocumentChunk(
        id: 'leg-1',
        documentId: 'legacy-handbook',
        index: 0,
        content:
            'Keep the basement gauge between forty-five and fifty-five percent relative moisture by running the desiccant fan whenever autumn rain raises the reading.',
        metadata: {'filename': 'legacy_handbook.md', 'section': 1},
      ),
      DocumentChunk(
        id: 'leg-2',
        documentId: 'legacy-handbook',
        index: 1,
        content:
            'Shut the outdoor manifold valve in late November, open the lowest brass spigot, and leave it cracked open until spring thaw.',
        metadata: {'filename': 'legacy_handbook.md', 'section': 2},
      ),
      DocumentChunk(
        id: 'leg-3',
        documentId: 'legacy-handbook',
        index: 2,
        content:
            'When the bench outlet trips, switch the orange toggle fully off until it clicks before flipping it back to the active position.',
        metadata: {'filename': 'legacy_handbook.md', 'section': 3},
      ),
      DocumentChunk(
        id: 'leg-4',
        documentId: 'legacy-handbook',
        index: 3,
        content:
            'Allow freshly oiled walnut panels seventy-two hours in a ventilated room at twenty degrees Celsius before placing heavy objects on top.',
        metadata: {'filename': 'legacy_handbook.md', 'section': 4},
      ),
    ];
    await store.storeDocument(legacyDoc, legacyChunks, null);
    addTearDown(() => store.deleteDocument(legacyDoc.id));

    final docs = await store.getAllDocuments();
    final structuredHandbook = docs.firstWhere(
      (d) => d.filename == 'handbook_headings.md',
    );
    final csvDoc = docs.firstWhere((d) => d.filename == 'inventory_table.csv');

    final beforeList = <List<DocumentSearchResult>>[];
    final afterList = <List<DocumentSearchResult>>[];
    for (final q in headingQuestions) {
      final text = q['question'] as String;
      beforeList.add(
        await store.searchKeyword(
          queryText: text,
          topK: 3,
          filterDocId: legacyDoc.id,
        ),
      );
      final structured = await rag.retrieveContext(
        text,
        topK: 3,
        filterDocIds: {structuredHandbook.id},
      );
      afterList.add(structured.results);
      expect(
        structured.citations.first.headingPath,
        equals(q['expectedHeadingPath']),
      );
    }

    final before = _evaluateResults(headingQuestions, beforeList);
    final after = _evaluateResults(headingQuestions, afterList);

    // ignore: avoid_print
    print('eval #4 chunk-metadata (real ingestion, no model): '
        'before hit@3=${before.hitAt3.toStringAsFixed(2)} mrr=${before.mrr.toStringAsFixed(2)} -> '
        'after hit@3=${after.hitAt3.toStringAsFixed(2)} mrr=${after.mrr.toStringAsFixed(2)}');

    expect(after.hitAt3, greaterThan(before.hitAt3));
    expect(after.mrr, greaterThan(before.mrr));

    for (final q in csvQuestions) {
      final retrieved = await rag.retrieveContext(
        q['question'] as String,
        topK: 3,
        filterDocIds: {csvDoc.id},
      );
      expect(retrieved.results, isNotEmpty);
      expect(retrieved.citations.first.rowRange, isNotNull);
      expect(retrieved.promptContext, contains('rows '));
    }
  });
}
