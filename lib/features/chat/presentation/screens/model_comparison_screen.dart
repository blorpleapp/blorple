import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/generation_pipeline.dart';
import '../../../../services/inference_service.dart';
import '../providers/chat_provider.dart';
import '../providers/models_provider.dart';

class ComparisonResult {
  final String modelId;
  final String responseText;
  final Duration elapsed;
  final InferenceMetrics metrics;
  final Object? error;

  const ComparisonResult({
    required this.modelId,
    required this.responseText,
    required this.elapsed,
    required this.metrics,
    this.error,
  });
}

class ModelComparisonScreen extends ConsumerStatefulWidget {
  const ModelComparisonScreen({super.key});

  @override
  ConsumerState<ModelComparisonScreen> createState() =>
      _ModelComparisonScreenState();
}

class _ModelComparisonScreenState extends ConsumerState<ModelComparisonScreen> {
  final _promptController = TextEditingController();
  GenerationCancellationToken? _cancellation;
  String? _modelA;
  String? _modelB;
  bool _isComparing = false;
  ComparisonResult? _resultA;
  ComparisonResult? _resultB;

  @override
  void initState() {
    super.initState();
    _promptController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cancellation?.cancel();
    _promptController.dispose();
    super.dispose();
  }

  Future<ComparisonResult> _runOne(String modelId, String prompt) async {
    final stopwatch = Stopwatch()..start();
    try {
      final result = await ref.read(generationPipelineProvider).complete(
            ChatRequest(
              modelId: modelId,
              messages: [
                ChatRequestMessage(role: 'user', content: prompt),
              ],
              temperature: 0.2,
              topP: 0.9,
              maxTokens: 256,
              enableThinking: false,
            ),
            options: GenerationOptions(
              enableMemory: false,
              enableTools: false,
              contextLength: 2048,
              cancellationToken: _cancellation,
            ),
          );
      stopwatch.stop();
      return ComparisonResult(
        modelId: modelId,
        responseText: parseThinking(result.text).mainContent.trim(),
        elapsed: stopwatch.elapsed,
        metrics: result.metrics,
      );
    } catch (error) {
      stopwatch.stop();
      return ComparisonResult(
        modelId: modelId,
        responseText: '',
        elapsed: stopwatch.elapsed,
        metrics: const InferenceMetrics(),
        error: error,
      );
    }
  }

  Future<void> _runComparison() async {
    final prompt = _promptController.text.trim();
    final modelA = _modelA;
    final modelB = _modelB;
    if (prompt.isEmpty ||
        modelA == null ||
        modelB == null ||
        modelA == modelB) {
      return;
    }
    _cancellation = GenerationCancellationToken();
    setState(() {
      _isComparing = true;
      _resultA = null;
      _resultB = null;
    });

    final first = await _runOne(modelA, prompt);
    if (!mounted) return;
    setState(() => _resultA = first);
    final second = await _runOne(modelB, prompt);
    if (!mounted) return;
    setState(() {
      _resultB = second;
      _isComparing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final modelsAsync = ref.watch(unifiedModelsProvider);
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(title: l10n.compareModelsTitle),
      body: AppBarFade(
          child: modelsAsync.when(
        loading: () => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: Center(
              child: Text(l10n.settingsBenchmarkLoadModelsError('$error'))),
        ),
        data: (models) {
          if (models.length < 2) {
            return Padding(
              padding: EdgeInsets.only(top: topInset),
              child: M3EmptyState(
                icon: Icons.compare_arrows_rounded,
                title: l10n.compareModelsNeedTwo,
              ),
            );
          }
          _modelA = models.any((model) => model.id == _modelA)
              ? _modelA
              : models.first.id;
          _modelB =
              models.any((model) => model.id == _modelB) && _modelB != _modelA
                  ? _modelB
                  : models.firstWhere((model) => model.id != _modelA).id;

          return ListView(
            padding: EdgeInsets.fromLTRB(16, topInset + 16, 16, 24),
            children: [
              GlassPanel(
                radius: 26,
                density: GlassDensity.regular,
                shadow: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PocketMinimalField(
                        label: l10n.compareModelsPrompt,
                        controller: _promptController,
                        minLines: 2,
                        maxLines: 5,
                      ),
                      const SizedBox(height: 16),
                      _modelPicker(l10n.compareModelsFirst, _modelA!, models,
                          (value) {
                        setState(() => _modelA = value);
                      }),
                      const SizedBox(height: 12),
                      _modelPicker(l10n.compareModelsSecond, _modelB!, models,
                          (value) {
                        setState(() => _modelB = value);
                      }),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: PocketActionButton(
                          label: l10n.compareModelsRun,
                          icon: AppIcons.compareArrowsRounded.material,
                          loading: _isComparing,
                          height: 48,
                          variant: PocketButtonVariant.primary,
                          onPressed: _isComparing ||
                                  _modelA == _modelB ||
                                  _promptController.text.trim().isEmpty
                              ? null
                              : _runComparison,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // The first reply shows while the second model is running.
              for (final result in [_resultA, _resultB].nonNulls) ...[
                const SizedBox(height: 12),
                _resultCard(result, models),
              ],
            ],
          );
        },
      )),
    );
  }

  Widget _modelPicker(
    String label,
    String value,
    List<UnifiedModel> models,
    ValueChanged<String> onChanged,
  ) {
    UnifiedModel? current;
    for (final m in models) {
      if (m.id == value) {
        current = m;
        break;
      }
    }
    final displayValue =
        current != null ? '${current.name} · ${current.backend}' : value;
    return PocketGlassSelectRow(
      label: label,
      value: displayValue,
      onTap: _isComparing
          ? null
          : () async {
              final picked = await PocketGlassPickerSheet.show<String>(
                context: context,
                title: label,
                selectedValue: value,
                items: models
                    .map(
                      (model) => PocketPickerItem<String>(
                        value: model.id,
                        title: model.name,
                        trailingMeta: model.backend,
                        icon: model.isLocal
                            ? AppIcons.phoneAndroid.material
                            : AppIcons.cloudOutlined.material,
                        iconTone: GlassIconTone.neutral,
                      ),
                    )
                    .toList(growable: false),
              );
              if (picked != null) onChanged(picked);
            },
    );
  }

  Widget _resultCard(ComparisonResult result, List<UnifiedModel> models) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final metrics = result.metrics;
    final name =
        models.where((model) => model.id == result.modelId).firstOrNull?.name ??
            result.modelId;
    final facts = [
      l10n.compareModelsSeconds(
        (result.elapsed.inMilliseconds / 1000).toStringAsFixed(1),
      ),
      if (metrics.tokensPerSecond > 0)
        l10n.compareModelsSpeed(metrics.tokensPerSecond.toStringAsFixed(1)),
      if (metrics.completionTokens > 0)
        l10n.compareModelsTokens(metrics.completionTokens),
    ];
    return GlassPanel(
      radius: 24,
      density: GlassDensity.regular,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: theme.textTheme.titleMedium),
            if (result.error == null) ...[
              const SizedBox(height: 4),
              Text(
                facts.join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            SelectableText(
              result.error != null
                  ? l10n.compareModelsFailed('${result.error}')
                  : result.responseText.isEmpty
                      ? l10n.compareModelsNoText
                      : result.responseText,
            ),
            if (result.error == null) ...[
              const SizedBox(height: 12),
              PocketActionButton(
                label: l10n.compareModelsUse,
                height: 48,
                variant: PocketButtonVariant.secondary,
                onPressed: () {
                  ref.read(chatProvider.notifier).setModel(result.modelId);
                  context.go('/chat');
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
