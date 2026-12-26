import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../services/generation_pipeline.dart';
import '../../services/inference_service.dart';
import '../../services/network_policy_service.dart';
import '../../services/openai_server_service.dart';
import '../chat/presentation/providers/chat_provider.dart';
import '../chat/presentation/providers/models_provider.dart';
import '../code/providers/code_providers.dart';
import '../code/services/agent_chat_inference_service.dart';

/// Another app the user lets use Blorple's models.
typedef ConnectedApp = ({String package, String label});

/// Answers connected apps on 127.0.0.1. Separate from the API server in
/// Settings, so neither one changes who can reach the other.
final connectedAppsServerProvider = Provider<OpenAiServerService>((ref) {
  Timer? idle;
  final service = OpenAiServerService(
    pipeline: ref.watch(generationPipelineProvider),
    listModels: () async {
      final models = await readModelsAfresh(ref);
      final selected = ref.read(chatProvider).selectedModel;
      return [
        for (final model in models)
          if (model.availabilityState == 'ready')
            ServedModel(
              id: model.id,
              name: model.name,
              backend: model.isLocal
                  ? InferenceBackend.local
                  : InferenceBackend.remote,
              supportsVision: model.supportsVision,
              provider: model.providerLabel,
              engine: model.engine,
              leavesDevice: model.leavesDevice,
              selected: model.id == selected,
            ),
      ];
    },
    embed: (_, __) => throw const FormatException('Not available.'),
    isStrictOffline: () => NetworkPolicyService().isStrictOfflineMode,
    reply: (request, cancel) {
      final split = _systemApart(request);
      if (!AgentChatInferenceService.isAgentModel(request.modelId)) {
        return ref.read(generationPipelineProvider).stream(
              split,
              options: GenerationOptions(
                enableMemory: false,
                enableTools: false,
                enableMemoryExtraction: false,
                enableBackgroundCompaction: false,
                cancellationToken: cancel,
              ),
            );
      }
      // A session of its own that shares nothing with the chat and may use
      // none of the agent's tools. It ends when the app goes quiet.
      if (NetworkPolicyService().isStrictOfflineMode) {
        throw const InferenceError('Strict Offline is on.');
      }
      final agents = ref.read(connectedAppsAgentProvider);
      idle?.cancel();
      idle = Timer(
        const Duration(minutes: 5),
        () => unawaited(agents.unloadModel(request.modelId)),
      );
      return agents.chatStream(split);
    },
  );
  ref.onDispose(() {
    idle?.cancel();
    unawaited(service.stopServer());
  });
  return service;
});

/// [request] with its system messages as the system prompt, which is where
/// every backend expects them.
ChatRequest _systemApart(ChatRequest request) => ChatRequest(
      modelId: request.modelId,
      messages: [
        for (final message in request.messages)
          if (message.role != 'system') message,
      ],
      systemPrompt: [
        for (final message in request.messages)
          if (message.role == 'system') message.content,
      ].join('\n\n'),
      temperature: request.temperature,
      topP: request.topP,
      maxTokens: request.maxTokens,
      enableThinking: request.enableThinking,
      responseFormat: request.responseFormat,
    );

/// The apps the user allowed. Android keeps the list, because it is Android
/// that knows which app is asking (see ConnectedApps.kt).
class ConnectedAppsNotifier extends AsyncNotifier<List<ConnectedApp>> {
  static const channel = MethodChannel('pocketllm_lite/connected_apps');

  @override
  Future<List<ConnectedApp>> build() async {
    channel.setMethodCallHandler(_onCall);
    ref.onDispose(() => channel.setMethodCallHandler(null));
    try {
      await channel.invokeMethod<void>('ready');
      return await _load();
    } on MissingPluginException {
      return const []; // not Android
    }
  }

  Future<List<ConnectedApp>> _load() async {
    final list = await channel.invokeListMethod<Object?>('list') ?? const [];
    return [
      for (final app in list.cast<Map<Object?, Object?>>())
        (package: '${app['package']}', label: '${app['label']}'),
    ];
  }

  Future<Object?> _onCall(MethodCall call) async {
    if (call.method != 'connect') throw MissingPluginException();
    final server = ref.read(connectedAppsServerProvider);
    if (!server.isRunning) {
      await server.startServer(
        OpenAiServerConfig(
          enabled: true,
          port: 0,
          // Nobody gets this one: each app has its own.
          apiKey: OpenAiServerService.generateApiKey(),
          requestTimeout: const Duration(minutes: 3),
        ),
      );
    }
    final key = server.issueAppKey(call.arguments as String);
    state = AsyncData(await _load());
    return {'port': server.boundPort, 'key': key};
  }

  Future<void> remove(String package) async {
    ref.read(connectedAppsServerProvider).revokeAppKey(package);
    await channel.invokeMethod<void>('remove', package);
    state = AsyncData(await _load());
  }
}

final connectedAppsProvider =
    AsyncNotifierProvider<ConnectedAppsNotifier, List<ConnectedApp>>(
  ConnectedAppsNotifier.new,
);
