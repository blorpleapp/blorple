import '../features/chat/domain/models/ollama_model.dart';
import 'inference_service.dart';
import 'ollama_service.dart';

class OllamaInferenceService
    implements InferenceService, BatchEmbeddingSupport {
  final OllamaService _ollamaService;
  InferenceMetrics _lastMetrics = const InferenceMetrics();

  OllamaInferenceService(this._ollamaService, {this.savedContextLength});

  /// The window the user picked, or null to leave Ollama's own default.
  final int? Function()? savedContextLength;

  @override
  Future<bool> isAvailable() => _ollamaService.checkConnection();

  @override
  Future<List<LLMModel>> listModels() async {
    final models = await _ollamaService.listModels();
    return models.map(_mapModel).toList();
  }

  @override
  Future<void> loadModel(String modelId, {ProgressCallback? onProgress}) async {
    onProgress?.call(
      const InferenceProgress(progress: 1, status: 'Ollama model ready'),
    );
  }

  @override
  Future<void> unloadModel(String modelId) async {}

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    final stopwatch = Stopwatch()..start();
    var completionCharacters = 0;
    OllamaGenerationStats? measuredStats;

    final sampler = request.sampler;
    final stream = _ollamaService.generateChatStream(
      request.modelId,
      request.messages.map((message) => message.toOllamaJson()).toList(),
      system: request.systemPrompt,
      options: {
        'temperature': sampler?.temperature ?? request.temperature,
        'top_p': sampler?.topP ?? request.topP,
        'top_k': sampler?.topK ?? request.topK,
        if (sampler?.minP case final value?) 'min_p': value,
        if (sampler?.repeatPenalty case final value?) 'repeat_penalty': value,
        if (sampler?.presencePenalty case final value?)
          'presence_penalty': value,
        if (sampler?.frequencyPenalty case final value?)
          'frequency_penalty': value,
        if (sampler?.seed case final value?) 'seed': value,
        if (sampler?.maxTokens case final value?) 'num_predict': value,
        if (savedContextLength?.call() case final size?) 'num_ctx': size,
      },
      responseFormat: request.responseFormat,
      onComplete: (stats) => measuredStats = stats,
    );

    await for (final chunk in stream) {
      completionCharacters += chunk.length;
      yield ChatToken(text: chunk);
    }

    stopwatch.stop();
    final estimatedTokens = (completionCharacters / 4).ceil();
    final completionTokens = measuredStats?.completionTokens ?? estimatedTokens;
    final elapsed = measuredStats?.totalDuration ?? stopwatch.elapsed;
    final seconds = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final tokensPerSecond = seconds > 0 ? completionTokens / seconds : 0.0;
    _lastMetrics = InferenceMetrics(
      tokensPerSecond: tokensPerSecond,
      millisecondsPerToken: completionTokens > 0
          ? elapsed.inMicroseconds / 1000 / completionTokens
          : 0,
      totalTime: elapsed,
      promptTokens: measuredStats?.promptTokens ?? 0,
      completionTokens: completionTokens,
      tokenCountsEstimated: measuredStats == null,
    );
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) =>
      _ollamaService.generateEmbedding(model: modelId, input: text);

  @override
  Future<List<List<double>>> generateEmbeddingsBatch(
    List<String> texts,
    String modelId,
  ) =>
      _ollamaService.generateEmbeddingsBatch(model: modelId, inputs: texts);

  @override
  Future<InferenceMetrics> getMetrics() async => _lastMetrics;

  LLMModel _mapModel(OllamaModel model) {
    return LLMModel(
      id: model.name,
      name: model.name,
      backend: InferenceBackend.ollama,
      sizeBytes: model.size,
      isDownloaded: true,
    );
  }
}
