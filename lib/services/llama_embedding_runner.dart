import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:llamadart/llamadart.dart';

import '../features/rag/domain/rag_models.dart';
import 'device_model_fit_service.dart';
import 'device_spec_service.dart';
import 'error_log_service.dart';
import 'inference_service.dart';
import 'llama_cpp_inference_service.dart';
import 'memory_estimator.dart';

/// Minimal engine contract for [LlamaEmbeddingRunner] so tests can inject a
/// fake engine without native llama.cpp libraries.
abstract interface class EmbeddingEngineHandle {
  Future<List<double>> embed(String text, {bool normalize = true});
  Future<List<List<double>>> embedBatch(
    List<String> texts, {
    bool normalize = true,
  });
  Future<int> getTokenCount(String text);
  Future<void> dispose();
}

class _LlamaEngineEmbeddingHandle implements EmbeddingEngineHandle {
  final LlamaEngine _engine;

  _LlamaEngineEmbeddingHandle(this._engine);

  @override
  Future<List<double>> embed(String text, {bool normalize = true}) =>
      _engine.embed(text, normalize: normalize);

  @override
  Future<List<List<double>>> embedBatch(
    List<String> texts, {
    bool normalize = true,
  }) =>
      _engine.embedBatch(texts, normalize: normalize);

  @override
  Future<int> getTokenCount(String text) => _engine.getTokenCount(text);

  @override
  Future<void> dispose() => _engine.dispose();
}

typedef EmbeddingEngineLoader = Future<EmbeddingEngineHandle> Function(
  String modelPath,
  int contextSize,
);

typedef EmbeddingTimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

/// Dedicated llama.cpp runner for GGUF embedding models.
///
/// Keeps its own small CPU [LlamaEngine] so document search never unloads the
/// active chat model unless device memory is too low for both. Calls are
/// serialized, text longer than the model's token limit is truncated by tokens,
/// vector dimensions are checked against [supportedEmbeddingModels], and the
/// engine is freed after [idleTimeout] (60 s) or on memory pressure.
class LlamaEmbeddingRunner {
  static const Duration defaultIdleTimeout = Duration(seconds: 60);
  static const int defaultContextSize = 512;

  final Future<GgufModelLocation?> Function(String modelId) _locateModel;
  final EmbeddingEngineLoader _loadEngine;
  final Duration idleTimeout;
  final DateTime Function() _now;
  final EmbeddingTimerFactory _createTimer;
  final Future<DeviceHardwareProfile> Function()? _readHardwareProfile;
  final bool Function()? _isChatModelLoaded;
  final int? Function()? _loadedChatModelBytes;
  final int Function()? _loadedChatContextSize;

  /// Returns false when the chat model is busy and has to stay.
  final Future<bool> Function()? _unloadChatModel;
  final void Function(String notice)? _onMemoryNotice;
  final ErrorLogService? _errorLogService;

  EmbeddingEngineHandle? _engine;
  String? _loadedModelId;
  int _loadedContextSize = defaultContextSize;
  DateTime? _lastUsedAt;
  Timer? _idleTimer;
  Future<void> _serial = Future<void>.value();
  String? _lastMemoryNotice;

  LlamaEmbeddingRunner({
    required Future<GgufModelLocation?> Function(String modelId) locateModel,
    EmbeddingEngineLoader? loadEngine,
    this.idleTimeout = defaultIdleTimeout,
    DateTime Function()? now,
    EmbeddingTimerFactory? createTimer,
    Future<DeviceHardwareProfile> Function()? readHardwareProfile,
    bool Function()? isChatModelLoaded,
    int? Function()? loadedChatModelBytes,
    int Function()? loadedChatContextSize,
    Future<bool> Function()? unloadChatModel,
    void Function(String notice)? onMemoryNotice,
    ErrorLogService? errorLogService,
  })  : _locateModel = locateModel,
        _loadEngine = loadEngine ?? _defaultEngineLoader,
        _now = now ?? DateTime.now,
        _createTimer = createTimer ?? Timer.new,
        _readHardwareProfile = readHardwareProfile,
        _isChatModelLoaded = isChatModelLoaded,
        _loadedChatModelBytes = loadedChatModelBytes,
        _loadedChatContextSize = loadedChatContextSize,
        _unloadChatModel = unloadChatModel,
        _onMemoryNotice = onMemoryNotice,
        _errorLogService = errorLogService;

  bool get isLoaded => _engine != null;
  String? get loadedModelId => _loadedModelId;
  int get loadedContextSize => _loadedContextSize;
  String? get lastMemoryNotice => _lastMemoryNotice;

  /// Consumes and clears the most recent low-memory notice, if any.
  String? takeMemoryNotice() {
    final notice = _lastMemoryNotice;
    _lastMemoryNotice = null;
    return notice;
  }

  static Future<EmbeddingEngineHandle> _defaultEngineLoader(
    String modelPath,
    int contextSize,
  ) async {
    final engine = await LlamaEngine.load(
      LlamaModel(ModelSource.path(modelPath)),
      params: LlamaCppModelParams(
        contextSize: contextSize,
        device: ComputeDevice.cpu,
        gpuLayers: 0,
        batchSize: contextSize,
        microBatchSize: contextSize,
        maxParallelSequences: 1,
      ),
    );
    return _LlamaEngineEmbeddingHandle(engine);
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _serial = _serial.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<List<double>> embed(String text, String modelId) async {
    final vectors = await embedBatch([text], modelId);
    return vectors.first;
  }

  Future<List<List<double>>> embedBatch(
    List<String> texts,
    String modelId,
  ) {
    if (texts.isEmpty) return Future.value(const []);
    return _serialized(() => _embedBatchInternal(texts, modelId));
  }

  Future<List<List<double>>> _embedBatchInternal(
    List<String> texts,
    String modelId,
  ) async {
    _cancelIdleTimer();
    final option = embeddingModelById(modelId);
    final maxTokens = option?.maxTokens ?? defaultContextSize;
    final expectedDim = option?.dimension;
    var releaseAfterCall = false;

    try {
      releaseAfterCall = await _ensureLoaded(
        modelId,
        contextSize: maxTokens,
        option: option,
      );
      final engine = _engine;
      if (engine == null) {
        throw InferenceError('Embedding model "$modelId" failed to load.');
      }

      var tokenLimit = maxTokens;
      List<List<double>>? vectors;
      Object? lastTooLongError;

      for (var attempt = 0; attempt < 4; attempt++) {
        final prepared = <String>[
          for (final text in texts)
            await _truncateToTokenLimit(engine, text, tokenLimit),
        ];
        try {
          if (prepared.length == 1) {
            vectors = [await engine.embed(prepared.first, normalize: true)];
          } else {
            vectors = await engine.embedBatch(prepared, normalize: true);
          }
          break;
        } catch (error) {
          if (!_isInputTooLongError(error) || tokenLimit <= 16) rethrow;
          lastTooLongError = error;
          // Special tokens (BOS/EOS) or micro-batch overhead exceeded the raw
          // count: trim further and retry instead of rejecting the text.
          final step = attempt == 0
              ? 4
              : (tokenLimit * 0.15).ceil().clamp(4, tokenLimit - 16);
          tokenLimit = (tokenLimit - step).clamp(16, tokenLimit - 1);
        }
      }

      if (vectors == null) {
        throw InferenceError(
          'Embedding input could not fit within $maxTokens tokens.',
          lastTooLongError,
        );
      }

      if (vectors.length != texts.length) {
        throw InferenceError(
          'Embedding model "$modelId" returned ${vectors.length} vectors for '
          '${texts.length} inputs.',
        );
      }

      for (final vector in vectors) {
        if (vector.isEmpty) {
          throw InferenceError(
            'Embedding model "$modelId" returned an empty vector.',
          );
        }
        if (expectedDim != null && vector.length != expectedDim) {
          throw InferenceError(
            'Embedding model "${option!.name}" returned ${vector.length} '
            'dimensions, expected $expectedDim.',
          );
        }
      }

      return vectors;
    } on InferenceException {
      rethrow;
    } catch (error, stackTrace) {
      await _errorLogService?.logError(
        category: ErrorCategory.inference,
        message: 'GGUF embedding failed',
        details: 'Model: $modelId\n$error',
        stackTrace: stackTrace.toString(),
        suggestedFix:
            'Verify or re-download the embedding model in Model Store.',
      );
      throw InferenceError(
        'Embedding model "$modelId" failed to generate embeddings.',
        error,
      );
    } finally {
      if (releaseAfterCall) {
        await _disposeEngine();
      } else if (_engine != null) {
        _lastUsedAt = _now();
        _armIdleTimer();
      }
    }
  }

  /// Ensures [modelId] is loaded in the dedicated engine. Returns `true` when
  /// memory was too tight to keep both chat and embedder resident, so the
  /// caller should unload the embedder immediately after finishing.
  Future<bool> _ensureLoaded(
    String modelId, {
    required int contextSize,
    required EmbeddingModelOption? option,
  }) async {
    if (_engine != null &&
        _loadedModelId?.toLowerCase() == modelId.toLowerCase() &&
        _loadedContextSize == contextSize) {
      return false;
    }

    final location = await _locateModel(modelId);
    if (location == null) {
      throw InferenceError(
        'Embedding model "${option?.name ?? modelId}" is not installed.',
      );
    }
    if (location.isLiteRtLm) {
      throw const ModelFormatUnsupportedError(
        'LiteRT-LM bundles are not supported by the llama.cpp embedding runner.',
      );
    }

    var freedChatForLowMemory = false;
    final profileReader = _readHardwareProfile;
    if (profileReader != null) {
      try {
        final profile = await profileReader();
        final embedderBytes = option?.sizeBytes ?? location.totalBytes;
        final fitService = const DeviceModelFitService();
        final fit = fitService.evaluate(
          profile: profile,
          modelName: option?.name ?? modelId,
          modelId: modelId,
          filePath: location.file.path,
          modelBytes: embedderBytes,
          contextSize: contextSize,
          cacheTypeK: KvCacheType.f16,
          cacheTypeV: KvCacheType.f16,
        );
        if (fit.isBlocked) {
          throw InsufficientMemoryError(
            'Not enough memory on this device to load '
            '${option?.name ?? modelId}.',
          );
        }

        if (_isChatModelLoaded?.call() == true) {
          final embedderEst = const RuntimeMemoryEstimator().estimate(
            modelBytes: embedderBytes,
            contextSize: contextSize,
            device: profile,
            cacheTypeK: KvCacheType.f16,
            cacheTypeV: KvCacheType.f16,
          );
          final chatBytes = _loadedChatModelBytes?.call() ?? 0;
          final chatCtx = _loadedChatContextSize?.call() ?? 4096;
          final chatEst = const RuntimeMemoryEstimator().estimate(
            modelBytes: chatBytes,
            contextSize: chatCtx,
            device: profile,
            cacheTypeK: KvCacheType.q8_0,
            cacheTypeV: KvCacheType.q8_0,
          );
          final availRam = profile.availableRamGB;
          final totalRam = profile.totalRamGB;
          final tier = DeviceMemoryTier.fromTotalRamGb(totalRam);
          final safeBudget = (totalRam != null && totalRam > 0)
              ? totalRam * tier.maxTotalRamShare
              : null;

          final tooTightByAvailable = availRam != null &&
              availRam > 0 &&
              embedderEst.totalGb * 1.25 > availRam;
          final tooTightCombined = safeBudget != null &&
              chatBytes > 0 &&
              (chatEst.totalGb + embedderEst.totalGb) > safeBudget;

          if (tooTightByAvailable || tooTightCombined) {
            if (await _unloadChatModel?.call() != true) {
              throw const InsufficientMemoryError(
                'Not enough free memory to search by meaning while a reply is '
                'being written.',
              );
            }
            freedChatForLowMemory = true;
            const notice =
                'Memory was too low to keep both models loaded; freed the chat '
                'model briefly to run document search.';
            _lastMemoryNotice = notice;
            _onMemoryNotice?.call(notice);
          }
        }
      } on InsufficientMemoryError {
        rethrow;
      } catch (_) {
        // Hardware probing errors must not block embeddings on working devices.
      }
    }

    await _disposeEngine();
    _engine = await _loadEngine(location.file.path, contextSize);
    _loadedModelId = modelId;
    _loadedContextSize = contextSize;
    _lastUsedAt = _now();
    return freedChatForLowMemory;
  }

  /// Truncates [text] so its token count is at most [maxTokens], using binary
  /// search over [EmbeddingEngineHandle.getTokenCount] without splitting
  /// UTF-16 surrogate pairs.
  Future<String> _truncateToTokenLimit(
    EmbeddingEngineHandle engine,
    String text,
    int maxTokens,
  ) async {
    if (text.isEmpty || maxTokens <= 0) return '';
    final fullCount = await engine.getTokenCount(text);
    if (fullCount <= maxTokens) return text;

    var low = 0;
    var high = text.length;
    var best = 0;

    while (low <= high) {
      final mid = (low + high) >> 1;
      final cut = _safeUtf16Cut(text, mid);
      if (cut == 0) {
        low = mid + 1;
        continue;
      }
      final candidate = text.substring(0, cut);
      final count = await engine.getTokenCount(candidate);
      if (count <= maxTokens) {
        if (cut > best) best = cut;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }

    if (best == 0) return '';
    return text.substring(0, best).trimRight();
  }

  /// Avoids cutting in the middle of a UTF-16 surrogate pair.
  static int _safeUtf16Cut(String text, int index) {
    if (index <= 0) return 0;
    if (index >= text.length) return text.length;
    final prev = text.codeUnitAt(index - 1);
    if (prev >= 0xD800 && prev <= 0xDBFF) {
      return index - 1;
    }
    return index;
  }

  static bool _isInputTooLongError(Object error) {
    if (error is LlamaEmbeddingInputTooLongException) return true;
    final lower = error.toString().toLowerCase();
    return lower.contains('too long') ||
        lower.contains('micro-batch') ||
        lower.contains('n_ubatch') ||
        lower.contains('n_ctx') ||
        lower.contains('exceeds context');
  }

  void _armIdleTimer() {
    _cancelIdleTimer();
    _idleTimer = _createTimer(idleTimeout, _onIdleTimerFired);
  }

  void _cancelIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  void _onIdleTimerFired() {
    unawaited(_checkIdleUnload());
  }

  @visibleForTesting
  Future<void> checkIdleUnload() => _checkIdleUnload();

  Future<void> _checkIdleUnload() => _serialized(() async {
        final lastUsed = _lastUsedAt;
        if (_engine == null || lastUsed == null) return;
        if (_now().difference(lastUsed) >= idleTimeout) {
          await _disposeEngine();
        }
      });

  /// Frees the dedicated embedding engine immediately (serialized after any
  /// in-flight embedding call) in response to OS memory pressure.
  Future<void> onMemoryPressure() => _serialized(_disposeEngine);

  /// Explicitly disposes the dedicated embedding engine and cancels idle timers.
  Future<void> dispose() => _serialized(_disposeEngine);

  Future<void> _disposeEngine() async {
    _cancelIdleTimer();
    final engine = _engine;
    _engine = null;
    _loadedModelId = null;
    _lastUsedAt = null;
    if (engine != null) {
      await engine.dispose();
    }
  }
}
