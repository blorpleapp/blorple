import 'dart:convert';

import 'chat_template_presets.dart';
import 'chatgpt_auth_service.dart';
import 'chatgpt_responses_inference_service.dart';
import 'device_spec_service.dart';
import 'error_log_service.dart';
import 'inference_service.dart';
import 'llama_cpp_inference_service.dart';
import 'llama_embedding_runner.dart';
import 'local_inference_service.dart';
import 'local_runtime_router.dart';
import 'ollama_inference_service.dart';
import 'ollama_service.dart';
import 'openai_compatible_inference_service.dart';
import 'paired_host.dart';
import 'remote_provider_registry.dart';
import 'remote_usage.dart';

class InferenceServiceFactory {
  final OllamaService ollamaService;
  final ErrorLogService errorLogService;
  final RemoteProviderRegistry remoteProviderRegistry;
  final ChatGptAuthService? chatGptAuthService;
  final DeviceSpecService? deviceSpecService;

  /// Serves `agent:<engine>:<model>` ids through a coding agent on the bridge.
  final InferenceService? agentChat;
  LocalInferenceService? _localService;
  LlamaCppInferenceService? _llamaService;
  LlamaEmbeddingRunner? _embeddingRunner;
  LocalRuntimeRouter? _localRouter;
  OllamaInferenceService? _ollamaInferenceService;
  ChatGptResponsesInferenceService? _chatGptService;
  final Map<String, OpenAiCompatibleInferenceService> _remoteServices = {};

  final int? Function()? savedContextLength;
  final String? Function()? chatGptReasoningLevel;
  final ChatTemplatePreset Function(String modelId)? chatTemplateForModel;
  final RemoteUsageRecorder? onRemoteUsageRecorded;

  InferenceServiceFactory({
    required this.ollamaService,
    required this.errorLogService,
    RemoteProviderRegistry? remoteProviderRegistry,
    this.chatGptAuthService,
    this.deviceSpecService,
    this.agentChat,
    this.savedContextLength,
    this.chatGptReasoningLevel,
    this.chatTemplateForModel,
    this.onRemoteUsageRecorded,
  }) : remoteProviderRegistry =
            remoteProviderRegistry ?? const RemoteProviderRegistry();

  /// The on-device runtimes combined: llama.cpp for GGUF, Cactus for bundles.
  InferenceService local() => localRouter();

  LocalRuntimeRouter localRouter() {
    return _localRouter ??= LocalRuntimeRouter(
      llama: llamaCpp(),
      cactus: cactusRuntime(),
      embeddingRunner: embeddingRunner(),
    );
  }

  LlamaEmbeddingRunner embeddingRunner() {
    return _embeddingRunner ??= LlamaEmbeddingRunner(
      locateModel: (modelId) => llamaCpp().findLocation(modelId),
      readHardwareProfile: deviceSpecService == null
          ? null
          : () => deviceSpecService!.getHardwareProfile(refresh: true),
      isChatModelLoaded: () =>
          (_llamaService?.hasLoadedModel ?? false) ||
          (_localService?.hasLoadedModel ?? false),
      loadedChatModelBytes: () => _llamaService?.loadedModelBytes,
      loadedChatContextSize: () => _llamaService?.contextSize ?? 4096,
      unloadChatModel: () async {
        if ((_llamaService?.isGenerating ?? false) ||
            (_localService?.isGenerating ?? false)) {
          return false;
        }
        await _llamaService?.unloadAll();
        await _localService?.unloadAll();
        return true;
      },
      errorLogService: errorLogService,
    );
  }

  LlamaCppInferenceService llamaCpp() {
    return _llamaService ??= LlamaCppInferenceService(
      errorLogService: errorLogService,
      chatTemplateResolver: chatTemplateForModel,
    );
  }

  LocalInferenceService cactusRuntime() {
    return _localService ??= LocalInferenceService(
      errorLogService: errorLogService,
    );
  }

  InferenceService ollama() {
    return _ollamaInferenceService ??= OllamaInferenceService(
      ollamaService,
      savedContextLength: savedContextLength,
    );
  }

  ChatGptResponsesInferenceService? chatGptPlan() {
    final auth = chatGptAuthService;
    if (auth == null) return null;
    return _chatGptService ??= ChatGptResponsesInferenceService(
      authService: auth,
      reasoningLevel: chatGptReasoningLevel,
    );
  }

  /// True for model ids served by a cloud backend (a remote server, the
  /// ChatGPT plan or a coding agent), which never go through Ollama, so the
  /// Ollama connection state must not gate them.
  static bool isCloudSelection(String modelId) =>
      modelId.startsWith('agent:') ||
      ChatGptResponsesInferenceService.isChatGptPlanModel(modelId) ||
      RemoteProviderConfig.decodeSelection(modelId) != null;

  Future<InferenceService> chooseForModel(String modelId) async {
    if (modelId.startsWith('agent:')) {
      final agent = agentChat;
      if (agent == null) {
        throw const InferenceError(
          'Coding agents are not available in this session.',
        );
      }
      return agent;
    }
    if (ChatGptResponsesInferenceService.isChatGptPlanModel(modelId)) {
      final svc = chatGptPlan();
      if (svc == null) {
        throw const InferenceError(
          'Sign in with ChatGPT is not available in this session.',
        );
      }
      return svc;
    }
    final remote = RemoteProviderConfig.decodeSelection(modelId);
    if (remote != null) {
      final config = await remoteProviderRegistry.find(remote.providerId);
      if (config == null) {
        throw InferenceError(
          'Remote provider "${remote.providerId}" is not configured.',
        );
      }
      final current = _remoteServices[config.id];
      if (current != null &&
          jsonEncode(current.config.toJson()) == jsonEncode(config.toJson())) {
        return current;
      }
      // New, or edited in Settings since the last message.
      return _remoteServices[config.id] = config.paired
          ? PairedHostInferenceService(
              config,
              onUsageRecorded: onRemoteUsageRecorded,
            )
          : OpenAiCompatibleInferenceService(
              config,
              onUsageRecorded: onRemoteUsageRecorded,
            );
    }
    final localService = local();
    late final List<LLMModel> localModels;
    try {
      localModels = await localService.listModels();
    } catch (error) {
      throw InferenceError(
        'Local model discovery failed. Blorple did not switch runtimes '
        'silently.',
        error,
      );
    }
    final localMatch = localModels.any(
      (model) => model.id == modelId && model.isDownloaded,
    );
    if (localMatch) return localService;

    final ollamaService = ollama();
    if (await ollamaService.isAvailable()) return ollamaService;

    throw const InferenceError(
      'No inference backend is available. Download a local model or start Ollama.',
    );
  }
}
