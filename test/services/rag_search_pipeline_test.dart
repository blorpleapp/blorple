import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pocketllm_lite/core/domain/background_task.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/features/rag/domain/document.dart';
import 'package:pocketllm_lite/features/rag/domain/rag_models.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/backup_migration_service.dart';
import 'package:pocketllm_lite/services/document_ingestion_service.dart';
import 'package:pocketllm_lite/services/embedding_service.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/local_memory_service.dart';
import 'package:pocketllm_lite/services/prompt_composer.dart';
import 'package:pocketllm_lite/services/rag_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/vector_store_service.dart';

class _MemoryStorage extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values.containsKey(key) ? values[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    values[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    values.remove(key);
  }
}

class _FakeBatchInferenceService
    implements InferenceService, BatchEmbeddingSupport {
  int batchCalls = 0;
  int singleCalls = 0;
  bool failBatch = false;
  Future<void> Function(int callIndex)? onSingleCall;

  List<double> _vec(String text, String modelId) => [
        text.length.toDouble() + 1,
        text.toLowerCase().contains('refund') ? 1.0 : 0.1,
        text.toLowerCase().contains('memory') ? 1.0 : 0.1,
        ...List.filled(embeddingModelById(modelId)!.dimension! - 3, 0.0),
      ];

  @override
  Future<List<List<double>>> generateEmbeddingsBatch(
    List<String> texts,
    String modelId,
  ) async {
    batchCalls++;
    if (failBatch) {
      throw const InferenceError('Batch endpoint unsupported');
    }
    return [for (final t in texts) _vec(t, modelId)];
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async {
    singleCalls++;
    await onSingleCall?.call(singleCalls);
    return _vec(text, modelId);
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

void main() {
  late Directory tempDir;
  late VectorStoreService vectorStore;
  late BackgroundTaskService tasks;
  late _MemoryStorage storage;
  late LocalMemoryService memoryService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('pocketllm_rag_pipeline_');
    Hive.init(tempDir.path);
    vectorStore = VectorStoreService();
    await vectorStore.init();
    tasks = BackgroundTaskService();
    await tasks.init();
    storage = _MemoryStorage();
    memoryService = LocalMemoryService();
    await memoryService.init(storage);
  });

  tearDown(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('defaults keep rewrite, HyDE, and reranking OFF with zero LLM calls',
      () async {
    var llmCalls = 0;
    final fakeInference = _FakeBatchInferenceService();
    final embeddings = EmbeddingService.custom(
      resolveService: (_) async => fakeInference,
      isModelInstalled: (_) async => false,
    );
    final rag = RAGService(
      DocumentIngestionService(),
      embeddings,
      vectorStore,
      storage,
      tasks,
      textGenerator: ({
        required String systemPrompt,
        required String userPrompt,
        required String modelId,
        int maxTokens = 160,
      }) async {
        llmCalls++;
        return 'should not be called';
      },
    );

    expect(rag.searchOptions.queryRewriteEnabled, isFalse);
    expect(rag.searchOptions.hydeEnabled, isFalse);
    expect(rag.searchOptions.rerankingEnabled, isFalse);

    final file = File('${tempDir.path}/policy.txt');
    await file.writeAsString(
      'Our refund terms allow full reimbursement within thirty days.',
    );
    await rag.ingestDocument(file);

    final result = await rag.retrieveContext(
      'refund terms',
      chatModelId: 'loaded-chat-model',
    );
    expect(llmCalls, equals(0));
    expect(result.results, hasLength(1));
    expect(result.rewrittenQuery, isNull);
    expect(result.hydePassage, isNull);
    expect(result.reranked, isFalse);
  });

  test('a question that names a page gets that page', () async {
    for (final question in [
      'What does page 2 say?',
      '¿Qué dice la página 2?',
      'पृष्ठ 2 में क्या है?',
      '第2页说了什么？',
      '2ページには何がありますか',
      '2페이지 내용은?',
    ]) {
      expect(RAGService.namedPage(question), 2, reason: question);
    }
    expect(RAGService.namedPage('How many pages are there?'), isNull);

    final rag = RAGService(
      DocumentIngestionService(),
      EmbeddingService.custom(
        resolveService: (_) async => _FakeBatchInferenceService(),
        isModelInstalled: (_) async => false,
      ),
      vectorStore,
      storage,
      tasks,
    );
    Future<void> add(String id, int day) => vectorStore.storeDocument(
          IngestedDocument(
            id: id,
            title: id,
            filename: '$id.pdf',
            totalChunks: 2,
            sizeBytes: 100,
            ingestedAt: DateTime.utc(2026, 12, day),
            metadata: const {'retrievalMode': 'keyword', 'pageCount': 2},
          ),
          [
            for (final page in [1, 2])
              DocumentChunk(
                id: '$id-$page',
                documentId: id,
                content: page == 1 ? '$id heater manual' : 'Turn the red valve',
                index: page - 1,
                metadata: {'filename': '$id.pdf', 'page': page},
              ),
          ],
          null,
        );
    await add('cabin', 1);
    await add('boat', 2);

    Future<List<String>> ids(String question, {Set<String>? only}) async => [
          for (final result in (await rag.retrieveContext(
            question,
            filterDocIds: only,
          ))
              .results)
            result.chunk.id,
        ];

    // No word in common with the page: the newest document that has it.
    expect((await ids('What is on page 2?')).first, 'boat-2');
    // The search decides which document is meant.
    expect((await ids('cabin page 2')).first, 'cabin-2');
    // A project never gets a page from outside it.
    expect(await ids('What is on page 2?', only: {'cabin'}),
        isNot(contains('boat-2')));
    // A page nobody has changes nothing.
    expect(await ids('What is on page 9?'), isEmpty);
  });

  test('the chat model is loaded before a search step asks it', () async {
    final steps = <String>[];
    final rag = RAGService(
      DocumentIngestionService(),
      EmbeddingService.custom(
        resolveService: (_) async => _FakeBatchInferenceService(),
        isModelInstalled: (_) async => false,
      ),
      vectorStore,
      storage,
      tasks,
      loadChatModel: (modelId) async => steps.add('load $modelId'),
      textGenerator: ({
        required String systemPrompt,
        required String userPrompt,
        required String modelId,
        int maxTokens = 160,
      }) async {
        steps.add('ask $modelId');
        return 'refund terms';
      },
    );
    final file = File('${tempDir.path}/policy.txt');
    await file.writeAsString(
      'Our refund terms allow full reimbursement within thirty days.',
    );
    await rag.ingestDocument(file);

    await rag.retrieveContext('refund terms', chatModelId: 'chat');
    expect(steps, isEmpty);

    await rag.retrieveContext(
      'refund terms',
      chatModelId: 'chat',
      optionsOverride: const RagSearchOptions(queryRewriteEnabled: true),
    );
    expect(steps, ['load chat', 'ask chat']);
  });

  test('query rewriting falls back to original question on failure or timeout',
      () async {
    final embeddings = EmbeddingService.custom(
      resolveService: (_) async => _FakeBatchInferenceService(),
      isModelInstalled: (_) async => false,
    );
    final file = File('${tempDir.path}/policy.txt');
    await file.writeAsString(
      'Our refund terms allow full reimbursement within thirty days.',
    );

    // 1) Failure fallback
    final failingRag = RAGService(
      DocumentIngestionService(),
      embeddings,
      vectorStore,
      storage,
      tasks,
      textGenerator: ({
        required String systemPrompt,
        required String userPrompt,
        required String modelId,
        int maxTokens = 160,
      }) async {
        throw StateError('model busy');
      },
    );
    await failingRag.ingestDocument(file);
    final onError = await failingRag.retrieveContext(
      'refund terms',
      chatModelId: 'loaded-chat',
      optionsOverride: const RagSearchOptions(
        queryRewriteEnabled: true,
        hydeEnabled: true,
      ),
    );
    expect(onError.results, isNotEmpty);
    expect(onError.rewrittenQuery, isNull);
    expect(onError.hydePassage, isNull);

    // 2) Timeout fallback
    final slowRag = RAGService(
      DocumentIngestionService(),
      embeddings,
      vectorStore,
      storage,
      tasks,
      llmStepTimeout: const Duration(milliseconds: 20),
      textGenerator: ({
        required String systemPrompt,
        required String userPrompt,
        required String modelId,
        int maxTokens = 160,
      }) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return 'never arrives in time';
      },
    );
    final onTimeout = await slowRag.retrieveContext(
      'refund terms',
      chatModelId: 'loaded-chat',
      optionsOverride: const RagSearchOptions(queryRewriteEnabled: true),
    );
    expect(onTimeout.results, isNotEmpty);
    expect(onTimeout.rewrittenQuery, isNull);
  });

  test(
      'listwise reranking reorders passages on valid JSON and keeps original order on parse failure or timeout',
      () async {
    expect(RAGService.parseListwiseRanking('[3, 1, 2]', 3), [3, 1, 2]);
    expect(
      RAGService.parseListwiseRanking('<think>thinking</think>\n[2, 1]', 3),
      [2, 1, 3],
    );
    expect(RAGService.parseListwiseRanking('not json at all', 3), isNull);
    expect(RAGService.parseListwiseRanking('[1, 99]', 3), isNull);
    expect(RAGService.parseListwiseRanking('["a", "b"]', 2), isNull);

    final embeddings = EmbeddingService.custom(
      resolveService: (_) async => _FakeBatchInferenceService(),
      isModelInstalled: (_) async => false,
    );

    final doc = IngestedDocument(
      id: 'doc-rr',
      title: 'Manual',
      filename: 'manual.txt',
      totalChunks: 2,
      sizeBytes: 200,
      ingestedAt: DateTime.utc(2026, 1, 1),
      metadata: const {'retrievalMode': 'keyword', 'sourceType': 'document'},
    );
    const chunks = [
      DocumentChunk(
        id: 'chunk-a',
        documentId: 'doc-rr',
        index: 0,
        content: 'Alpha widget widget widget troubleshooting header only.',
        metadata: {'filename': 'manual.txt', 'section': 1},
      ),
      DocumentChunk(
        id: 'chunk-b',
        documentId: 'doc-rr',
        index: 1,
        content: 'Alpha widget reset requires holding power for five seconds.',
        metadata: {'filename': 'manual.txt', 'section': 2},
      ),
    ];
    await vectorStore.storeDocument(doc, chunks, null);

    var responseToReturn = '[2, 1]';
    final rag = RAGService(
      DocumentIngestionService(),
      embeddings,
      vectorStore,
      storage,
      tasks,
      llmStepTimeout: const Duration(milliseconds: 30),
      textGenerator: ({
        required String systemPrompt,
        required String userPrompt,
        required String modelId,
        int maxTokens = 160,
      }) async {
        if (systemPrompt == PromptComposer.listwiseRerankSystemPrompt) {
          if (responseToReturn == '__TIMEOUT__') {
            await Future<void>.delayed(const Duration(milliseconds: 200));
          }
          return responseToReturn;
        }
        return '';
      },
    );

    final baseline = await rag.retrieveContext(
      'alpha widget',
      topK: 2,
      chatModelId: 'loaded-chat',
      optionsOverride: const RagSearchOptions(rerankingEnabled: false),
    );
    expect(baseline.results.first.chunk.id, 'chunk-a');

    final reranked = await rag.retrieveContext(
      'alpha widget',
      topK: 2,
      chatModelId: 'loaded-chat',
      optionsOverride: const RagSearchOptions(rerankingEnabled: true),
    );
    expect(reranked.reranked, isTrue);
    expect(reranked.results.first.chunk.id, 'chunk-b');

    // A model that puts the best search hit last does not push it out.
    await vectorStore.storeDocument(
      doc.copyWith(id: 'doc-more'),
      const [
        DocumentChunk(
          id: 'chunk-c',
          documentId: 'doc-more',
          index: 0,
          content: 'Alpha widget sizes and colours are listed in the appendix.',
          metadata: {'filename': 'more.txt'},
        ),
      ],
      null,
    );
    responseToReturn = '[2, 3, 1]';
    final blended = await rag.retrieveContext(
      'alpha widget',
      topK: 2,
      chatModelId: 'loaded-chat',
      optionsOverride: const RagSearchOptions(rerankingEnabled: true),
    );
    expect(blended.reranked, isTrue);
    expect(
      blended.results.map((result) => result.chunk.id),
      ['chunk-b', 'chunk-a'],
    );
    await vectorStore.deleteDocument('doc-more');

    // Parse failure keeps original order
    responseToReturn = 'Sorry, I prefer passage two.';
    final malformed = await rag.retrieveContext(
      'alpha widget',
      topK: 2,
      chatModelId: 'loaded-chat',
      optionsOverride: const RagSearchOptions(rerankingEnabled: true),
    );
    expect(malformed.reranked, isFalse);
    expect(malformed.results.first.chunk.id, 'chunk-a');

    // Timeout keeps original order
    responseToReturn = '__TIMEOUT__';
    final timedOut = await rag.retrieveContext(
      'alpha widget',
      topK: 2,
      chatModelId: 'loaded-chat',
      optionsOverride: const RagSearchOptions(rerankingEnabled: true),
    );
    expect(timedOut.reranked, isFalse);
    expect(timedOut.results.first.chunk.id, 'chunk-a');
  });

  test(
      'memories index with sourceType memory, separate origin labels, source filter, edit/delete sync, lexical fallback, and backup round trip',
      () async {
    final embeddings = EmbeddingService.custom(
      resolveService: (_) async => _FakeBatchInferenceService(),
      isModelInstalled: (_) async => false,
    );
    final rag = RAGService(
      DocumentIngestionService(),
      embeddings,
      vectorStore,
      storage,
      tasks,
      memoryService: memoryService,
    );
    addTearDown(rag.detachMemorySync);

    final file = File('${tempDir.path}/release.txt');
    await file.writeAsString(
      'Release notes for Aurora architecture deployment pipeline.',
    );
    await rag.ingestDocument(file);

    // Edits are followed only while memories are searched.
    await rag.configureSearchOptions(
      const RagSearchOptions(sourceFilter: RagSourceFilter.both),
    );
    await memoryService.saveMemory(
      UserMemoryEntry(
        id: 'mem-aurora',
        type: MemoryType.project,
        subject: 'user',
        fact: 'We chose Aurora blue-green deployment over canary rollouts.',
        confidence: 0.95,
        createdAt: DateTime.utc(2026, 5, 1),
      ),
    );

    // Documents list excludes synthetic memory records.
    final visibleDocs = await rag.getDocuments();
    expect(visibleDocs.every((d) => !d.isMemory), isTrue);

    // Source filter: both
    final both = await rag.retrieveContext(
      'Aurora deployment',
      topK: 5,
      sourceFilterOverride: RagSourceFilter.both,
    );
    expect(both.results.any((r) => r.chunk.isMemory), isTrue);
    expect(both.results.any((r) => !r.chunk.isMemory), isTrue);
    expect(both.promptContext, contains('[Memory '));
    expect(both.promptContext, contains('[Memory: Project]'));
    expect(both.promptContext, contains('[Source '));
    expect(both.citations.any((c) => c.isMemory), isTrue);
    expect(both.citations.any((c) => !c.isMemory), isTrue);

    // Source filter: documents only
    final docsOnly = await rag.retrieveContext(
      'Aurora deployment',
      topK: 5,
      sourceFilterOverride: RagSourceFilter.documents,
    );
    expect(docsOnly.results.every((r) => !r.chunk.isMemory), isTrue);

    // Source filter: memories only + lexical fallback even when mode is semantic
    // and no embedder is installed.
    await rag.configure(
      mode: RagRetrievalMode.semantic,
      embeddingModelId: supportedEmbeddingModels.first.id,
    );
    final memOnlyFallback = await rag.retrieveContext(
      'blue-green deployment',
      topK: 5,
      sourceFilterOverride: RagSourceFilter.memories,
    );
    expect(memOnlyFallback.results, hasLength(1));
    expect(memOnlyFallback.results.single.chunk.isMemory, isTrue);
    expect(memOnlyFallback.citations.single.label, 'Memory · Project');

    await rag.configure(mode: RagRetrievalMode.keyword);

    // Edit memory -> vector store updates immediately.
    await memoryService.editMemory(
      'mem-aurora',
      fact: 'We switched Aurora to rolling deployment windows.',
    );
    final afterEdit = await rag.retrieveContext(
      'rolling deployment windows',
      topK: 5,
      sourceFilterOverride: RagSourceFilter.memories,
    );
    expect(afterEdit.results, hasLength(1));
    expect(afterEdit.results.single.chunk.content, contains('rolling'));

    // Backup round trip preserves indexed memories and documents.
    final archive = await vectorStore.exportArchive();
    final backupService = BackupMigrationService();
    final encrypted = await backupService.createEncryptedBackup(
      password: 'correct horse battery staple',
      settings: storage.values,
      chats: const [],
      memories: memoryService.getMemories().map((m) => m.toJson()).toList(),
      personas: const [],
      documentIndex: archive,
    );
    final decrypted = await backupService.decryptBackup(
      encryptedJson: encrypted,
      password: 'correct horse battery staple',
    );

    // Delete memory -> removed from vector store.
    await memoryService.deleteMemory('mem-aurora');
    final afterDelete = await rag.retrieveContext(
      'rolling deployment windows',
      topK: 5,
      sourceFilterOverride: RagSourceFilter.memories,
    );
    expect(afterDelete.results, isEmpty);

    // Restore archive -> memory returns to vector store cleanly.
    await vectorStore.restoreArchiveAtomically(decrypted.documentIndex);
    final afterRestore = await rag.retrieveContext(
      'rolling deployment windows',
      topK: 5,
      sourceFilterOverride: RagSourceFilter.memories,
    );
    expect(afterRestore.results, hasLength(1));
    expect(afterRestore.results.single.chunk.isMemory, isTrue);
  });

  test(
      'batched embeddings fall back one-at-a-time on failure and cancel leaves zero half-indexed chunks',
      () async {
    final inference = _FakeBatchInferenceService();
    final embeddings = EmbeddingService.custom(
      resolveService: (_) async => inference,
      isModelInstalled: (_) async => true,
    );

    // 1) Batch path succeeds when supported.
    final progressEvents = <(int, int)>[];
    final vectors = await embeddings.generateEmbeddings(
      ['one', 'two', 'three', 'four', 'five'],
      supportedEmbeddingModels.last.id,
      purpose: EmbeddingPurpose.document,
      batchSize: 2,
      onProgress: (done, total) => progressEvents.add((done, total)),
    );
    expect(vectors, hasLength(5));
    expect(inference.batchCalls, equals(2)); // [0..2], [2..4]
    expect(inference.singleCalls, equals(1)); // [4]
    expect(progressEvents.last, equals((5, 5)));

    // 2) Batch failure falls back cleanly to one-at-a-time.
    inference
      ..batchCalls = 0
      ..singleCalls = 0
      ..failBatch = true;
    final fallbackVectors = await embeddings.generateEmbeddings(
      ['alpha', 'beta', 'gamma'],
      supportedEmbeddingModels.last.id,
      purpose: EmbeddingPurpose.document,
      batchSize: 2,
    );
    expect(fallbackVectors, hasLength(3));
    expect(inference.batchCalls, equals(1));
    expect(inference.singleCalls, equals(3));

    // 3) Cancelling mid-indexing leaves zero half-indexed chunks in store.
    final token = IndexingCancellationToken();
    inference
      ..batchCalls = 0
      ..singleCalls = 0
      ..failBatch = true
      ..onSingleCall = (callIndex) async {
        if (callIndex == 2) token.cancel();
      };

    final rag = RAGService(
      DocumentIngestionService(),
      embeddings,
      vectorStore,
      storage,
      tasks,
      embeddingBatchSize: 1,
    );
    await rag.configure(
      mode: RagRetrievalMode.hybrid,
      embeddingModelId: supportedEmbeddingModels.last.id,
    );

    final bigDoc = File('${tempDir.path}/large_notes.txt');
    await bigDoc.writeAsString(
      List.generate(
        80,
        (i) =>
            'Paragraph $i contains several detailed sentences about local indexing cancellation safety.',
      ).join('\n\n'),
    );

    await expectLater(
      rag.ingestDocument(bigDoc, cancellationToken: token),
      throwsA(isA<IndexingCancelledError>()),
    );

    expect(await vectorStore.getAllDocuments(), isEmpty);
    final archive = await vectorStore.exportArchive();
    expect((archive['documents'] as Map), isEmpty);
    expect((archive['chunks'] as Map), isEmpty);
    expect((archive['embeddings'] as Map), isEmpty);
    expect(
      tasks.snapshot.first.state,
      equals(BackgroundTaskState.cancelled),
    );
  });

  test('a stored choice of a removed embedding model falls back to the default',
      () async {
    await storage.saveSetting(
      AppConstants.ragEmbeddingModelKey,
      'nomic2-embed-300m',
    );
    final rag = RAGService(
      DocumentIngestionService(),
      EmbeddingService.custom(
        resolveService: (_) async => _FakeBatchInferenceService(),
        isModelInstalled: (_) async => false,
      ),
      vectorStore,
      storage,
      tasks,
    );
    expect(rag.embeddingModelId, defaultEmbeddingModelId);

    await rag.configure(mode: RagRetrievalMode.hybrid);

    final setup = await rag.getSetupStatus();
    expect(setup.embeddingModelId, defaultEmbeddingModelId);
    expect(setup.embeddingModelInstalled, isFalse);
  });

  test('legacy documents keep loading and re-indexing is idempotent', () async {
    final embeddings = EmbeddingService.custom(
      resolveService: (_) async => _FakeBatchInferenceService(),
      isModelInstalled: (_) async => false,
    );
    final rag = RAGService(
      DocumentIngestionService(),
      embeddings,
      vectorStore,
      storage,
      tasks,
    );

    // Seed a legacy v1 Markdown document with no headingPath and no sourcePath.
    final legacyDoc = IngestedDocument(
      id: 'legacy-doc-1',
      title: 'Guide',
      filename: 'guide.md',
      totalChunks: 1,
      sizeBytes: 120,
      ingestedAt: DateTime.utc(2026, 1, 1),
      metadata: const {
        'format': 'md',
        'pageCount': 1,
        'projectId': 'proj-42',
        'retrievalMode': 'keyword',
        'schemaVersion': 2,
      },
    );
    const legacyChunk = DocumentChunk(
      id: 'legacy-chunk-1',
      documentId: 'legacy-doc-1',
      index: 0,
      content: '# Setup\n\n## Android\n\nEnable local storage permissions.',
      metadata: {'filename': 'guide.md', 'section': 1},
    );
    await vectorStore.storeDocument(legacyDoc, const [legacyChunk], null);

    // Existing legacy doc loads cleanly and reports needing metadata re-index.
    final loaded = await rag.getDocuments();
    expect(loaded, hasLength(1));
    expect(loaded.single.needsMetadataReindex, isTrue);

    // First idempotent re-index upgrades chunks & keeps doc ID + projectId.
    final firstPass = await rag.reindexAllDocuments(onlyOutdated: true);
    expect(firstPass.reindexedCount, equals(1));
    expect(firstPass.skippedCount, equals(0));

    final upgradedDocs = await rag.getDocuments();
    expect(upgradedDocs, hasLength(1));
    expect(upgradedDocs.single.id, equals('legacy-doc-1'));
    expect(upgradedDocs.single.projectId, equals('proj-42'));
    expect(upgradedDocs.single.needsMetadataReindex, isFalse);

    final upgradedChunks =
        await vectorStore.getChunksForDocument('legacy-doc-1');
    // The source file is gone, so the stored text and its pages stay as they
    // are instead of being joined and cut again.
    expect(upgradedChunks.single.content, equals(legacyChunk.content));
    expect(upgradedChunks.single.metadata['section'], equals(1));

    // Second pass is a no-op (idempotent).
    final secondPass = await rag.reindexAllDocuments(onlyOutdated: true);
    expect(secondPass.reindexedCount, equals(0));
    expect(secondPass.skippedCount, equals(1));
  });
}
