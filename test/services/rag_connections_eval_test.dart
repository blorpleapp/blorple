import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pocketllm_lite/features/rag/domain/document.dart';
import 'package:pocketllm_lite/features/rag/domain/rag_models.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/document_connections_extractor.dart';
import 'package:pocketllm_lite/services/document_connections_store.dart';
import 'package:pocketllm_lite/services/document_ingestion_service.dart';
import 'package:pocketllm_lite/services/embedding_service.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/rag_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/vector_store_service.dart';

class _EvalStorage extends StorageService {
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

class _UnusedInference implements InferenceService {
  @override
  Stream<ChatToken> chatStream(ChatRequest request) => const Stream.empty();
  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async =>
      const [1.0, 0.0];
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

/// Two-document evaluation fixture for document connections:
/// - `clause_policy.md` states that Clause 14B follows the Meridian-7 Protocol.
/// - `governance.md` states that the Meridian-7 Protocol is governed by the
///   Northwater Accreditation Council.
/// Plain search misses `governance.md` because it shares no terms with the
/// question; Connections finds it with zero query-time model calls.
void main() {
  late Directory hiveDir;
  late DocumentConnectionsStore connectionsStore;
  late VectorStoreService vectorStore;
  late BackgroundTaskService tasks;
  late _EvalStorage storage;
  late RAGService rag;
  var extractorCalls = 0;

  setUpAll(() async {
    hiveDir = await Directory.systemTemp.createTemp('pocketllm_conn_eval_');
    Hive.init(hiveDir.path);
    connectionsStore = DocumentConnectionsStore();
    await connectionsStore.init();
    vectorStore = VectorStoreService(connectionsStore: connectionsStore);
    await vectorStore.init();
    tasks = BackgroundTaskService();
    await tasks.init();
    storage = _EvalStorage();

    Future<String> scriptedExtractor({
      required String systemPrompt,
      required String userPrompt,
      required String modelId,
      int maxTokens = 256,
    }) async {
      extractorCalls++;
      if (userPrompt.contains('Clause 14B')) {
        return 'Clause 14B | follows | Meridian-7 Protocol';
      }
      if (userPrompt.contains('Northwater Accreditation Council')) {
        return 'Meridian-7 Protocol | governed by | Northwater Accreditation Council';
      }
      return '';
    }

    final connectionsExtractor = DocumentConnectionsExtractor(
      store: connectionsStore,
      tasks: tasks,
      textGenerator: scriptedExtractor,
      isReplyInProgress: () => false,
      readThermalState: () async => 'none',
    );

    rag = RAGService(
      DocumentIngestionService(),
      EmbeddingService.custom(
        resolveService: (_) async => _UnusedInference(),
        isModelInstalled: (_) async => false,
      ),
      vectorStore,
      storage,
      tasks,
      connectionsStore: connectionsStore,
      connectionsExtractor: connectionsExtractor,
      selectedChatModelId: () => 'scripted-chat-model',
      textGenerator: scriptedExtractor,
    );

    await rag.configure(mode: RagRetrievalMode.keyword);

    final clauseFile = File(
      'test/fixtures/rag_eval/connections_eval/clause_policy.md',
    );
    final governanceFile = File(
      'test/fixtures/rag_eval/connections_eval/governance.md',
    );

    await rag.ingestDocument(clauseFile);
    await rag.ingestDocument(governanceFile);

    // Extract connections offline using the scripted extractor.
    final extracted = await rag.extractConnectionsNow();
    expect(extracted.addedEdges, 2);
    expect(connectionsStore.edgeCount, 2);
  });

  tearDownAll(() async {
    await Hive.close();
    if (await hiveDir.exists()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test(
      'plain search misses the second document and connections find it without model calls',
      () async {
    const question = 'Who oversees Clause 14B?';

    // 1. Plain search (Connections OFF by default) finds only clause_policy.md
    //    and misses governance.md.
    await rag.configureSearchOptions(
      const RagSearchOptions(connectionsEnabled: false),
    );
    final plain = await rag.retrieveContext(question, topK: 4);
    final plainFilenames =
        plain.results.map((r) => r.chunk.metadata['filename']).toSet();
    expect(plainFilenames, contains('clause_policy.md'));
    expect(plainFilenames, isNot(contains('governance.md')));
    expect(plain.promptContext,
        isNot(contains('Northwater Accreditation Council')));
    expect(plain.connectionFacts, isEmpty);

    // 2. With Connections ON, query-time traversal makes ZERO model calls,
    //    surfaces the bridge facts BEFORE passages, and brings governance.md
    //    into candidates & citations.
    final callsBeforeQuery = extractorCalls;
    await rag.configureSearchOptions(
      const RagSearchOptions(connectionsEnabled: true),
    );
    final connected = await rag.retrieveContext(question, topK: 4);
    expect(extractorCalls, callsBeforeQuery,
        reason: 'query-time connections must make zero model calls');

    final connectedFilenames =
        connected.results.map((r) => r.chunk.metadata['filename']).toSet();
    expect(connectedFilenames, contains('clause_policy.md'));
    expect(connectedFilenames, contains('governance.md'));
    expect(
      connected.citations.any((c) => c.filename == 'governance.md'),
      isTrue,
    );
    expect(connected.connectionFacts, isNotEmpty);
    expect(
      connected.promptContext,
      contains('Northwater Accreditation Council'),
    );

    // Connection facts section appears before the retrieved passages.
    final factsIndex =
        connected.promptContext.indexOf('Connections between documents:');
    final firstSourceIndex = connected.promptContext.indexOf('\n[Source 1]');
    expect(factsIndex, greaterThanOrEqualTo(0));
    expect(firstSourceIndex, greaterThan(factsIndex));
  });

  test('a document deleted while the model reads it leaves no connections',
      () async {
    final document = IngestedDocument(
      id: 'gone',
      title: 'Gone',
      filename: 'gone.md',
      totalChunks: 1,
      sizeBytes: 20,
      ingestedAt: DateTime.utc(2026, 1, 1),
      metadata: const {'retrievalMode': 'keyword'},
    );
    const chunk = DocumentChunk(
      id: 'gone-1',
      documentId: 'gone',
      content: 'Harbor Desk reports to Port Office.',
      index: 0,
    );
    await vectorStore.replaceDocument(document, const [chunk], null);
    final before = connectionsStore.edgeCount;
    final service = RAGService(
      DocumentIngestionService(),
      EmbeddingService.custom(
        resolveService: (_) async => _UnusedInference(),
        isModelInstalled: (_) async => false,
      ),
      vectorStore,
      storage,
      tasks,
      connectionsStore: connectionsStore,
      connectionsExtractor: DocumentConnectionsExtractor(
        store: connectionsStore,
        tasks: tasks,
        textGenerator: ({
          required systemPrompt,
          required userPrompt,
          required modelId,
          int maxTokens = 256,
        }) async {
          await vectorStore.deleteDocument('gone');
          return 'Harbor Desk | reports to | Port Office';
        },
      ),
      selectedChatModelId: () => 'chat',
    );
    await service.extractConnectionsNow();
    expect(connectionsStore.edgeCount, before);
  });

  test('a remote chat model never reads the documents', () async {
    var calls = 0;
    final service = RAGService(
      DocumentIngestionService(),
      EmbeddingService.custom(
        resolveService: (_) async => _UnusedInference(),
        isModelInstalled: (_) async => false,
      ),
      vectorStore,
      storage,
      tasks,
      connectionsStore: DocumentConnectionsStore(),
      connectionsExtractor: DocumentConnectionsExtractor(
        store: DocumentConnectionsStore(),
        tasks: tasks,
        textGenerator: ({
          required systemPrompt,
          required userPrompt,
          required modelId,
          int maxTokens = 256,
        }) async {
          calls++;
          return '';
        },
      ),
      selectedChatModelId: () => 'remote:model',
      isOnDeviceModel: (_) async => false,
    );
    await service.configureSearchOptions(
      const RagSearchOptions(connectionsEnabled: true),
    );
    await service.extractConnectionsNow();
    expect(calls, 0);
    expect(await service.connectionsNeedOnDeviceModel(), isTrue);
  });
}
