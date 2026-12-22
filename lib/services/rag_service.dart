import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/domain/background_task.dart';
import '../core/providers.dart';
import '../features/chat/domain/models/message_citation.dart';
import '../features/rag/domain/document.dart';
import '../features/rag/domain/rag_models.dart';
import 'background_task_service.dart';
import 'document_ingestion_service.dart';
import 'embedding_service.dart';
import 'inference_service.dart';
import 'local_memory_service.dart';
import 'prompt_composer.dart';
import 'reciprocal_rank_fusion.dart';
import 'storage_service.dart';
import 'vector_store_service.dart';

typedef RagTextGenerator = Future<String> Function({
  required String systemPrompt,
  required String userPrompt,
  required String modelId,
  int maxTokens,
});

class EmbeddingError implements Exception {
  final String message;
  final Object? cause;
  const EmbeddingError(this.message, [this.cause]);

  @override
  String toString() => cause == null ? message : '$message: $cause';
}

class RetrievedDocumentContext {
  final List<DocumentSearchResult> results;
  final RagRetrievalMode mode;
  final RagSourceFilter sourceFilter;
  final String? rewrittenQuery;
  final String? hydePassage;
  final bool reranked;

  const RetrievedDocumentContext(
    this.results, {
    this.mode = RagRetrievalMode.hybrid,
    this.sourceFilter = RagSourceFilter.both,
    this.rewrittenQuery,
    this.hydePassage,
    this.reranked = false,
  });

  bool get isEmpty => results.isEmpty;

  String get promptContext {
    if (results.isEmpty) return '';
    final hasMemories = results.any((result) => result.chunk.isMemory);
    final buffer = StringBuffer(
      hasMemories
          ? 'Use only the retrieved excerpts below for document-specific '
              'claims, and treat [Memory N] items as saved notes from earlier '
              'chats. Cite the numbered source label (for example [Source 1] '
              'or [Memory 1]) exactly. If the excerpts do not answer the '
              'question, say that the indexed documents do not contain the '
              'answer.\n'
          : 'Use only the retrieved excerpts below for document-specific '
              'claims. Cite the numbered source label (for example [Source 1]) '
              'exactly. If the excerpts do not answer the question, say that '
              'the indexed documents do not contain the answer.\n',
    );
    for (var index = 0; index < results.length; index++) {
      final result = results[index];
      final chunk = result.chunk;
      if (chunk.isMemory) {
        final typeLabel = chunk.metadata['memoryTypeLabel'] as String?;
        final origin = typeLabel != null && typeLabel.isNotEmpty
            ? '[Memory: $typeLabel]'
            : '[Saved memory]';
        buffer.writeln('\n[Memory ${index + 1}] $origin\n${chunk.content}');
        continue;
      }
      final page = chunk.metadata['page'] as int?;
      final filename = chunk.metadata['filename'] as String? ?? 'document';
      final section = chunk.metadata['section'] as int?;
      final headingPath = chunk.headingPath;
      final rowRange = chunk.rowRange;
      final String citation;
      if (headingPath != null) {
        citation = page != null
            ? '[$filename, page $page, $headingPath]'
            : '[$filename, $headingPath]';
      } else if (rowRange != null) {
        citation = '[$filename, rows $rowRange]';
      } else if (page != null) {
        citation = '[$filename, page $page]';
      } else if (section != null) {
        citation = '[$filename, section $section]';
      } else {
        citation = '[$filename]';
      }
      buffer.writeln('\n[Source ${index + 1}] $citation\n${chunk.content}');
    }
    return buffer.toString().trim();
  }

  /// The passages given to the model, in the form stored with the reply.
  List<MessageCitation> get citations => [
        for (final result in results)
          MessageCitation(
            filename: result.chunk.isMemory
                ? 'Saved memory'
                : (result.chunk.metadata['filename'] as String? ?? 'document'),
            excerpt: result.chunk.content,
            documentId: result.chunk.documentId,
            chunkId: result.chunk.id,
            page: result.chunk.metadata['page'] as int?,
            section: result.chunk.metadata['section'] as int?,
            headingPath: result.chunk.headingPath,
            rowRange: result.chunk.rowRange,
            sourceType: result.chunk.sourceType,
            memoryType: result.chunk.metadata['memoryTypeLabel'] as String?,
          ),
      ];

  List<Map<String, dynamic>> get diagnostics => results
      .map(
        (result) => {
          'chunkId': result.chunk.id,
          'documentId': result.chunk.documentId,
          'sourceType': result.chunk.sourceType,
          'page': result.chunk.metadata['page'],
          'section': result.chunk.metadata['section'],
          if (result.chunk.headingPath != null)
            'headingPath': result.chunk.headingPath,
          if (result.chunk.rowRange != null) 'rowRange': result.chunk.rowRange,
          'keywordScore': result.keywordScore,
          'semanticScore': result.semanticScore,
          'fusedScore': result.fusedScore,
          'selectedScore': result.similarity,
          'mode': mode.name,
          'sourceFilter': sourceFilter.name,
          if (rewrittenQuery != null) 'rewrittenQuery': rewrittenQuery,
          'hydeUsed': hydePassage != null,
          'reranked': reranked,
        },
      )
      .toList(growable: false);
}

class RAGService {
  final DocumentIngestionService _ingestionService;
  final EmbeddingService _embeddingService;
  final VectorStoreService _vectorStore;
  final StorageService _storage;
  final BackgroundTaskService _tasks;
  static const defaultLlmStepTimeout = Duration(seconds: 15);

  final RagTextGenerator? _textGenerator;
  final Duration _llmStepTimeout;
  final int _embeddingBatchSize;

  LocalMemoryService? _memoryService;
  MemoryChangeListener? _memoryListener;
  final Map<String, IndexingCancellationToken> _activeTokens = {};

  RAGService(
    this._ingestionService,
    this._embeddingService,
    this._vectorStore,
    this._storage,
    this._tasks, {
    RagTextGenerator? textGenerator,
    LocalMemoryService? memoryService,
    Duration llmStepTimeout = defaultLlmStepTimeout,
    int embeddingBatchSize = EmbeddingService.defaultBatchSize,
  })  : _textGenerator = textGenerator,
        _llmStepTimeout = llmStepTimeout,
        _embeddingBatchSize = embeddingBatchSize {
    if (memoryService != null) {
      attachMemorySync(memoryService);
    }
  }

  /// Subscribes to [memoryService] edits and deletions so memory chunks in the
  /// vector store stay in sync automatically.
  void attachMemorySync(LocalMemoryService memoryService) {
    detachMemorySync();
    _memoryService = memoryService;
    _memoryListener = (event) async {
      if (event.type == MemoryChangeType.delete) {
        await removeMemoryEntry(event.memoryId);
      } else if (event.entry != null &&
          searchOptions.sourceFilter.includesMemories) {
        await syncMemoryEntry(event.entry!);
      }
    };
    memoryService.addChangeListener(_memoryListener!);
  }

  void detachMemorySync() {
    final listener = _memoryListener;
    final service = _memoryService;
    if (listener != null && service != null) {
      service.removeChangeListener(listener);
    }
    _memoryListener = null;
  }

  RagRetrievalMode get retrievalMode => RagRetrievalMode.parse(
        _storage.getSetting(AppConstants.ragRetrievalModeKey) as String?,
      );

  String? get embeddingModelId =>
      _storage.getSetting(AppConstants.ragEmbeddingModelKey) as String?;

  RagSearchOptions get searchOptions => RagSearchOptions(
        queryRewriteEnabled: _storage.getSetting(
              AppConstants.ragQueryRewriteEnabledKey,
              defaultValue: false,
            ) ==
            true,
        hydeEnabled: _storage.getSetting(
              AppConstants.ragHydeEnabledKey,
              defaultValue: false,
            ) ==
            true,
        rerankingEnabled: _storage.getSetting(
              AppConstants.ragRerankingEnabledKey,
              defaultValue: false,
            ) ==
            true,
        sourceFilter: RagSourceFilter.parse(
          _storage.getSetting(AppConstants.ragSourceFilterKey) as String?,
        ),
      );

  Future<void> configureSearchOptions(RagSearchOptions options) async {
    await _storage.saveSetting(
      AppConstants.ragQueryRewriteEnabledKey,
      options.queryRewriteEnabled,
    );
    await _storage.saveSetting(
      AppConstants.ragHydeEnabledKey,
      options.hydeEnabled,
    );
    await _storage.saveSetting(
      AppConstants.ragRerankingEnabledKey,
      options.rerankingEnabled,
    );
    await _storage.saveSetting(
      AppConstants.ragSourceFilterKey,
      options.sourceFilter.name,
    );
    // Memories are only indexed while they are searched. The next search that
    // includes them indexes them again.
    if (!options.sourceFilter.includesMemories) {
      await _vectorStore.init();
      for (final doc in await _vectorStore.getAllDocuments(
        includeMemories: true,
      )) {
        if (doc.isMemory) await _vectorStore.deleteDocument(doc.id);
      }
    }
  }

  Future<RagSetupStatus> getSetupStatus() async {
    final mode = retrievalMode;
    final modelId = embeddingModelId;
    var installed = false;
    if (modelId != null &&
        supportedEmbeddingModels.any((model) => model.id == modelId)) {
      installed = await _embeddingService.isModelInstalled(modelId);
    }
    return RagSetupStatus(
      mode: mode,
      embeddingModelId: modelId,
      embeddingModelInstalled: installed,
    );
  }

  Future<void> configure({
    required RagRetrievalMode mode,
    String? embeddingModelId,
  }) async {
    if (mode.requiresEmbedding &&
        !supportedEmbeddingModels
            .any((model) => model.id == embeddingModelId)) {
      throw ArgumentError('Choose a compatible embedding model.');
    }
    await _storage.saveSetting(AppConstants.ragRetrievalModeKey, mode.name);
    if (embeddingModelId == null) {
      await _storage.deleteSetting(AppConstants.ragEmbeddingModelKey);
    } else {
      await _storage.saveSetting(
        AppConstants.ragEmbeddingModelKey,
        embeddingModelId,
      );
    }
  }

  Future<void> init() async {
    await _vectorStore.init();
  }

  /// Cancels an active document indexing task so no half-indexed chunks are
  /// written to the vector store.
  Future<void> cancelIndexingTask(String taskId) async {
    _activeTokens[taskId]?.cancel();
    if (_tasks.find(taskId) != null) {
      await _tasks.cancel(taskId);
    }
  }

  Future<void> syncMemoryEntry(UserMemoryEntry memory) async {
    await _vectorStore.init();
    if (!memory.enabled ||
        memory.supersededAt != null ||
        memory.sensitive ||
        memory.fact.trim().isEmpty) {
      await _vectorStore.deleteMemory(memory.id);
      return;
    }

    List<double>? vector =
        memory.embedding != null && memory.embedding!.isNotEmpty
            ? memory.embedding
            : null;
    if (vector == null) {
      try {
        final setup = await getSetupStatus();
        if (setup.mode.requiresEmbedding &&
            setup.ready &&
            setup.embeddingModelId != null) {
          vector = await _embeddingService.generateEmbedding(
            memory.fact,
            setup.embeddingModelId!,
          );
        }
      } catch (_) {
        // Without a working embedder, store lexical-only so BM25 still finds it.
        vector = null;
      }
    }
    await _vectorStore.upsertMemory(memory, embedding: vector);
  }

  Future<void> removeMemoryEntry(String memoryId) async {
    await _vectorStore.deleteMemory(memoryId);
  }

  /// Indexes all enabled local memories into the vector store and removes any
  /// stale memory entries that were deleted or disabled. Works with or without
  /// an installed embedding model (falling back to lexical indexing).
  Future<void> syncAllMemories([LocalMemoryService? memoryService]) async {
    await _vectorStore.init();
    final source = memoryService ?? _memoryService ?? LocalMemoryService();
    final active = source.getMemories(enabledOnly: true);
    final activeDocIds = <String>{
      for (final memory in active) VectorStoreService.memoryDocId(memory.id),
    };

    final indexedAll = await _vectorStore.getAllDocuments(
      includeMemories: true,
    );
    for (final doc in indexedAll) {
      if (doc.isMemory && !activeDocIds.contains(doc.id)) {
        await _vectorStore.deleteDocument(doc.id);
      }
    }

    if (active.isEmpty) return;

    RagSetupStatus? setup;
    try {
      setup = await getSetupStatus();
    } catch (_) {
      setup = null;
    }
    final canEmbed = setup != null &&
        setup.mode.requiresEmbedding &&
        setup.ready &&
        setup.embeddingModelId != null;

    final needsEmbedding = <UserMemoryEntry>[];
    for (final memory in active) {
      if (memory.embedding == null || memory.embedding!.isEmpty) {
        needsEmbedding.add(memory);
      }
    }

    final generatedById = <String, List<double>>{};
    if (canEmbed && needsEmbedding.isNotEmpty) {
      try {
        final vectors = await _embeddingService.generateEmbeddings(
          needsEmbedding.map((m) => m.fact).toList(growable: false),
          setup.embeddingModelId!,
          batchSize: _embeddingBatchSize,
        );
        for (var i = 0; i < needsEmbedding.length; i++) {
          generatedById[needsEmbedding[i].id] = vectors[i];
        }
      } catch (_) {
        // Fall back to lexical indexing when the embedder is unavailable.
      }
    }

    for (final memory in active) {
      final vector = (memory.embedding != null && memory.embedding!.isNotEmpty)
          ? memory.embedding
          : generatedById[memory.id];
      await _vectorStore.upsertMemory(memory, embedding: vector);
    }
  }

  Future<IngestedDocument> ingestDocument(
    File file, {
    String? projectId,
    IndexingCancellationToken? cancellationToken,
  }) async {
    final setup = await getSetupStatus();
    if (!setup.ready) {
      throw const EmbeddingError(
        'Semantic indexing is not ready. Download the selected embedding '
        'model in Model Store, or switch the Knowledge Base to Keyword mode.',
      );
    }
    final task = await _tasks.create(
      type: BackgroundTaskType.documentIndex,
      title: 'Index ${file.uri.pathSegments.last}',
      phase: 'Validating document',
      source: file.path,
      metadata: {
        'retrievalMode': setup.mode.name,
        if (setup.embeddingModelId != null)
          'embeddingModelId': setup.embeddingModelId,
        if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
      },
    );
    final token = cancellationToken ?? IndexingCancellationToken();
    _activeTokens[task.id] = token;
    String? parsedDocId;
    try {
      token.throwIfCancelled();
      await _tasks.start(task.id, phase: 'Extracting pages and chunks');
      final result = await _ingestionService.ingestFile(
        file,
        isCancelled: () => token.isCancelled,
        onOcrProgress: (done, total) {
          if (token.isCancelled) return;
          unawaited(
            _tasks.report(
              task.id,
              phase: 'Reading scanned pages ($done/$total)',
              completedUnits: done,
              totalUnits: total,
              progress: total == 0 ? null : done / total,
            ),
          );
        },
      );
      token.throwIfCancelled();
      final parsed = result['document'] as IngestedDocument;
      parsedDocId = parsed.id;
      final rawChunks = result['chunks'] as List<DocumentChunk>;
      final doc = IngestedDocument(
        id: parsed.id,
        title: parsed.title,
        filename: parsed.filename,
        totalChunks: parsed.totalChunks,
        sizeBytes: parsed.sizeBytes,
        ingestedAt: parsed.ingestedAt,
        metadata: {
          ...parsed.metadata,
          'retrievalMode': setup.mode.name,
          if (setup.embeddingModelId != null)
            'embeddingModelId': setup.embeddingModelId,
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
        },
      );
      final chunks = rawChunks
          .map(
            (chunk) => DocumentChunk(
              id: chunk.id,
              documentId: chunk.documentId,
              content: chunk.content,
              index: chunk.index,
              metadata: {
                ...chunk.metadata,
                'sourceType': DocumentChunk.sourceTypeDocument,
                'filename': doc.filename,
                'documentTitle': doc.title,
              },
            ),
          )
          .toList(growable: false);
      await _tasks.report(
        task.id,
        phase: setup.mode.requiresEmbedding
            ? 'Creating embeddings'
            : 'Building keyword index',
        completedUnits: 0,
        totalUnits: chunks.length,
      );
      List<List<double>>? embeddings;
      if (setup.mode.requiresEmbedding) {
        final modelId = setup.embeddingModelId!;
        embeddings = await _embeddingService.generateEmbeddings(
          chunks.map((chunk) => chunk.content).toList(growable: false),
          modelId,
          batchSize: _embeddingBatchSize,
          cancellationToken: token,
          onProgress: (completed, total) {
            if (token.isCancelled) return;
            unawaited(
              _tasks.report(
                task.id,
                phase: 'Creating embeddings ($completed/$total)',
                completedUnits: completed,
                totalUnits: total,
                progress: total == 0 ? null : completed / total,
              ),
            );
          },
        );
      }
      token.throwIfCancelled();
      await _tasks.report(task.id, phase: 'Committing local index');
      await _vectorStore.storeDocument(doc, chunks, embeddings);
      await _tasks.complete(
        task.id,
        phase: 'Indexed ${chunks.length} chunks',
        metadata: {'documentId': doc.id, 'chunkCount': chunks.length},
      );
      return doc;
    } on IndexingCancelledError {
      if (parsedDocId != null) {
        await _vectorStore.deleteDocument(parsedDocId);
      }
      await _tasks.cancel(task.id);
      rethrow;
    } catch (error) {
      await _tasks.fail(
        task.id,
        message: 'The document was not added.',
        action: retrievalMode.requiresEmbedding
            ? 'Check the embedding model, then retry the indexing task.'
            : 'Check that the file contains readable text, then retry.',
        details: error.toString(),
      );
      rethrow;
    } finally {
      _activeTokens.remove(task.id);
    }
  }

  /// Idempotently re-indexes an existing document to refresh structure-aware
  /// chunk metadata (Markdown heading paths, CSV row ranges, OCR confidence)
  /// and embeddings without creating duplicate documents or losing project links.
  Future<IngestedDocument> reindexDocument(
    String docId, {
    IndexingCancellationToken? cancellationToken,
  }) async {
    final existing = await _vectorStore.getDocument(docId);
    if (existing == null || existing.isMemory) {
      throw StateError('Document $docId was not found.');
    }
    final setup = await getSetupStatus();
    if (!setup.ready) {
      throw const EmbeddingError(
        'Semantic indexing is not ready. Download the selected embedding '
        'model in Model Store, or switch the Knowledge Base to Keyword mode.',
      );
    }

    final task = await _tasks.create(
      type: BackgroundTaskType.documentIndex,
      title: 'Re-index ${existing.filename}',
      phase: 'Preparing document',
      source: existing.sourcePath ?? existing.id,
      metadata: {
        'documentId': existing.id,
        'reindex': true,
        'retrievalMode': setup.mode.name,
        if (setup.embeddingModelId != null)
          'embeddingModelId': setup.embeddingModelId,
      },
    );
    final token = cancellationToken ?? IndexingCancellationToken();
    _activeTokens[task.id] = token;

    try {
      token.throwIfCancelled();
      await _tasks.start(task.id, phase: 'Rebuilding chunks and metadata');

      late final IngestedDocument rebuiltDoc;
      late final List<DocumentChunk> rawChunks;

      final sourcePath = existing.sourcePath;
      if (sourcePath != null && await File(sourcePath).exists()) {
        final parsed = await _ingestionService.ingestFile(
          File(sourcePath),
          documentIdOverride: existing.id,
          isCancelled: () => token.isCancelled,
          onOcrProgress: (done, total) {
            if (token.isCancelled) return;
            unawaited(
              _tasks.report(
                task.id,
                phase: 'Reading scanned pages ($done/$total)',
                completedUnits: done,
                totalUnits: total,
                progress: total == 0 ? null : done / total,
              ),
            );
          },
        );
        final parsedDoc = parsed['document'] as IngestedDocument;
        rawChunks = parsed['chunks'] as List<DocumentChunk>;
        rebuiltDoc = parsedDoc.copyWith(
          metadata: {
            ...parsedDoc.metadata,
            if (existing.projectId != null) 'projectId': existing.projectId,
            'retrievalMode': setup.mode.name,
            if (setup.embeddingModelId != null)
              'embeddingModelId': setup.embeddingModelId,
          },
        );
      } else {
        final storedChunks = await _vectorStore.getChunksForDocument(docId);
        if (storedChunks.isEmpty) {
          throw const DocumentParseError(
            'No stored text was found to re-index this document.',
          );
        }
        // The file is gone. Joining the stored chunks would lose PDF pages
        // and repeat the overlaps, so they stay as they are.
        rawChunks = storedChunks;
        rebuiltDoc = existing.copyWith(
          totalChunks: rawChunks.length,
          ingestedAt: DateTime.now(),
          metadata: {
            ...existing.metadata,
            'sourceType': DocumentChunk.sourceTypeDocument,
            'retrievalMode': setup.mode.name,
            if (setup.embeddingModelId != null)
              'embeddingModelId': setup.embeddingModelId,
            'schemaVersion': 2,
            'chunkMetadataVersion':
                DocumentIngestionService.currentChunkMetadataVersion,
          },
        );
      }

      token.throwIfCancelled();
      final chunks = rawChunks
          .map(
            (chunk) => DocumentChunk(
              id: chunk.id,
              documentId: existing.id,
              content: chunk.content,
              index: chunk.index,
              metadata: {
                ...chunk.metadata,
                'sourceType': DocumentChunk.sourceTypeDocument,
                'filename': rebuiltDoc.filename,
                'documentTitle': rebuiltDoc.title,
              },
            ),
          )
          .toList(growable: false);

      List<List<double>>? embeddings;
      if (setup.mode.requiresEmbedding) {
        await _tasks.report(
          task.id,
          phase: 'Creating embeddings',
          completedUnits: 0,
          totalUnits: chunks.length,
        );
        embeddings = await _embeddingService.generateEmbeddings(
          chunks.map((chunk) => chunk.content).toList(growable: false),
          setup.embeddingModelId!,
          batchSize: _embeddingBatchSize,
          cancellationToken: token,
          onProgress: (completed, total) {
            if (token.isCancelled) return;
            unawaited(
              _tasks.report(
                task.id,
                phase: 'Creating embeddings ($completed/$total)',
                completedUnits: completed,
                totalUnits: total,
                progress: total == 0 ? null : completed / total,
              ),
            );
          },
        );
      }

      token.throwIfCancelled();
      await _tasks.report(task.id, phase: 'Committing updated index');
      await _vectorStore.replaceDocument(rebuiltDoc, chunks, embeddings);
      await _tasks.complete(
        task.id,
        phase: 'Re-indexed ${chunks.length} chunks',
        metadata: {'documentId': rebuiltDoc.id, 'chunkCount': chunks.length},
      );
      return rebuiltDoc;
    } on IndexingCancelledError {
      await _tasks.cancel(task.id);
      rethrow;
    } catch (error) {
      await _tasks.fail(
        task.id,
        message: 'Re-indexing stopped.',
        action: 'Existing indexed chunks were kept. Retry when ready.',
        details: error.toString(),
      );
      rethrow;
    } finally {
      _activeTokens.remove(task.id);
    }
  }

  /// Idempotently re-indexes stored documents. When [onlyOutdated] is true,
  /// documents already at the current chunk metadata version and active
  /// retrieval configuration are skipped.
  Future<RagReindexSummary> reindexAllDocuments({
    bool onlyOutdated = false,
    IndexingCancellationToken? cancellationToken,
  }) async {
    final setup = await getSetupStatus();
    final documents = await _vectorStore.getAllDocuments();
    var reindexed = 0;
    var skipped = 0;
    var failed = 0;

    for (final doc in documents) {
      cancellationToken?.throwIfCancelled();
      final matchesSetup = doc.metadata['retrievalMode'] == setup.mode.name &&
          (!setup.mode.requiresEmbedding ||
              doc.metadata['embeddingModelId'] == setup.embeddingModelId);
      if (onlyOutdated && !doc.needsMetadataReindex && matchesSetup) {
        skipped++;
        continue;
      }
      try {
        await reindexDocument(doc.id, cancellationToken: cancellationToken);
        reindexed++;
      } on IndexingCancelledError {
        rethrow;
      } catch (_) {
        failed++;
      }
    }

    return RagReindexSummary(
      reindexedCount: reindexed,
      skippedCount: skipped,
      failedCount: failed,
    );
  }

  Future<List<IngestedDocument>> getDocuments() async {
    return await _vectorStore.getAllDocuments();
  }

  Future<void> deleteDocument(String docId) async {
    await _vectorStore.deleteDocument(docId);
  }

  Future<void> setDocumentProjectId(String docId, String? projectId) async {
    await _vectorStore.setDocumentProjectId(docId, projectId);
  }

  Future<RetrievedDocumentContext> retrieveContext(
    String query, {
    int topK = 3,
    String? projectId,
    Set<String>? filterDocIds,
    String? chatModelId,
    RagSearchOptions? optionsOverride,
    RagSourceFilter? sourceFilterOverride,
  }) async {
    final baseOptions = optionsOverride ?? searchOptions;
    final effectiveFilter = sourceFilterOverride ?? baseOptions.sourceFilter;
    final effectiveOptions = baseOptions.copyWith(
      sourceFilter: effectiveFilter,
    );

    final setup = await getSetupStatus();
    final lexicalMemoryFallback =
        !setup.ready && effectiveFilter == RagSourceFilter.memories;
    if (!setup.ready && !lexicalMemoryFallback) {
      throw const EmbeddingError(
        'Retrieval needs the selected embedding model. Open Knowledge Base '
        'setup to download it or switch to Keyword mode.',
      );
    }

    if (effectiveFilter.includesMemories && _memoryService != null) {
      final hasLocalMemories =
          _memoryService!.getMemories(enabledOnly: true).isNotEmpty;
      if (hasLocalMemories && !(await _vectorStore.hasIndexedMemories())) {
        await syncAllMemories(_memoryService);
      }
    }

    Set<String>? effectiveDocIds = filterDocIds;
    var allowMemoriesWithDocFilter = false;
    if (projectId != null && projectId.isNotEmpty) {
      final projectDocs = await _vectorStore.getDocumentsForProject(projectId);
      final scoped = <String>{
        for (final doc in projectDocs) doc.id,
        ...?filterDocIds,
      };
      effectiveDocIds = scoped;
      allowMemoriesWithDocFilter = effectiveFilter.includesMemories;
      if (effectiveDocIds.isEmpty && !allowMemoriesWithDocFilter) {
        return RetrievedDocumentContext(
          const [],
          mode: setup.mode,
          sourceFilter: effectiveFilter,
        );
      }
    }

    final effectiveMode =
        lexicalMemoryFallback ? RagRetrievalMode.keyword : setup.mode;
    final sourceTypes = effectiveFilter == RagSourceFilter.both
        ? null
        : effectiveFilter.sourceTypes;

    final canCallModel = _textGenerator != null &&
        chatModelId != null &&
        chatModelId.trim().isNotEmpty;

    final rewriteActive = effectiveOptions.queryRewriteEnabled && canCallModel;
    final hydeActive = effectiveOptions.hydeEnabled &&
        canCallModel &&
        !asksForExactValue(query);
    final rerankActive = effectiveOptions.rerankingEnabled && canCallModel;

    // Fast, byte-identical path when all optional stages are OFF.
    if (!rewriteActive && !hydeActive && !rerankActive) {
      final results = await _searchOnce(
        queryText: query,
        mode: effectiveMode,
        embeddingModelId: setup.embeddingModelId,
        topK: topK,
        filterDocIds: effectiveDocIds,
        sourceTypes: sourceTypes,
        allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
      );
      return RetrievedDocumentContext(
        results,
        mode: effectiveMode,
        sourceFilter: effectiveFilter,
      );
    }

    String? rewrittenQuery;
    if (rewriteActive) {
      rewrittenQuery = await _rewriteQuery(query, chatModelId);
    }
    String? hydePassage;
    if (hydeActive) {
      hydePassage = await _generateHydePassage(query, chatModelId);
    }

    final candidateTopK =
        rerankActive ? max(topK * 3, topK + 4).clamp(topK, 12) : topK;

    final List<DocumentSearchResult> candidates;
    if (rewrittenQuery == null && hydePassage == null) {
      candidates = await _searchOnce(
        queryText: query,
        mode: effectiveMode,
        embeddingModelId: setup.embeddingModelId,
        topK: candidateTopK,
        filterDocIds: effectiveDocIds,
        sourceTypes: sourceTypes,
        allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
      );
    } else {
      final resultLists = <List<DocumentSearchResult>>[];
      if (rewrittenQuery != null) {
        resultLists.add(
          await _searchOnce(
            queryText: rewrittenQuery,
            mode: effectiveMode,
            embeddingModelId: setup.embeddingModelId,
            topK: candidateTopK,
            filterDocIds: effectiveDocIds,
            sourceTypes: sourceTypes,
            allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
          ),
        );
      }
      if (hydePassage != null) {
        resultLists.add(
          await _searchForHyde(
            hydePassage: hydePassage,
            mode: effectiveMode,
            embeddingModelId: setup.embeddingModelId,
            topK: candidateTopK,
            filterDocIds: effectiveDocIds,
            sourceTypes: sourceTypes,
            allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
          ),
        );
      }
      // Keep the original query in fusion so exact rare terms are never lost.
      if (rewrittenQuery != query) {
        resultLists.add(
          await _searchOnce(
            queryText: query,
            mode: effectiveMode,
            embeddingModelId: setup.embeddingModelId,
            topK: candidateTopK,
            filterDocIds: effectiveDocIds,
            sourceTypes: sourceTypes,
            allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
          ),
        );
      }
      candidates = _fuseCandidateLists(resultLists, topK: candidateTopK);
    }

    var finalResults = candidates;
    var didRerank = false;
    if (rerankActive && candidates.length > 1) {
      final reranked = await _rerankListwise(
        query: query,
        candidates: candidates,
        chatModelId: chatModelId,
      );
      if (reranked != null) {
        finalResults = reranked;
        didRerank = true;
      }
    }

    return RetrievedDocumentContext(
      finalResults.take(topK).toList(growable: false),
      mode: effectiveMode,
      sourceFilter: effectiveFilter,
      rewrittenQuery: rewrittenQuery,
      hydePassage: hydePassage,
      reranked: didRerank,
    );
  }

  Future<List<DocumentSearchResult>> _searchOnce({
    required String queryText,
    required RagRetrievalMode mode,
    required String? embeddingModelId,
    required int topK,
    required Set<String>? filterDocIds,
    required Set<String>? sourceTypes,
    required bool allowMemoriesWithDocFilter,
  }) async {
    if (mode == RagRetrievalMode.keyword) {
      return _vectorStore.searchKeyword(
        queryText: queryText,
        topK: topK,
        filterDocIds: filterDocIds,
        sourceTypes: sourceTypes,
        allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
      );
    }
    final embedding = await _embeddingService.generateEmbedding(
      queryText,
      embeddingModelId!,
    );
    if (mode == RagRetrievalMode.semantic) {
      final semantic = await _vectorStore.searchWithScores(
        embedding,
        topK: topK,
        filterDocIds: filterDocIds,
        sourceTypes: sourceTypes,
        allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
      );
      // Lexical fallback for memory entries that were stored without an embedder.
      if (sourceTypes == null ||
          sourceTypes.contains(DocumentChunk.sourceTypeMemory)) {
        final lexicalMemories = await _vectorStore.searchKeyword(
          queryText: queryText,
          topK: topK,
          filterDocIds: filterDocIds,
          sourceTypes: const {DocumentChunk.sourceTypeMemory},
          allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
        );
        if (lexicalMemories.isNotEmpty) {
          final seen = semantic.map((r) => r.chunk.id).toSet();
          final missing = lexicalMemories
              .where((r) => !seen.contains(r.chunk.id))
              .toList(growable: false);
          if (missing.isNotEmpty) {
            return _fuseCandidateLists([semantic, missing], topK: topK);
          }
        }
      }
      return semantic;
    }
    return _vectorStore.searchHybrid(
      queryText: queryText,
      queryEmbedding: embedding,
      topK: topK,
      filterDocIds: filterDocIds,
      sourceTypes: sourceTypes,
      allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
    );
  }

  Future<List<DocumentSearchResult>> _searchForHyde({
    required String hydePassage,
    required RagRetrievalMode mode,
    required String? embeddingModelId,
    required int topK,
    required Set<String>? filterDocIds,
    required Set<String>? sourceTypes,
    required bool allowMemoriesWithDocFilter,
  }) async {
    if (mode == RagRetrievalMode.keyword) {
      return _vectorStore.searchKeyword(
        queryText: hydePassage,
        topK: topK,
        filterDocIds: filterDocIds,
        sourceTypes: sourceTypes,
        allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
      );
    }
    final embedding = await _embeddingService.generateEmbedding(
      hydePassage,
      embeddingModelId!,
    );
    return _vectorStore.searchWithScores(
      embedding,
      topK: topK,
      filterDocIds: filterDocIds,
      sourceTypes: sourceTypes,
      allowMemoriesWithDocFilter: allowMemoriesWithDocFilter,
    );
  }

  List<DocumentSearchResult> _fuseCandidateLists(
    List<List<DocumentSearchResult>> lists, {
    required int topK,
  }) {
    final nonEmpty = lists.where((list) => list.isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const [];
    if (nonEmpty.length == 1) {
      return nonEmpty.first.take(topK).toList(growable: false);
    }

    final bestById = <String, DocumentSearchResult>{};
    for (final list in nonEmpty) {
      for (final result in list) {
        final existing = bestById[result.chunk.id];
        if (existing == null || result.similarity > existing.similarity) {
          bestById[result.chunk.id] = result;
        }
      }
    }

    final scores = reciprocalRankFusion(
      nonEmpty
          .map((list) => list.map((r) => r.chunk.id).toList(growable: false)),
      k: defaultRrfK,
    );
    final ids = scores.keys.toList(growable: false)
      ..sort((left, right) {
        final byScore = scores[right]!.compareTo(scores[left]!);
        return byScore != 0 ? byScore : left.compareTo(right);
      });

    return ids.take(topK).map((id) {
      final source = bestById[id]!;
      final fused = scores[id]!;
      return DocumentSearchResult(
        source.chunk,
        fused,
        keywordScore: source.keywordScore,
        semanticScore: source.semanticScore,
        fusedScore: fused,
      );
    }).toList(growable: false);
  }

  /// A made-up passage pulls the search away from exact values, so HyDE is
  /// skipped when the question holds a number, a quote or an identifier.
  static bool asksForExactValue(String query) => RegExp(
        r'\d|["“”«»`]|\b\w+[_/\\]\w+|\b[A-Z]{2,}-?\w*\b',
      ).hasMatch(query);

  Future<String?> _rewriteQuery(String query, String chatModelId) async {
    try {
      final raw = await _textGenerator!(
        systemPrompt: PromptComposer.queryRewriteSystemPrompt,
        userPrompt: PromptComposer.buildQueryRewritePrompt(query),
        modelId: chatModelId,
        maxTokens: 96,
      ).timeout(_llmStepTimeout);
      final cleaned = _stripThinking(raw)
          .split('\n')
          .map((line) => line.trim())
          .firstWhere((line) => line.isNotEmpty, orElse: () => '');
      final stripped = cleaned
          .replaceFirst(
              RegExp(r'^(query|search|rewritten)\s*:\s*', caseSensitive: false),
              '')
          .replaceAll(RegExp(r'^["\x27`]+|["\x27`]+$'), '')
          .trim();
      return stripped.isEmpty ? null : stripped;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _generateHydePassage(String query, String chatModelId) async {
    try {
      final raw = await _textGenerator!(
        systemPrompt: PromptComposer.hydeSystemPrompt,
        userPrompt: PromptComposer.buildHydePrompt(query),
        modelId: chatModelId,
        maxTokens: 160,
      ).timeout(_llmStepTimeout);
      final cleaned = _stripThinking(raw).trim();
      return cleaned.isEmpty ? null : cleaned;
    } catch (_) {
      return null;
    }
  }

  Future<List<DocumentSearchResult>?> _rerankListwise({
    required String query,
    required List<DocumentSearchResult> candidates,
    required String chatModelId,
  }) async {
    try {
      final raw = await _textGenerator!(
        systemPrompt: PromptComposer.listwiseRerankSystemPrompt,
        userPrompt: PromptComposer.buildListwiseRerankPrompt(
          query: query,
          passages: candidates
              .map((result) => result.chunk.content)
              .toList(growable: false),
        ),
        modelId: chatModelId,
        maxTokens: 96,
      ).timeout(_llmStepTimeout);
      final order = parseListwiseRanking(raw, candidates.length);
      if (order == null) return null;
      return [
        for (final oneBasedIndex in order) candidates[oneBasedIndex - 1],
      ];
    } catch (_) {
      return null;
    }
  }

  /// Parses a JSON array of 1-based passage indices returned by a listwise
  /// reranker. Returns `null` on any parse error or out-of-range entry so the
  /// caller keeps the original candidate order.
  static List<int>? parseListwiseRanking(String rawOutput, int candidateCount) {
    if (candidateCount <= 0) return null;
    final cleaned = _stripThinking(rawOutput);
    final start = cleaned.indexOf('[');
    if (start < 0) return null;
    final end = cleaned.indexOf(']', start);
    if (end <= start) return null;

    final Object? decoded;
    try {
      decoded = jsonDecode(cleaned.substring(start, end + 1));
    } catch (_) {
      return null;
    }
    if (decoded is! List || decoded.isEmpty) return null;

    final ordered = <int>[];
    final seen = <int>{};
    for (final item in decoded) {
      if (item is! num || item != item.toInt()) return null;
      final index = item.toInt();
      if (index < 1 || index > candidateCount) return null;
      if (seen.add(index)) ordered.add(index);
    }
    if (ordered.isEmpty) return null;
    for (var i = 1; i <= candidateCount; i++) {
      if (seen.add(i)) ordered.add(i);
    }
    return ordered;
  }

  static String _stripThinking(String raw) => raw
      .replaceAll(
        RegExp(
          r'<(think|thought|thinking)>[\s\S]*?(?:</\1>|$)',
          caseSensitive: false,
        ),
        '',
      )
      .trim();

  @Deprecated(
      'Use retrieveContext and pass promptContext to GenerationPipeline.')
  Future<String> augmentPrompt(String originalPrompt, {int topK = 3}) async {
    final context = await retrieveContext(originalPrompt, topK: topK);
    if (context.isEmpty) return originalPrompt;
    return '${context.promptContext}\n\nUser query:\n$originalPrompt';
  }
}

final documentIngestionServiceProvider = Provider<DocumentIngestionService>((
  ref,
) {
  return DocumentIngestionService();
});

final vectorStoreServiceProvider = Provider<VectorStoreService>((ref) {
  return VectorStoreService();
});

final ragServiceProvider = Provider<RAGService>((ref) {
  final factory = ref.watch(inferenceServiceFactoryProvider);
  final service = RAGService(
    ref.watch(documentIngestionServiceProvider),
    ref.watch(embeddingServiceProvider),
    ref.watch(vectorStoreServiceProvider),
    ref.watch(storageServiceProvider),
    ref.watch(backgroundTaskServiceProvider),
    memoryService: LocalMemoryService(),
    textGenerator: ({
      required String systemPrompt,
      required String userPrompt,
      required String modelId,
      int maxTokens = 160,
    }) async {
      final inference = await factory.chooseForModel(modelId);
      final request = ChatRequest(
        modelId: modelId,
        systemPrompt: systemPrompt,
        messages: [ChatRequestMessage(role: 'user', content: userPrompt)],
        temperature: 0.0,
        topP: 0.9,
        topK: 20,
        maxTokens: maxTokens,
        enableThinking: false,
        // The reply itself must never wait for a search step.
        isBackground: true,
      );
      final buffer = StringBuffer();
      final elapsed = Stopwatch()..start();
      await for (final token in inference.chatStream(request)) {
        // The caller stopped waiting; leaving the loop stops the model.
        if (elapsed.elapsed > RAGService.defaultLlmStepTimeout) break;
        if (!token.isThinking) buffer.write(token.text);
      }
      return buffer.toString();
    },
  );
  ref.onDispose(service.detachMemorySync);
  return service;
});
