import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import '../features/rag/domain/rag_models.dart';
import 'inference_service.dart';

/// Explicit purpose for an embedding request so query- and document-specific
/// instruction prefixes are always chosen intentionally rather than guessed.
enum EmbeddingPurpose {
  query,
  document,

  /// The text as it is, for API clients that add their own prefix.
  raw,
}

/// Applies the model-specific query or document prefix when [modelId] is a
/// known llama.cpp GGUF embedding model. Cactus and remote models receive no
/// prefix.
String applyEmbeddingPrefix(
  String text,
  String modelId,
  EmbeddingPurpose purpose,
) {
  final option = embeddingModelById(modelId);
  if (option == null || option.runtime != EmbeddingModelRuntime.llamaCpp) {
    return text;
  }
  final prefix = switch (purpose) {
    EmbeddingPurpose.query => option.queryPrefix,
    EmbeddingPurpose.document => option.documentPrefix,
    EmbeddingPurpose.raw => '',
  };
  if (prefix.isEmpty) return text;
  return '$prefix$text';
}

/// Throws a clear [InferenceError] when [vector] is empty or does not match
/// the expected vector dimension for [modelId] in [supportedEmbeddingModels].
void validateEmbeddingDimension(List<double> vector, String modelId) {
  if (vector.isEmpty) {
    throw InferenceError(
        'Embedding model "$modelId" returned an empty vector.');
  }
  final option = embeddingModelById(modelId);
  final expected = option?.dimension;
  if (expected != null && vector.length != expected) {
    throw InferenceError(
      'Embedding model "${option!.name}" returned ${vector.length} dimensions, '
      'expected $expected.',
    );
  }
}

class IndexingCancelledError implements Exception {
  final String message;
  const IndexingCancelledError([
    this.message = 'Document indexing was cancelled.',
  ]);

  @override
  String toString() => message;
}

class IndexingCancellationToken {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }

  void throwIfCancelled() {
    if (_isCancelled) {
      throw const IndexingCancelledError();
    }
  }
}

class EmbeddingService {
  static const int defaultBatchSize = 8;

  final Ref? ref;
  final Future<InferenceService> Function(String modelId)? _resolveService;
  final Future<bool> Function(String modelId)? _isModelInstalledOverride;

  EmbeddingService(this.ref)
      : _resolveService = null,
        _isModelInstalledOverride = null;

  EmbeddingService.custom({
    required Future<InferenceService> Function(String modelId) resolveService,
    Future<bool> Function(String modelId)? isModelInstalled,
  })  : ref = null,
        _resolveService = resolveService,
        _isModelInstalledOverride = isModelInstalled;

  Future<InferenceService> _serviceFor(String modelId) async {
    final resolver = _resolveService;
    if (resolver != null) return resolver(modelId);
    final inferenceFactory = ref!.read(inferenceServiceFactoryProvider);
    return inferenceFactory.chooseForModel(modelId);
  }

  Future<bool> isModelInstalled(String modelId) async {
    final override = _isModelInstalledOverride;
    if (override != null) return override(modelId);
    final inferenceFactory = ref!.read(inferenceServiceFactoryProvider);
    final models = await inferenceFactory.local().listModels();
    return models.any((model) => model.id == modelId && model.isDownloaded);
  }

  /// Consumes any low-memory notice emitted by the dedicated embedding runner.
  String? takeMemoryNotice() {
    final currentRef = ref;
    if (currentRef == null) return null;
    return currentRef
        .read(inferenceServiceFactoryProvider)
        .embeddingRunner()
        .takeMemoryNotice();
  }

  Future<List<double>> generateEmbedding(
    String text,
    String modelId, {
    required EmbeddingPurpose purpose,
  }) async {
    final service = await _serviceFor(modelId);
    final prefixed = applyEmbeddingPrefix(text, modelId, purpose);
    final vector = await service.generateEmbeddings(prefixed, modelId);
    validateEmbeddingDimension(vector, modelId);
    return vector;
  }

  /// Generates embeddings in batches when the active runtime implements
  /// [BatchEmbeddingSupport], falling back automatically to one-at-a-time
  /// embedding whenever batching is unsupported or fails. Checks
  /// [cancellationToken] before each batch/item and reports chunk progress.
  Future<List<List<double>>> generateEmbeddings(
    List<String> texts,
    String modelId, {
    required EmbeddingPurpose purpose,
    int batchSize = defaultBatchSize,
    void Function(int completed, int total)? onProgress,
    IndexingCancellationToken? cancellationToken,
  }) async {
    if (texts.isEmpty) return const [];
    cancellationToken?.throwIfCancelled();

    final effectiveBatchSize = batchSize < 1 ? 1 : batchSize;
    final service = await _serviceFor(modelId);
    var allowBatch = service is BatchEmbeddingSupport;
    final results = <List<double>>[];

    for (var start = 0; start < texts.length; start += effectiveBatchSize) {
      cancellationToken?.throwIfCancelled();
      final end = (start + effectiveBatchSize).clamp(0, texts.length);
      final slice = [
        for (final text in texts.sublist(start, end))
          applyEmbeddingPrefix(text, modelId, purpose),
      ];

      if (allowBatch && slice.length > 1 && service is BatchEmbeddingSupport) {
        List<List<double>>? vectors;
        try {
          vectors =
              await (service as BatchEmbeddingSupport).generateEmbeddingsBatch(
            slice,
            modelId,
          );
          cancellationToken?.throwIfCancelled();
        } on IndexingCancelledError {
          rethrow;
        } on InsufficientMemoryError {
          rethrow;
        } on ModelCorruptedError {
          rethrow;
        } on ModelFormatUnsupportedError {
          rethrow;
        } catch (_) {
          // Batch API unavailable or failed on this backend: fall back cleanly.
          allowBatch = false;
          vectors = null;
        }
        if (vectors != null) {
          if (vectors.length == slice.length &&
              vectors.every((vector) => vector.isNotEmpty)) {
            for (final vector in vectors) {
              validateEmbeddingDimension(vector, modelId);
            }
            results.addAll(vectors);
            onProgress?.call(results.length, texts.length);
            continue;
          }
          // Malformed batch output: fall back to one at a time.
          allowBatch = false;
        }
      }

      for (final text in slice) {
        cancellationToken?.throwIfCancelled();
        final vector = await service.generateEmbeddings(text, modelId);
        cancellationToken?.throwIfCancelled();
        validateEmbeddingDimension(vector, modelId);
        results.add(vector);
        onProgress?.call(results.length, texts.length);
      }
    }

    return results;
  }
}

final embeddingServiceProvider = Provider<EmbeddingService>((ref) {
  return EmbeddingService(ref);
});
