import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/generation_pipeline.dart';
import '../../../services/inference_service.dart';
import '../../../services/network_policy_service.dart';
import '../../chat/presentation/providers/audio_provider.dart';
import '../../chat/presentation/providers/chat_provider.dart';
import '../../chat/presentation/providers/models_provider.dart';
import '../../code/providers/code_providers.dart';
import '../../code/services/agent_chat_inference_service.dart';
import '../domain/phone_action.dart';
import '../services/phone_agent.dart';
import '../services/phone_channel.dart';

final phoneChannelProvider = Provider<PhoneChannel>((ref) => PhoneChannel());

/// Whether this phone can do it and the service is switched on in Android.
/// Refreshed when the page opens or the app comes back to the front.
final phoneStatusProvider = FutureProvider.autoDispose<PhoneStatus>(
  (ref) => ref.watch(phoneChannelProvider).status(),
);

class PhoneControlState {
  const PhoneControlState({
    this.agreed = false,
    this.modelId,
    this.sendImages = false,
    this.slow = false,
    this.readAloud = false,
    this.apps = const {},
    this.running = false,
    this.steps = const [],
    this.result,
  });

  /// The user read what phone control does and turned it on.
  final bool agreed;

  /// Null uses the chat's model.
  final String? modelId;
  final bool sendImages;

  /// Shows each step longer.
  final bool slow;
  final bool readAloud;

  /// Apps the user decided about: package to allowed or not.
  final Map<String, bool> apps;
  final bool running;
  final List<String> steps;
  final PhoneTaskResult? result;

  PhoneControlState copyWith({
    bool? agreed,
    String? modelId,
    bool? sendImages,
    bool? slow,
    bool? readAloud,
    Map<String, bool>? apps,
    bool? running,
    List<String>? steps,
    PhoneTaskResult? Function()? result,
  }) =>
      PhoneControlState(
        agreed: agreed ?? this.agreed,
        modelId: modelId ?? this.modelId,
        sendImages: sendImages ?? this.sendImages,
        slow: slow ?? this.slow,
        readAloud: readAloud ?? this.readAloud,
        apps: apps ?? this.apps,
        running: running ?? this.running,
        steps: steps ?? this.steps,
        result: result == null ? this.result : result(),
      );
}

class PhoneControlNotifier extends Notifier<PhoneControlState> {
  static const _agreedKey = 'phone_control_agreed';
  static const _modelKey = 'phone_control_model';
  static const _imagesKey = 'phone_control_images';
  static const _slowKey = 'phone_control_slow';
  static const _aloudKey = 'phone_control_aloud';
  static const _appsKey = 'phone_control_apps';

  PhoneAgent? _agent;

  @override
  PhoneControlState build() {
    final storage = ref.read(storageServiceProvider);
    final apps = storage.getSetting(_appsKey);
    ref.onDispose(() => _agent?.stop());
    return PhoneControlState(
      agreed: storage.getSetting(_agreedKey) == true,
      modelId: storage.getSetting(_modelKey) as String?,
      sendImages: storage.getSetting(_imagesKey) == true,
      slow: storage.getSetting(_slowKey) == true,
      readAloud: storage.getSetting(_aloudKey) == true,
      apps: apps is Map
          ? {
              for (final app in apps.entries)
                if (app.value is bool) '${app.key}': app.value as bool,
            }
          : const {},
    );
  }

  Future<void> _save(String key, Object value) =>
      ref.read(storageServiceProvider).saveSetting(key, value);

  Future<void> setAgreed(bool value) async {
    if (!value) stop();
    state = state.copyWith(agreed: value);
    await _save(_agreedKey, value);
  }

  Future<void> setModel(String id) async {
    state = state.copyWith(modelId: id);
    await _save(_modelKey, id);
  }

  Future<void> setSendImages(bool value) async {
    state = state.copyWith(sendImages: value);
    await _save(_imagesKey, value);
  }

  Future<void> setSlow(bool value) async {
    state = state.copyWith(slow: value);
    await _save(_slowKey, value);
  }

  Future<void> setReadAloud(bool value) async {
    state = state.copyWith(readAloud: value);
    await _save(_aloudKey, value);
  }

  /// Remembers a decision about an app; null asks again next time.
  Future<void> setApp(String package, bool? allowed) async {
    final apps = {...state.apps}..remove(package);
    if (allowed != null) apps[package] = allowed;
    state = state.copyWith(apps: apps);
    await _save(_appsKey, apps);
  }

  void stop() => _agent?.stop();

  Future<void> start(String task, UnifiedModel model, Locale locale) async {
    if (state.running || !state.agreed || task.trim().isEmpty) return;
    final l10n = lookupAppLocalizations(locale);
    if (model.leavesDevice && NetworkPolicyService().isStrictOfflineMode) {
      state = state.copyWith(
        steps: const [],
        result: () =>
            PhoneTaskResult(PhoneTaskEnd.failed, l10n.phoneStrictOffline),
      );
      return;
    }
    final (ask, close) = _modelFor(model);
    final agent = _agent = PhoneAgent(
      phone: ref.read(phoneChannelProvider),
      model: ask,
      l10n: l10n,
      accessFor: (package) => state.apps[package],
      rememberAccess: setApp,
      sendImages: state.sendImages && model.supportsVision,
      slow: state.slow,
      readAloud: state.readAloud ? _speak : null,
      onStep: (line) => state = state.copyWith(steps: [...state.steps, line]),
    );
    state = state.copyWith(running: true, steps: const [], result: () => null);
    final result = await agent.run(task.trim());
    _agent = null;
    state = state.copyWith(running: false, result: () => result);
    await close();
  }

  var _spoken = 0;

  void _speak(String text) => unawaited(
        ref
            .read(ttsProvider.notifier)
            .speak(text, 'phone-control-${_spoken++}'),
      );

  /// Every kind of model Blorple can use, asked for text only.
  (PhoneModel, Future<void> Function()) _modelFor(UnifiedModel model) {
    ChatRequest request(String system, List<ChatRequestMessage> messages) =>
        ChatRequest(
          modelId: model.id,
          messages: messages,
          systemPrompt: system,
          temperature: 0.1,
          maxTokens: 700,
          enableThinking: !model.isLocal,
          responseFormat: PhonePlan.jsonSchema,
        );

    if (AgentChatInferenceService.isAgentModel(model.id)) {
      // A session of its own, so it shares nothing with the chat and can use
      // none of the agent's tools. It remembers the task, so the whole
      // conversation goes along and only the last message is sent.
      final service = ref.read(phoneAgentInferenceProvider);
      return (
        (system, messages, cancel) => _collect(
              service.chatStream(request(system, messages)),
              cancel,
            ),
        () => service.unloadModel(model.id),
      );
    }
    final pipeline = ref.read(generationPipelineProvider);
    return (
      (system, messages, cancel) => _collect(
            pipeline.stream(
              request(system, [messages.last]),
              options: GenerationOptions(
                enableMemory: false,
                enableTools: false,
                enableMemoryExtraction: false,
                enableBackgroundCompaction: false,
                cancellationToken: cancel,
              ),
            ),
            cancel,
          ),
      () async {},
    );
  }

  static Future<String> _collect(
    Stream<ChatToken> tokens,
    GenerationCancellationToken cancel,
  ) {
    final done = Completer<String>();
    final text = StringBuffer();
    late final StreamSubscription<ChatToken> sub;
    void finish() {
      if (!done.isCompleted) done.complete(text.toString());
    }

    sub = tokens.listen(
      (token) {
        if (!token.isThinking) text.write(token.text);
      },
      onError: (Object e) {
        if (!done.isCompleted) done.completeError(e);
      },
      onDone: finish,
      cancelOnError: true,
    );
    cancel.addListener(() {
      unawaited(sub.cancel());
      finish();
    });
    return done.future.timeout(
      const Duration(minutes: 3),
      onTimeout: () {
        unawaited(sub.cancel());
        throw const InferenceError('The model took too long to answer.');
      },
    );
  }
}

final phoneControlProvider =
    NotifierProvider<PhoneControlNotifier, PhoneControlState>(
  PhoneControlNotifier.new,
);

/// The models that can run a task now, and the one that will.
final phoneModelProvider =
    Provider<({List<UnifiedModel> all, UnifiedModel? picked})>((ref) {
  final all = [
    for (final model
        in ref.watch(unifiedModelsProvider).asData?.value ?? <UnifiedModel>[])
      if (model.availabilityState == 'ready') model,
  ];
  final wanted = ref.watch(phoneControlProvider.select((s) => s.modelId)) ??
      ref.watch(chatProvider.select((s) => s.selectedModel));
  return (
    all: all,
    picked: all.where((m) => m.id == wanted).firstOrNull ?? all.firstOrNull,
  );
});
