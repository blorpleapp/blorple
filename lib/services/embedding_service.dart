import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import 'inference_service.dart';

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

  Future<List<double>> generateEmbedding(String text, String modelId) async {
    final service = await _serviceFor(modelId);
    return await service.generateEmbeddings(text, modelId);
  }

  /// Generates embeddings in batches when the active runtime implements
  /// [BatchEmbeddingSupport], falling back automatically to one-at-a-time
  /// embedding whenever batching is unsupported or fails. Checks
  /// [cancellationToken] before each batch/item and reports chunk progress.
  Future<List<List<double>>> generateEmbeddings(
    List<String> texts,
    String modelId, {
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
      final slice = texts.sublist(start, end);

      if (allowBatch && slice.length > 1 && service is BatchEmbeddingSupport) {
        try {
          final vectors =
              await (service as BatchEmbeddingSupport).generateEmbeddingsBatch(
            slice,
            modelId,
          );
          cancellationToken?.throwIfCancelled();
          if (vectors.length == slice.length &&
              vectors.every((vector) => vector.isNotEmpty)) {
            results.addAll(vectors);
            onProgress?.call(results.length, texts.length);
            continue;
          }
          // Malformed batch output: fall back to one at a time.
          allowBatch = false;
        } on IndexingCancelledError {
          rethrow;
        } catch (_) {
          // Batch API unavailable or failed on this backend: fall back cleanly.
          allowBatch = false;
        }
      }

      for (final text in slice) {
        cancellationToken?.throwIfCancelled();
        final vector = await service.generateEmbeddings(text, modelId);
        cancellationToken?.throwIfCancelled();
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
