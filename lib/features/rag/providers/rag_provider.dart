import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/domain/background_task.dart';
import '../../../core/providers.dart';
import '../../../services/embedding_service.dart';
import '../../../services/rag_service.dart';
import '../domain/document.dart';
import '../domain/rag_models.dart';

class RagDocumentsState {
  final bool isLoading;
  final List<IngestedDocument> documents;
  final String? error;
  final RagSetupStatus? setup;
  final Set<String> installedEmbeddingModelIds;
  final RagSearchOptions searchOptions;
  final List<BackgroundTask> tasks;
  final bool lastOperationCancelled;
  final int connectionsCount;
  final bool connectionsFull;

  /// Connections are on, but the chosen chat model is not on this device.
  final bool connectionsNeedModel;
  final bool connectionsWaiting;
  final String? embedderError;

  RagDocumentsState({
    this.isLoading = false,
    this.documents = const [],
    this.error,
    this.setup,
    this.installedEmbeddingModelIds = const {},
    this.searchOptions = const RagSearchOptions(),
    this.tasks = const [],
    this.lastOperationCancelled = false,
    this.connectionsCount = 0,
    this.connectionsFull = false,
    this.connectionsNeedModel = false,
    this.connectionsWaiting = false,
    this.embedderError,
  });

  /// Documents that need re-indexing due to either a switched embedding model
  /// or outdated chunk metadata.
  int get outdatedDocumentsCount {
    final activeSetup = setup;
    final requiresEmbedding = activeSetup?.mode.requiresEmbedding ?? false;
    final activeModelId = activeSetup?.embeddingModelId;
    return documents
        .where(
          (doc) => doc.needsReindexFor(
            requiresEmbedding: requiresEmbedding,
            activeEmbeddingModelId: activeModelId,
          ),
        )
        .length;
  }

  /// Embedding models to show in the picker: the offered ones, plus any other
  /// that is installed or selected.
  List<EmbeddingModelOption> get availableEmbeddingModels => [
        for (final model in supportedEmbeddingModels)
          if (model.offeredForNewDownloads ||
              installedEmbeddingModelIds.contains(model.id) ||
              setup?.embeddingModelId == model.id)
            model,
      ];

  RagDocumentsState copyWith({
    bool? isLoading,
    List<IngestedDocument>? documents,
    String? error,
    RagSetupStatus? setup,
    Set<String>? installedEmbeddingModelIds,
    RagSearchOptions? searchOptions,
    List<BackgroundTask>? tasks,
    bool? lastOperationCancelled,
    int? connectionsCount,
    bool? connectionsFull,
    bool? connectionsNeedModel,
    bool? connectionsWaiting,
    String? embedderError,
    bool clearEmbedderError = false,
  }) {
    return RagDocumentsState(
      isLoading: isLoading ?? this.isLoading,
      documents: documents ?? this.documents,
      error: error,
      setup: setup ?? this.setup,
      installedEmbeddingModelIds:
          installedEmbeddingModelIds ?? this.installedEmbeddingModelIds,
      searchOptions: searchOptions ?? this.searchOptions,
      tasks: tasks ?? this.tasks,
      lastOperationCancelled:
          lastOperationCancelled ?? this.lastOperationCancelled,
      connectionsCount: connectionsCount ?? this.connectionsCount,
      connectionsFull: connectionsFull ?? this.connectionsFull,
      connectionsNeedModel: connectionsNeedModel ?? this.connectionsNeedModel,
      connectionsWaiting: connectionsWaiting ?? this.connectionsWaiting,
      embedderError:
          clearEmbedderError ? null : (embedderError ?? this.embedderError),
    );
  }
}

class RagDocumentsNotifier extends Notifier<RagDocumentsState> {
  late final RAGService _ragService;
  bool _disposed = false;

  @override
  RagDocumentsState build() {
    _disposed = false;
    _ragService = ref.watch(ragServiceProvider);
    final taskService = ref.watch(backgroundTaskServiceProvider);
    void syncTasks() {
      if (_disposed) return;
      state = state.copyWith(
        tasks: taskService.snapshot
            .where((task) => task.type == BackgroundTaskType.documentIndex)
            .toList(growable: false),
      );
      unawaited(_refreshConnectionsStats());
    }

    void syncWaiting() {
      if (_disposed) return;
      state = state.copyWith(
        connectionsWaiting: _ragService.connectionsWaiting.value,
      );
    }

    taskService.tasks.addListener(syncTasks);
    _ragService.connectionsWaiting.addListener(syncWaiting);
    ref.onDispose(() {
      _disposed = true;
      taskService.tasks.removeListener(syncTasks);
      _ragService.connectionsWaiting.removeListener(syncWaiting);
    });
    Future.microtask(() async {
      await _loadDocuments();
      // Goes on with what an earlier run had to leave.
      if (!_disposed) _ragService.scheduleConnectionsExtraction();
    });
    return RagDocumentsState(
      searchOptions: _ragService.searchOptions,
      connectionsWaiting: _ragService.connectionsWaiting.value,
      tasks: taskService.snapshot
          .where((task) => task.type == BackgroundTaskType.documentIndex)
          .toList(growable: false),
    );
  }

  Future<void> _refreshConnectionsStats() async {
    try {
      final count = await _ragService.getConnectionsCount();
      final full = await _ragService.isConnectionsFull();
      final needsModel = await _ragService.connectionsNeedOnDeviceModel();
      if (_disposed) return;
      if (state.connectionsCount != count ||
          state.connectionsFull != full ||
          state.connectionsNeedModel != needsModel) {
        state = state.copyWith(
          connectionsCount: count,
          connectionsFull: full,
          connectionsNeedModel: needsModel,
        );
      }
    } catch (_) {}
  }

  Future<void> _loadDocuments() async {
    if (_disposed) return;
    state = state.copyWith(
      isLoading: true,
      error: null,
      lastOperationCancelled: false,
    );
    try {
      final values = await Future.wait<Object?>([
        _ragService.getDocuments(),
        _ragService.getSetupStatus(),
        _ragService.getInstalledEmbeddingModelIds(),
        _ragService.getConnectionsCount(),
        _ragService.isConnectionsFull(),
        _ragService.connectionsNeedOnDeviceModel(),
      ]);
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        documents: values[0] as List<IngestedDocument>,
        setup: values[1] as RagSetupStatus,
        installedEmbeddingModelIds: values[2] as Set<String>,
        connectionsCount: values[3] as int,
        connectionsFull: values[4] as bool,
        connectionsNeedModel: values[5] as bool,
        embedderError: _ragService.lastEmbedderError,
        clearEmbedderError: _ragService.lastEmbedderError == null,
        searchOptions: _ragService.searchOptions,
      );
    } catch (e) {
      if (_disposed) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() => _loadDocuments();

  Future<void> configure({
    required RagRetrievalMode mode,
    String? embeddingModelId,
  }) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      clearEmbedderError: true,
    );
    try {
      await _ragService.configure(
        mode: mode,
        embeddingModelId: embeddingModelId,
      );
      await _loadDocuments();
    } catch (error) {
      state = state.copyWith(isLoading: false, error: error.toString());
    }
  }

  Future<void> updateSearchOptions(RagSearchOptions options) async {
    state = state.copyWith(searchOptions: options, error: null);
    try {
      await _ragService.configureSearchOptions(options);
      await _refreshConnectionsStats();
    } catch (error) {
      state = state.copyWith(error: error.toString());
    }
  }

  Future<void> ingestFile(File file) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      lastOperationCancelled: false,
    );
    try {
      await _ragService.ingestDocument(file);
      await _loadDocuments();
    } on IndexingCancelledError {
      await _loadDocuments();
      state = state.copyWith(lastOperationCancelled: true, error: null);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        embedderError: _ragService.lastEmbedderError,
      );
    }
  }

  Future<void> cancelTask(String taskId) async {
    try {
      await _ragService.cancelIndexingTask(taskId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> reindexDocument(String docId) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      lastOperationCancelled: false,
    );
    try {
      await _ragService.reindexDocument(docId);
      await _loadDocuments();
    } on IndexingCancelledError {
      await _loadDocuments();
      state = state.copyWith(lastOperationCancelled: true, error: null);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        embedderError: _ragService.lastEmbedderError,
      );
    }
  }

  Future<RagReindexSummary?> reindexAllDocuments({
    bool onlyOutdated = false,
  }) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      lastOperationCancelled: false,
    );
    try {
      final summary = await _ragService.reindexAllDocuments(
        onlyOutdated: onlyOutdated,
      );
      await _loadDocuments();
      return summary;
    } on IndexingCancelledError {
      await _loadDocuments();
      state = state.copyWith(lastOperationCancelled: true, error: null);
      return null;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        embedderError: _ragService.lastEmbedderError,
      );
      return null;
    }
  }

  Future<void> deleteDocument(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _ragService.deleteDocument(id);
      await _loadDocuments();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final ragDocumentsProvider =
    NotifierProvider<RagDocumentsNotifier, RagDocumentsState>(
  RagDocumentsNotifier.new,
);
