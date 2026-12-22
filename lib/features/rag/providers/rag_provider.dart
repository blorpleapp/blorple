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
  final RagSearchOptions searchOptions;
  final List<BackgroundTask> tasks;
  final bool lastOperationCancelled;

  RagDocumentsState({
    this.isLoading = false,
    this.documents = const [],
    this.error,
    this.setup,
    this.searchOptions = const RagSearchOptions(),
    this.tasks = const [],
    this.lastOperationCancelled = false,
  });

  int get outdatedDocumentsCount =>
      documents.where((doc) => doc.needsMetadataReindex).length;

  RagDocumentsState copyWith({
    bool? isLoading,
    List<IngestedDocument>? documents,
    String? error,
    RagSetupStatus? setup,
    RagSearchOptions? searchOptions,
    List<BackgroundTask>? tasks,
    bool? lastOperationCancelled,
  }) {
    return RagDocumentsState(
      isLoading: isLoading ?? this.isLoading,
      documents: documents ?? this.documents,
      error: error,
      setup: setup ?? this.setup,
      searchOptions: searchOptions ?? this.searchOptions,
      tasks: tasks ?? this.tasks,
      lastOperationCancelled:
          lastOperationCancelled ?? this.lastOperationCancelled,
    );
  }
}

class RagDocumentsNotifier extends Notifier<RagDocumentsState> {
  late final RAGService _ragService;

  @override
  RagDocumentsState build() {
    _ragService = ref.watch(ragServiceProvider);
    final taskService = ref.watch(backgroundTaskServiceProvider);
    void syncTasks() {
      state = state.copyWith(
        tasks: taskService.snapshot
            .where((task) => task.type == BackgroundTaskType.documentIndex)
            .toList(growable: false),
      );
    }

    taskService.tasks.addListener(syncTasks);
    ref.onDispose(() => taskService.tasks.removeListener(syncTasks));
    Future.microtask(_loadDocuments);
    return RagDocumentsState(
      searchOptions: _ragService.searchOptions,
      tasks: taskService.snapshot
          .where((task) => task.type == BackgroundTaskType.documentIndex)
          .toList(growable: false),
    );
  }

  Future<void> _loadDocuments() async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      lastOperationCancelled: false,
    );
    try {
      final values = await Future.wait([
        _ragService.getDocuments(),
        _ragService.getSetupStatus(),
      ]);
      state = state.copyWith(
        isLoading: false,
        documents: values[0] as List<IngestedDocument>,
        setup: values[1] as RagSetupStatus,
        searchOptions: _ragService.searchOptions,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() => _loadDocuments();

  Future<void> configure({
    required RagRetrievalMode mode,
    String? embeddingModelId,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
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
      await _loadDocuments(); // Reload to get the new list
    } on IndexingCancelledError {
      await _loadDocuments();
      state = state.copyWith(lastOperationCancelled: true, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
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
      state = state.copyWith(isLoading: false, error: e.toString());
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
      state = state.copyWith(isLoading: false, error: e.toString());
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
