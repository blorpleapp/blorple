import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/chatgpt_responses_inference_service.dart';
import '../../../../services/local_runtime_router.dart';
import '../../../../services/remote_provider_registry.dart';
import '../../domain/models/sampler_settings.dart';
import '../providers/chat_provider.dart';

/// Opens the per-chat Reply Settings Liquid Glass sheet.
Future<void> showReplySettingsSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.thick,
    builder: (sheetCtx) => const _ReplySettingsSheet(),
  );
}

class _ReplySettingsSheet extends ConsumerStatefulWidget {
  const _ReplySettingsSheet();

  @override
  ConsumerState<_ReplySettingsSheet> createState() =>
      _ReplySettingsSheetState();
}

class _ReplySettingsSheetState extends ConsumerState<_ReplySettingsSheet> {
  SamplerBackend? _backend;
  late SamplerSettings _draft;
  late SamplerSettings _baseline;
  bool _advancedExpanded = false;

  @override
  void initState() {
    super.initState();
    final notifier = ref.read(chatProvider.notifier);
    final chat = ref.read(chatProvider);
    _draft = chat.samplerOverrides;
    _baseline = SamplerSettings.resolve(
      persona: notifier.personaSamplerSettings(),
      model: notifier.modelSamplerSettings(chat.selectedModel),
    );
    _resolveBackend(chat.selectedModel);
  }

  Future<void> _resolveBackend(String modelId) async {
    final SamplerBackend detected;
    if (modelId.startsWith('agent:')) {
      detected = SamplerBackend.agent;
    } else if (ChatGptResponsesInferenceService.isChatGptPlanModel(modelId)) {
      detected = SamplerBackend.chatGptPlan;
    } else if (RemoteProviderConfig.decodeSelection(modelId) != null) {
      detected = SamplerBackend.openAiCompatible;
    } else {
      final router = ref.read(inferenceServiceFactoryProvider).localRouter();
      final runtime = await router.runtimeFor(modelId);
      detected = switch (runtime) {
        LocalRuntime.llamaCpp => SamplerBackend.llamaCpp,
        LocalRuntime.liteRtLm => SamplerBackend.liteRtLm,
        LocalRuntime.cactus => SamplerBackend.cactus,
        null => SamplerBackend.ollama,
      };
    }
    if (mounted) {
      setState(() => _backend = detected);
    }
  }

  SamplerSettings get _effective => _draft.mergeFallback(_baseline);

  Future<void> _apply() async {
    HapticFeedback.mediumImpact();
    await ref.read(chatProvider.notifier).updateSamplerOverrides(_draft);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _reset() async {
    HapticFeedback.selectionClick();
    setState(() => _draft = SamplerSettings.empty);
    await ref.read(chatProvider.notifier).resetSamplerOverrides();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final backend = _backend;

    if (backend == null) {
      return LiquidGlassSheetBody(
        title: l10n.replySettingsTitle,
        children: const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        ],
      );
    }

    final supported = supportedSamplerSettings(backend);
    final effective = _effective;

    if (supported.isEmpty) {
      return LiquidGlassSheetBody(
        title: l10n.replySettingsTitle,
        footer: LiquidGlassPrimaryButton(
          label: l10n.cancel,
          secondary: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              l10n.replySettingsUnsupported,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }

    final primaryControls = <Widget>[
      if (supported.contains(SamplerSettingKey.temperature))
        PocketPrecisionBarSlider(
          label: l10n.temperature,
          value: effective.temperature ?? SamplerSettings.defaultTemperature,
          min: 0.0,
          max: 2.0,
          step: 0.05,
          decimals: 2,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(temperature: v)),
        ),
      if (supported.contains(SamplerSettingKey.minP))
        PocketPrecisionBarSlider(
          label: l10n.replySettingsMinP,
          value: effective.minP ?? SamplerSettings.defaultMinP,
          min: 0.0,
          max: 1.0,
          step: 0.01,
          decimals: 2,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(minP: v)),
        ),
    ];

    final advancedControls = <Widget>[
      if (supported.contains(SamplerSettingKey.topP))
        PocketPrecisionBarSlider(
          label: l10n.topP,
          value: effective.topP ?? SamplerSettings.defaultTopP,
          min: 0.0,
          max: 1.0,
          step: 0.01,
          decimals: 2,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(topP: v)),
        ),
      if (supported.contains(SamplerSettingKey.topK))
        PocketPrecisionBarSlider(
          label: l10n.replySettingsTopK,
          value: (effective.topK ?? SamplerSettings.defaultTopK).toDouble(),
          min: 0,
          max: 200,
          step: 1,
          decimals: 0,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(topK: v.round())),
        ),
      if (supported.contains(SamplerSettingKey.repeatPenalty))
        PocketPrecisionBarSlider(
          label: l10n.replySettingsRepeatPenalty,
          labelWidth: 112,
          value:
              effective.repeatPenalty ?? SamplerSettings.defaultRepeatPenalty,
          min: 1.0,
          max: 2.0,
          step: 0.05,
          decimals: 2,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(repeatPenalty: v)),
        ),
      if (supported.contains(SamplerSettingKey.presencePenalty))
        PocketPrecisionBarSlider(
          label: l10n.replySettingsPresencePenalty,
          labelWidth: 112,
          value: effective.presencePenalty ??
              SamplerSettings.defaultPresencePenalty,
          min: -2.0,
          max: 2.0,
          step: 0.05,
          decimals: 2,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(presencePenalty: v)),
        ),
      if (supported.contains(SamplerSettingKey.frequencyPenalty))
        PocketPrecisionBarSlider(
          label: l10n.replySettingsFrequencyPenalty,
          labelWidth: 112,
          value: effective.frequencyPenalty ??
              SamplerSettings.defaultFrequencyPenalty,
          min: -2.0,
          max: 2.0,
          step: 0.05,
          decimals: 2,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(frequencyPenalty: v)),
        ),
      if (supported.contains(SamplerSettingKey.maxTokens))
        PocketPrecisionBarSlider(
          label: l10n.replySettingsMaxTokens,
          labelWidth: 112,
          value: (effective.maxTokens ?? SamplerSettings.defaultMaxTokens)
              .toDouble()
              .clamp(128.0, 8192.0),
          min: 128,
          max: 8192,
          step: 64,
          decimals: 0,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(maxTokens: v.round())),
        ),
      if (supported.contains(SamplerSettingKey.seed))
        PocketPrecisionBarSlider(
          label: l10n.replySettingsSeed,
          labelWidth: 112,
          value: (effective.seed ?? 0).toDouble().clamp(0.0, 999999.0),
          min: 0,
          max: 999999,
          step: 1,
          decimals: 0,
          onChanged: (v) {
            final rounded = v.round();
            setState(
              () =>
                  _draft = _draft.copyWith(seed: rounded == 0 ? null : rounded),
            );
          },
        ),
    ];

    return LiquidGlassSheetBody(
      title: l10n.replySettingsTitle,
      footer: Row(
        children: [
          Expanded(
            child: LiquidGlassPrimaryButton(
              label: l10n.replySettingsReset,
              secondary: true,
              onPressed: _draft.isEmpty ? null : _reset,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: LiquidGlassPrimaryButton(
              label: l10n.replySettingsApply,
              onPressed: _apply,
            ),
          ),
        ],
      ),
      children: [
        for (var i = 0; i < primaryControls.length; i++) ...[
          primaryControls[i],
          if (i < primaryControls.length - 1) const SizedBox(height: 16),
        ],
        if (advancedControls.isNotEmpty) ...[
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _advancedExpanded = !_advancedExpanded);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.replySettingsAdvanced,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    _advancedExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (_advancedExpanded) ...[
            const SizedBox(height: 8),
            for (var i = 0; i < advancedControls.length; i++) ...[
              advancedControls[i],
              if (i < advancedControls.length - 1) const SizedBox(height: 16),
            ],
          ],
        ],
      ],
    );
  }
}
