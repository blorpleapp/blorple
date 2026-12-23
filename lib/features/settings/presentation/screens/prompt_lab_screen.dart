import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/generation_pipeline.dart';
import '../../../../services/inference_service.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../chat/presentation/providers/models_provider.dart';

class PromptLabScreen extends ConsumerStatefulWidget {
  const PromptLabScreen({super.key});

  @override
  ConsumerState<PromptLabScreen> createState() => _PromptLabScreenState();
}

class _PromptLabScreenState extends ConsumerState<PromptLabScreen> {
  final _systemPromptController = TextEditingController(
    text: 'You are an expert software engineer. Explain concepts clearly.',
  );
  final _userPromptController = TextEditingController(
    text: 'Explain {{topic}} with a concise example.',
  );
  final _variableController = TextEditingController(text: 'recursion in Dart');
  double _temperature = 0.6;
  double _topP = 0.95;
  int _topK = 40;
  int _maxTokens = 512;
  String? _selectedModel;
  String? _outputResult;
  bool _isRunning = false;

  @override
  void dispose() {
    _systemPromptController.dispose();
    _userPromptController.dispose();
    _variableController.dispose();
    super.dispose();
  }

  Future<void> _runExperiment() async {
    final l10n = AppLocalizations.of(context);
    final model = _selectedModel;
    final userPrompt = _userPromptController.text
        .replaceAll('{{topic}}', _variableController.text.trim())
        .trim();
    if (model == null || userPrompt.isEmpty) return;
    setState(() => _isRunning = true);
    final stopwatch = Stopwatch()..start();
    try {
      final result = await ref.read(generationPipelineProvider).complete(
            ChatRequest(
              modelId: model,
              systemPrompt: _systemPromptController.text.trim(),
              messages: [
                ChatRequestMessage(role: 'user', content: userPrompt),
              ],
              temperature: _temperature,
              topP: _topP,
              topK: _topK,
              maxTokens: _maxTokens,
            ),
            options: const GenerationOptions(
              enableMemory: false,
              enableTools: false,
              contextLength: 2048,
            ),
          );
      stopwatch.stop();
      final metrics = result.metrics;
      final tokenText = metrics.completionTokens > 0
          ? (metrics.tokenCountsEstimated
              ? l10n.settingsPromptLabTokensEstimated(metrics.completionTokens)
              : l10n.settingsPromptLabTokensMeasured(metrics.completionTokens))
          : l10n.settingsPromptLabTokensUnavailable;
      final rateStr = metrics.tokensPerSecond.toStringAsFixed(1);
      final rateText = metrics.tokensPerSecond > 0
          ? (metrics.tokenCountsEstimated
              ? l10n.settingsPromptLabRateEstimated(rateStr)
              : l10n.settingsPromptLabRate(rateStr))
          : l10n.settingsPromptLabSpeedUnavailable;
      if (!mounted) return;
      final header = l10n.settingsPromptLabResultHeader(
        model,
        stopwatch.elapsedMilliseconds,
        tokenText,
        rateText,
        '$_temperature',
        '$_topP',
        _topK,
        _maxTokens,
      );
      setState(() {
        _outputResult = '$header\n\n${result.text}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _outputResult = l10n.settingsPromptLabFailed('$error'));
    } finally {
      if (mounted) setState(() => _isRunning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final modelsAsync = ref.watch(unifiedModelsProvider);
    final chatModel =
        ref.watch(chatProvider.select((state) => state.selectedModel));

    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.settingsPromptLabTitle,
      ),
      body: AppBarFade(
          child: modelsAsync.when(
        loading: () => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: Center(
            child: Text(l10n.settingsPromptLabLoadError('$error')),
          ),
        ),
        data: (models) {
          if (models.isEmpty) {
            return Padding(
              padding: EdgeInsets.only(top: topInset),
              child: M3EmptyState(
                icon: Icons.science_outlined,
                title: l10n.settingsPromptLabNoModel,
              ),
            );
          }
          _selectedModel = models.any((model) => model.id == _selectedModel)
              ? _selectedModel
              : models.any((model) => model.id == chatModel)
                  ? chatModel
                  : models.first.id;
          final selectedModelObj = models.firstWhere(
            (m) => m.id == _selectedModel,
            orElse: () => models.first,
          );
          final tokens = PocketDesignTokens.of(context);
          return ListView(
            padding: EdgeInsets.fromLTRB(16, topInset + 16, 16, 16),
            children: [
              Text(
                l10n.settingsPromptLabModelHeader,
                style: TextStyle(
                  fontSize: 11.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: tokens.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              PocketGlassSelectRow(
                value: selectedModelObj.name,
                metaBadge: selectedModelObj.backend,
                statusDotColor:
                    selectedModelObj.isLocal ? tokens.success : tokens.accent,
                onTap: _isRunning
                    ? () {}
                    : () async {
                        final picked =
                            await PocketGlassPickerSheet.show<String>(
                          context: context,
                          title: l10n.settingsPromptLabSelectModel,
                          selectedValue: _selectedModel,
                          items: models
                              .map(
                                (m) => PocketPickerItem<String>(
                                  value: m.id,
                                  title: m.name,
                                  trailingMeta: m.backend,
                                ),
                              )
                              .toList(growable: false),
                        );
                        if (picked != null && mounted) {
                          setState(() => _selectedModel = picked);
                        }
                      },
              ),
              const SizedBox(height: 16),
              PocketMinimalField(
                label: l10n.settingsPromptLabSystemPrompt,
                controller: _systemPromptController,
                minLines: 2,
                maxLines: 5,
              ),
              const SizedBox(height: 16),
              PocketMinimalField(
                label: l10n.settingsPromptLabUserPrompt,
                controller: _userPromptController,
                minLines: 2,
                maxLines: 6,
                helperText: l10n.settingsPromptLabTopicHelper('{{topic}}'),
                badgeText: '{{topic}}',
              ),
              const SizedBox(height: 16),
              PocketMinimalField(
                label: l10n.settingsPromptLabVariableValue,
                controller: _variableController,
                badgeText: '{{topic}}',
              ),
              const SizedBox(height: 20),
              PocketPrecisionBarSlider(
                label: l10n.temperature,
                hint: l10n.settingsPromptLabTempHint,
                value: _temperature,
                min: 0,
                max: 1.5,
                step: 0.05,
                decimals: 2,
                onChanged: (value) {
                  if (!_isRunning) setState(() => _temperature = value);
                },
              ),
              const SizedBox(height: 16),
              PocketPrecisionBarSlider(
                label: l10n.topP,
                hint: l10n.settingsTopPHint,
                value: _topP,
                min: 0.1,
                max: 1.0,
                step: 0.05,
                decimals: 2,
                onChanged: (value) {
                  if (!_isRunning) setState(() => _topP = value);
                },
              ),
              const SizedBox(height: 16),
              PocketPrecisionBarSlider(
                label: l10n.settingsTopK,
                hint: l10n.settingsPromptLabTopKHint,
                value: _topK.toDouble(),
                min: 1,
                max: 100,
                step: 1,
                decimals: 0,
                onChanged: (value) {
                  if (!_isRunning) setState(() => _topK = value.round());
                },
              ),
              const SizedBox(height: 16),
              PocketDotStepSelector<int>(
                label: l10n.replySettingsMaxTokens,
                options: const [
                  PocketSegmentOption(value: 256, label: '256'),
                  PocketSegmentOption(value: 512, label: '512'),
                  PocketSegmentOption(value: 1024, label: '1K'),
                  PocketSegmentOption(value: 1536, label: '1.5K'),
                  PocketSegmentOption(value: 2048, label: '2K'),
                ],
                selected:
                    const [256, 512, 1024, 1536, 2048].contains(_maxTokens)
                        ? _maxTokens
                        : 512,
                onChanged: (value) {
                  if (!_isRunning) setState(() => _maxTokens = value);
                },
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  PocketActionButton(
                    label: l10n.replySettingsReset,
                    variant: PocketButtonVariant.secondary,
                    onPressed: _isRunning
                        ? null
                        : () {
                            setState(() {
                              _temperature = 0.6;
                              _topP = 0.95;
                              _topK = 40;
                              _maxTokens = 512;
                            });
                          },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PocketActionButton(
                      label: _isRunning
                          ? l10n.settingsPromptLabRunning
                          : l10n.settingsPromptLabRun,
                      icon: LucideIcons.play,
                      variant: PocketButtonVariant.primary,
                      loading: _isRunning,
                      onPressed: _isRunning ? null : _runExperiment,
                    ),
                  ),
                ],
              ),
              if (_isRunning) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_outputResult != null) ...[
                const SizedBox(height: 24),
                Text(
                  l10n.settingsPromptLabOutput,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Card.outlined(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(
                      _outputResult!,
                      style: const TextStyle(fontFamily: 'CascadiaMono'),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      )),
    );
  }
}
