import 'inference_service.dart';
import 'llama_cpp_inference_service.dart';
import '../features/rag/domain/rag_models.dart';
import 'llama_embedding_runner.dart';
import 'model_storage_service.dart';

/// Which on-device runtime serves a model.
enum LocalRuntime { llamaCpp, liteRtLm }

/// One local `InferenceService` over all on-device runtimes.
///
/// GGUF models run through llama.cpp and `.litertlm` bundles run through
/// LiteRT-LM (with Android GPU/NPU delegates) via `llamadart`'s unified
/// `NativeAutoBackend`.
/// GGUF embedding models run through a dedicated [LlamaEmbeddingRunner] so a
/// search never unloads the active chat model.
class LocalRuntimeRouter
    implements InferenceService, BackgroundPreemptible, BatchEmbeddingSupport {
  final LlamaCppInferenceService llama;
  final LlamaEmbeddingRunner? embeddingRunner;
  final ModelStorageService _storage;

  LocalRuntimeRouter({
    required this.llama,
    this.embeddingRunner,
    ModelStorageService? storage,
  }) : _storage = storage ?? ModelStorageService.instance;

  @override
  Future<bool> isAvailable() => llama.isAvailable();

  @override
  Future<List<LLMModel>> listModels() => llama.listModels();

  /// Which runtime owns [modelId], or null when neither has it installed.
  Future<LocalRuntime?> runtimeFor(String modelId) async {
    final location = await llama.findLocation(modelId);
    if (location != null) {
      return location.isLiteRtLm
          ? LocalRuntime.liteRtLm
          : LocalRuntime.llamaCpp;
    }
    final lower = modelId.toLowerCase();
    final gguf = await llama.listModels();
    if (gguf.any(
        (model) => model.id == modelId || model.id.toLowerCase() == lower)) {
      return LocalRuntime.llamaCpp;
    }
    return null;
  }

  @override
  Future<void> cancelBackgroundGeneration() =>
      llama.cancelBackgroundGeneration();

  @override
  void addBackgroundPreemptListener(void Function() listener) =>
      llama.addBackgroundPreemptListener(listener);

  @override
  void removeBackgroundPreemptListener(void Function() listener) =>
      llama.removeBackgroundPreemptListener(listener);

  Future<InferenceService> _serviceFor(
    String modelId, {
    bool isBackground = false,
  }) async {
    if (!isBackground) await cancelBackgroundGeneration();
    if (await runtimeFor(modelId) != null) return llama;
    if (isBackground) {
      throw const InferenceCancelledError(
        'Model unavailable for background generation.',
      );
    }
    await throwIfRetired(modelId);
    throw const InferenceError(
      'This model is not installed on the device. Download it from the '
      'Model Store first.',
    );
  }

  /// Says it plainly when [modelId] is a folder in the format of the engine
  /// that Blorple no longer ships.
  Future<void> throwIfRetired(String modelId) async {
    if (!await _storage.isRetiredModel(modelId)) return;
    throw const ModelFormatUnsupportedError(
      'This model uses an old format that Blorple no longer runs. Delete it '
      'in the Model Store and download a current model.',
    );
  }

  @override
  Future<void> loadModel(String modelId, {ProgressCallback? onProgress}) async {
    final service = await _serviceFor(modelId);
    await service.loadModel(modelId, onProgress: onProgress);
  }

  @override
  Future<void> unloadModel(String modelId) async {
    await cancelBackgroundGeneration();
    await llama.unloadModel(modelId);
  }

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    final service = await _serviceFor(
      request.modelId,
      isBackground: request.isBackground,
    );
    yield* service.chatStream(request);
  }

  /// A chat model asked for embeddings stays in the chat engine: loading it a
  /// second time would double its memory.
  Future<LlamaEmbeddingRunner?> _embeddingRunnerFor(String modelId) async {
    if (embeddingModelById(modelId) == null) return null;
    return await runtimeFor(modelId) == LocalRuntime.llamaCpp
        ? embeddingRunner
        : null;
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async {
    final runner = await _embeddingRunnerFor(modelId);
    if (runner != null) return runner.embed(text, modelId);
    final service = await _serviceFor(modelId);
    return service.generateEmbeddings(text, modelId);
  }

  @override
  Future<List<List<double>>> generateEmbeddingsBatch(
    List<String> texts,
    String modelId,
  ) async {
    if (texts.isEmpty) return const [];
    final runner = await _embeddingRunnerFor(modelId);
    if (runner != null) return runner.embedBatch(texts, modelId);
    final service = await _serviceFor(modelId);
    if (service is BatchEmbeddingSupport) {
      return (service as BatchEmbeddingSupport).generateEmbeddingsBatch(
        texts,
        modelId,
      );
    }
    return [
      for (final text in texts) await service.generateEmbeddings(text, modelId),
    ];
  }

  @override
  Future<InferenceMetrics> getMetrics() => llama.getMetrics();
}
