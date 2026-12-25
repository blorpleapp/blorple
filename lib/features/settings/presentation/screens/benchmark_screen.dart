// ignore_for_file: deprecated_member_use

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/inference_service.dart';
import '../../../../services/compatibility_report.dart';
import '../../../../services/device_spec_service.dart';
import '../../../../services/processor_comparison.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../chat/presentation/providers/models_provider.dart';

class BenchmarkRun {
  final String id;
  final String modelName;
  final DateTime timestamp;
  final int timeToFirstTokenMs;
  final double tokensPerSecond;
  final int totalTokens;
  final int totalTimeMs;
  final String promptType;
  final String backend;
  final String deviceArchitecture;
  final String? thermalState;
  final bool tokenCountsEstimated;

  BenchmarkRun({
    required this.id,
    required this.modelName,
    required this.timestamp,
    required this.timeToFirstTokenMs,
    required this.tokensPerSecond,
    required this.totalTokens,
    required this.totalTimeMs,
    required this.promptType,
    required this.backend,
    required this.deviceArchitecture,
    required this.thermalState,
    required this.tokenCountsEstimated,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'modelName': modelName,
        'timestamp': timestamp.toIso8601String(),
        'timeToFirstTokenMs': timeToFirstTokenMs,
        'tokensPerSecond': tokensPerSecond,
        'totalTokens': totalTokens,
        'totalTimeMs': totalTimeMs,
        'promptType': promptType,
        'backend': backend,
        'deviceArchitecture': deviceArchitecture,
        'thermalState': thermalState,
        'tokenCountsEstimated': tokenCountsEstimated,
      };

  factory BenchmarkRun.fromJson(Map<String, dynamic> json) => BenchmarkRun(
        id: json['id'] as String,
        modelName: json['modelName'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        timeToFirstTokenMs: (json['timeToFirstTokenMs'] as num).toInt(),
        tokensPerSecond: (json['tokensPerSecond'] as num).toDouble(),
        totalTokens: (json['totalTokens'] as num).toInt(),
        totalTimeMs: (json['totalTimeMs'] as num).toInt(),
        promptType: json['promptType'] as String? ?? 'Quick Test',
        backend: json['backend'] as String? ?? 'unknown',
        deviceArchitecture:
            json['deviceArchitecture'] as String? ?? 'not recorded',
        thermalState: json['thermalState'] as String?,
        tokenCountsEstimated: json['tokenCountsEstimated'] as bool? ?? true,
      );
}

enum BenchmarkPhase {
  idle,
  connecting,
  measuringTtft,
  generating,
  comparing,
  completed,
  error,
}

class BenchmarkState {
  final bool isRunning;
  final String status;
  final BenchmarkPhase phase;
  final String? errorMessage;
  final int liveTokens;
  final int liveTimeMs;
  final double liveTokensPerSecond;
  final List<BenchmarkRun> history;
  final BenchmarkRun? latestResult;

  /// The last comparison of processors and the model it was made with.
  final List<ProcessorResult> processors;
  final String? processorsModel;

  BenchmarkState({
    this.isRunning = false,
    this.status = '',
    this.phase = BenchmarkPhase.idle,
    this.errorMessage,
    this.liveTokens = 0,
    this.liveTimeMs = 0,
    this.liveTokensPerSecond = 0.0,
    this.history = const [],
    this.latestResult,
    this.processors = const [],
    this.processorsModel,
  });

  BenchmarkState copyWith({
    bool? isRunning,
    String? status,
    BenchmarkPhase? phase,
    String? errorMessage,
    int? liveTokens,
    int? liveTimeMs,
    double? liveTokensPerSecond,
    List<BenchmarkRun>? history,
    BenchmarkRun? latestResult,
    List<ProcessorResult>? processors,
    String? processorsModel,
  }) {
    return BenchmarkState(
      isRunning: isRunning ?? this.isRunning,
      status: status ?? this.status,
      phase: phase ?? this.phase,
      errorMessage: errorMessage ?? this.errorMessage,
      liveTokens: liveTokens ?? this.liveTokens,
      liveTimeMs: liveTimeMs ?? this.liveTimeMs,
      liveTokensPerSecond: liveTokensPerSecond ?? this.liveTokensPerSecond,
      history: history ?? this.history,
      latestResult: latestResult ?? this.latestResult,
      processors: processors ?? this.processors,
      processorsModel: processorsModel ?? this.processorsModel,
    );
  }
}

class BenchmarkNotifier extends Notifier<BenchmarkState> {
  @override
  BenchmarkState build() {
    _loadHistory();
    return BenchmarkState();
  }

  void _loadHistory() {
    final storage = ref.read(storageServiceProvider);
    final rawList = storage.getSetting('benchmark_history_runs') as List?;
    if (rawList != null) {
      try {
        final list = rawList
            .map(
              (e) => BenchmarkRun.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
        list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        state = state.copyWith(history: list);
      } catch (e) {
        debugPrint('Error loading benchmark history: $e');
      }
    }
  }

  Future<void> runBenchmark({
    required String prompt,
    required String promptType,
    required String modelId,
    required String backend,
  }) async {
    if (state.isRunning) return;

    state = state.copyWith(
      isRunning: true,
      status: 'Connecting to model...',
      phase: BenchmarkPhase.connecting,
      liveTokens: 0,
      liveTimeMs: 0,
      liveTokensPerSecond: 0.0,
      latestResult: null,
    );

    final stopwatch = Stopwatch()..start();
    final inferenceFactory = ref.read(inferenceServiceFactoryProvider);

    try {
      final service = await inferenceFactory.chooseForModel(modelId);
      state = state.copyWith(
        status: 'Running test prompt (measuring TTFT)...',
        phase: BenchmarkPhase.measuringTtft,
      );

      final request = ChatRequest(
        modelId: modelId,
        messages: [ChatRequestMessage(role: 'user', content: prompt)],
        temperature: 0.2, // Low for consistency
        topP: 0.9,
        topK: 40,
        maxTokens: 128,
      );

      final stream = service.chatStream(request);

      int? timeToFirstTokenMs;
      final buffer = StringBuffer();
      DateTime? firstTokenTime;
      final startTime = DateTime.now();

      await for (final chunk in stream) {
        final now = DateTime.now();
        if (timeToFirstTokenMs == null) {
          firstTokenTime = now;
          timeToFirstTokenMs = now.difference(startTime).inMilliseconds;
          state = state.copyWith(
            status: 'Generating tokens...',
            phase: BenchmarkPhase.generating,
          );
        }

        buffer.write(chunk.text);

        final elapsedSinceFirst =
            now.difference(firstTokenTime!).inMilliseconds;
        final words = RegExp(r'\S+').allMatches(buffer.toString()).length;
        final tokens = (words * 1.3).ceil();

        double tps = 0.0;
        if (elapsedSinceFirst > 0) {
          tps = (tokens / (elapsedSinceFirst / 1000.0));
        }

        state = state.copyWith(
          liveTokens: tokens,
          liveTimeMs: now.difference(startTime).inMilliseconds,
          liveTokensPerSecond: tps,
        );
      }

      stopwatch.stop();
      final totalTimeMs = stopwatch.elapsedMilliseconds;
      final words = RegExp(r'\S+').allMatches(buffer.toString()).length;
      final fallbackTokens = (words * 1.3).ceil();
      final metrics = await service.getMetrics();
      final totalTokens = metrics.completionTokens > 0
          ? metrics.completionTokens
          : fallbackTokens;

      final genTimeMs = totalTimeMs - (timeToFirstTokenMs ?? 0);
      final finalTps = metrics.tokensPerSecond > 0
          ? metrics.tokensPerSecond
          : genTimeMs > 0
              ? (totalTokens / (genTimeMs / 1000.0))
              : 0.0;
      final device = await DeviceSpecService().getHardwareProfile();

      final result = BenchmarkRun(
        id: const Uuid().v4(),
        modelName: modelId,
        timestamp: DateTime.now(),
        timeToFirstTokenMs: timeToFirstTokenMs ?? totalTimeMs,
        tokensPerSecond: finalTps,
        totalTokens: totalTokens,
        totalTimeMs: totalTimeMs,
        promptType: promptType,
        backend: backend,
        deviceArchitecture: device.cpuArchitecture,
        thermalState: device.thermalState,
        tokenCountsEstimated:
            metrics.completionTokens <= 0 || metrics.tokenCountsEstimated,
      );

      final updatedHistory = await _addToHistory([result]);

      state = state.copyWith(
        isRunning: false,
        status: 'Completed!',
        phase: BenchmarkPhase.completed,
        history: updatedHistory,
        latestResult: result,
      );
    } catch (e) {
      state = state.copyWith(
        isRunning: false,
        status: 'Error: ${e.toString()}',
        phase: BenchmarkPhase.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<List<BenchmarkRun>> _addToHistory(List<BenchmarkRun> runs) async {
    final history = [...runs, ...state.history];
    await ref.read(storageServiceProvider).saveSetting(
          'benchmark_history_runs',
          history.map((run) => run.toJson()).toList(),
        );
    return history;
  }

  ProcessorComparison? _comparison;

  /// Runs [modelId] on the CPU and the GPU, and on the NPU where it can.
  Future<void> compareProcessors(String modelId) async {
    if (state.isRunning) return;
    state = state.copyWith(
      isRunning: true,
      status: '',
      phase: BenchmarkPhase.connecting,
    );
    try {
      final device = ref.read(deviceSpecServiceProvider);
      final comparison = _comparison = ProcessorComparison(
        service: ref.read(inferenceServiceFactoryProvider).llamaCpp(),
        readDevice: () => device.getHardwareProfile(refresh: true),
      );
      final results = await comparison.run(
        modelId,
        onRound: (processor, round) => state = state.copyWith(
          phase: BenchmarkPhase.comparing,
          status: round == 0
              ? processor.name.toUpperCase()
              : '${processor.name.toUpperCase()} · $round/${comparison.rounds}',
        ),
      );
      final profile = await device.getHardwareProfile();
      final runs = [
        for (final result in results)
          if (result.error == null)
            BenchmarkRun(
              id: const Uuid().v4(),
              modelName: modelId,
              timestamp: DateTime.now(),
              timeToFirstTokenMs: result.firstWordMs,
              tokensPerSecond: result.tokensPerSecond,
              totalTokens: result.tokens,
              totalTimeMs: result.totalMs,
              promptType: 'Processor Test',
              backend: (result.used ?? result.requested).name.toUpperCase(),
              deviceArchitecture: profile.cpuArchitecture,
              thermalState: result.thermalState,
              tokenCountsEstimated: false,
            ),
      ];
      final history = runs.isEmpty ? state.history : await _addToHistory(runs);
      state = state.copyWith(
        isRunning: false,
        phase: BenchmarkPhase.completed,
        history: history,
        processors: results,
        processorsModel: modelId,
        latestResult: runs.isEmpty
            ? null
            : runs.reduce(
                (a, b) => b.tokensPerSecond > a.tokensPerSecond ? b : a,
              ),
      );
    } catch (error) {
      state = state.copyWith(
        isRunning: false,
        status: 'Error: $error',
        phase: BenchmarkPhase.error,
        errorMessage: '$error',
      );
    } finally {
      _comparison = null;
    }
  }

  void stopComparison() => _comparison?.cancel();

  Future<void> clearHistory() async {
    final storage = ref.read(storageServiceProvider);
    await storage.saveSetting('benchmark_history_runs', []);
    state = BenchmarkState();
  }
}

final benchmarkProvider = NotifierProvider<BenchmarkNotifier, BenchmarkState>(
  BenchmarkNotifier.new,
);

class BenchmarkScreen extends ConsumerStatefulWidget {
  const BenchmarkScreen({super.key});

  @override
  ConsumerState<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends ConsumerState<BenchmarkScreen> {
  String _selectedPromptType = 'Quick Test';
  String? _selectedModelId;
  final TextEditingController _customPromptController = TextEditingController(
    text: 'Briefly write a three-word motto for an AI program.',
  );

  final Map<String, String> _prompts = {
    'Quick Test': 'Briefly explain the word "Pocket" in one short sentence.',
    'Complex Reasoning':
        'A box contains 3 red balls and 7 blue balls. If you draw 2 balls without replacement, what is the probability that both are red? Explain step-by-step.',
  };

  @override
  void dispose() {
    _customPromptController.dispose();
    super.dispose();
  }

  String _statusText(AppLocalizations l10n, BenchmarkState state) {
    switch (state.phase) {
      case BenchmarkPhase.connecting:
        return l10n.settingsBenchmarkConnecting;
      case BenchmarkPhase.measuringTtft:
        return l10n.settingsBenchmarkMeasuringTtft;
      case BenchmarkPhase.generating:
        return l10n.settingsBenchmarkGenerating;
      case BenchmarkPhase.completed:
        return l10n.settingsBenchmarkCompleted;
      case BenchmarkPhase.error:
        return l10n.settingsErrorPrefix(state.errorMessage ?? '');
      case BenchmarkPhase.comparing:
      case BenchmarkPhase.idle:
        return state.status;
    }
  }

  String _promptTypeLabel(AppLocalizations l10n, String promptType) {
    switch (promptType) {
      case 'Quick Test':
        return l10n.settingsBenchmarkQuickTest;
      case 'Complex Reasoning':
        return l10n.settingsBenchmarkComplexReasoning;
      case 'Custom Prompt':
        return l10n.settingsBenchmarkCustomPrompt;
      case 'Processor Test':
        return l10n.settingsBenchmarkProcessorTest;
      default:
        return promptType;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(benchmarkProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final storage = ref.watch(storageServiceProvider);
    final currentModel =
        storage.getSetting(AppConstants.defaultModelKey) ?? 'llama3';

    final modelsAsync = ref.watch(unifiedModelsProvider);
    final availableModels = modelsAsync.value ?? [];
    if (_selectedModelId == null && availableModels.isNotEmpty) {
      final hasDefault = availableModels.any((m) => m.id == currentModel);
      _selectedModelId = hasDefault ? currentModel : availableModels.first.id;
    }

    // Calculate comparative metrics compared to average
    double averageTps = 0.0;
    if (state.history.isNotEmpty) {
      final total = state.history.fold<double>(
        0.0,
        (acc, run) => acc + run.tokensPerSecond,
      );
      averageTps = total / state.history.length;
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.settingsBenchmarkTitle,
        onBack: () => context.pop(),
        actions: [
          if ((state.latestResult != null || state.history.isNotEmpty) &&
              !state.isRunning)
            AppIconButton(
              icon: const AppIconSpec(LucideIcons.share2),
              size: 19,
              tooltip: l10n.settingsBenchmarkShareTooltip,
              onPressed: () {
                final run = state.latestResult ?? state.history.first;
                final summary = 'Blorple On-Device Benchmark\n'
                    'Model: ${run.modelName}\n'
                    'Backend: ${run.backend}\n'
                    'Decode speed: ${run.tokensPerSecond.toStringAsFixed(1)} tok/s\n'
                    'Time to first token: ${run.timeToFirstTokenMs} ms\n'
                    'Tokens: ${run.totalTokens} in ${(run.totalTimeMs / 1000).toStringAsFixed(2)}s\n'
                    'Architecture: ${run.deviceArchitecture}'
                    '${run.thermalState != null ? ' · Thermal: ${run.thermalState}' : ''}';
                SharePlus.instance.share(
                  ShareParams(
                    text: summary,
                    subject: 'Blorple Benchmark · ${run.modelName}',
                  ),
                );
              },
            ),
          if (state.history.isNotEmpty && !state.isRunning)
            AppIconButton(
              icon: AppIcons.deleteSweepOutlined,
              size: 19,
              tooltip: l10n.settingsBenchmarkClearHistoryTooltip,
              onPressed: () async {
                final confirm = await showGlassDialog<bool>(
                  context: context,
                  builder: (ctx) => GlassDialog.alert(
                    title: Text(l10n.settingsBenchmarkClearHistoryTitle),
                    content: Text(l10n.settingsBenchmarkClearHistoryBody),
                    actions: [
                      PocketActionButton(
                        label: l10n.cancel,
                        variant: PocketButtonVariant.secondary,
                        onPressed: () => Navigator.pop(ctx, false),
                      ),
                      PocketActionButton(
                        label: l10n.errorLogClear,
                        variant: PocketButtonVariant.danger,
                        onPressed: () => Navigator.pop(ctx, true),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  ref.read(benchmarkProvider.notifier).clearHistory();
                }
              },
            ),
        ],
      ),
      body: AppBarFade(
          child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16.0,
          LiquidGlassDetachedAppBar.bodyInset(context) + 16.0,
          16.0,
          16.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Model Selection card
            Text(
              l10n.settingsBenchmarkTargetModel,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            modelsAsync.when(
              data: (models) {
                if (models.isEmpty) {
                  return GlassPanel(
                    radius: 22,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          const LiquidGlassIconBadge(
                            icon: Icons.error_outline_rounded,
                            tone: GlassIconTone.destructive,
                            size: 38,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.settingsBenchmarkNoModels,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Re-sync _selectedModelId if it's not valid
                if (_selectedModelId == null ||
                    !models.any((m) => m.id == _selectedModelId)) {
                  _selectedModelId = models.first.id;
                }

                final selectedModel =
                    models.firstWhere((m) => m.id == _selectedModelId);

                return GlassPanel(
                  radius: 22,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const LiquidGlassIconBadge(
                              icon: Icons.model_training,
                              tone: GlassIconTone.neutral,
                              size: 40,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: PocketGlassSelectRow(
                                value:
                                    '${selectedModel.isLocal ? '📁 ' : '☁️ '}${selectedModel.name}',
                                metaBadge: selectedModel.backend,
                                onTap: state.isRunning
                                    ? null
                                    : () async {
                                        final picked =
                                            await PocketGlassPickerSheet.show<
                                                String>(
                                          context: context,
                                          title:
                                              l10n.settingsBenchmarkTargetModel,
                                          selectedValue: _selectedModelId,
                                          items: models
                                              .map(
                                                (m) => PocketPickerItem<String>(
                                                  value: m.id,
                                                  title: m.name,
                                                  trailingMeta: m.backend,
                                                  icon: m.isLocal
                                                      ? LucideIcons.hardDrive
                                                      : LucideIcons.cloud,
                                                ),
                                              )
                                              .toList(growable: false),
                                        );
                                        if (picked != null && mounted) {
                                          setState(
                                              () => _selectedModelId = picked);
                                        }
                                      },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.settingsBenchmarkRuntimeNote(
                            selectedModel.backend,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (e, s) =>
                  Text(l10n.settingsBenchmarkLoadModelsError('$e')),
            ),
            const SizedBox(height: 16),

            // Prompt Selector card
            Text(
              l10n.settingsBenchmarkScenario,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            GlassPanel(
              radius: 22,
              child: Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  children: [
                    PocketGlassSegmentedControl<String>(
                      height: 42,
                      selected: _selectedPromptType,
                      options: [
                        PocketSegmentOption(
                          value: 'Quick Test',
                          label: l10n.settingsBenchmarkQuickTest,
                        ),
                        PocketSegmentOption(
                          value: 'Complex Reasoning',
                          label: l10n.settingsBenchmarkComplexReasoning,
                        ),
                        PocketSegmentOption(
                          value: 'Custom Prompt',
                          label: l10n.settingsBenchmarkCustomPrompt,
                        ),
                      ],
                      onChanged: state.isRunning
                          ? null
                          : (val) {
                              setState(() => _selectedPromptType = val);
                            },
                    ),
                    if (_selectedPromptType == 'Custom Prompt') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _customPromptController,
                        enabled: !state.isRunning,
                        decoration: InputDecoration(
                          hintText: l10n.settingsBenchmarkCustomPromptHint,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Start Test Button
            if (!state.isRunning) ...[
              SizedBox(
                width: double.infinity,
                child: PocketActionButton(
                  label: l10n.settingsBenchmarkStartTest,
                  icon: Icons.rocket_launch,
                  height: 50,
                  onPressed: () {
                    HapticFeedback.heavyImpact();
                    final p = _selectedPromptType == 'Custom Prompt'
                        ? _customPromptController.text
                        : _prompts[_selectedPromptType]!;
                    if (_selectedModelId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.settingsBenchmarkSelectModelFirst),
                        ),
                      );
                      return;
                    }
                    ref.read(benchmarkProvider.notifier).runBenchmark(
                          prompt: p,
                          promptType: _selectedPromptType,
                          modelId: _selectedModelId!,
                          backend: availableModels
                              .firstWhere(
                                (model) => model.id == _selectedModelId,
                              )
                              .backend,
                        );
                  },
                ),
              ),
              if (availableModels.any(
                (model) => model.id == _selectedModelId && model.isLocal,
              )) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: PocketActionButton(
                    label: l10n.settingsBenchmarkCompare,
                    icon: Icons.compare_arrows_rounded,
                    variant: PocketButtonVariant.secondary,
                    height: 50,
                    onPressed: () => ref
                        .read(benchmarkProvider.notifier)
                        .compareProcessors(_selectedModelId!),
                  ),
                ),
              ],
            ] else if (state.phase == BenchmarkPhase.comparing) ...[
              GlassPanel(
                radius: 22,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          state.status,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      PocketActionButton(
                        label: l10n.cancel,
                        variant: PocketButtonVariant.secondary,
                        height: 48,
                        onPressed:
                            ref.read(benchmarkProvider.notifier).stopComparison,
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              // Live Progress Panel
              GlassPanel(
                radius: 22,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _statusText(l10n, state),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildLiveStatColumn(
                            theme,
                            '${state.liveTokensPerSecond.toStringAsFixed(1)} t/s',
                            l10n.settingsBenchmarkLiveSpeed,
                          ),
                          _buildLiveStatColumn(
                            theme,
                            l10n.settingsBenchmarkApproxTokens(
                              state.liveTokens,
                            ),
                            l10n.settingsBenchmarkApproxLiveTokens,
                          ),
                          _buildLiveStatColumn(
                            theme,
                            '${(state.liveTimeMs / 1000.0).toStringAsFixed(1)}s',
                            l10n.settingsBenchmarkElapsedTime,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),

            if (state.phase == BenchmarkPhase.error) ...[
              AppBanner(
                kind: AppBannerKind.error,
                liveRegion: true,
                message: _statusText(l10n, state),
              ),
              const SizedBox(height: 24),
            ],
            if (state.processors.isNotEmpty) ...[
              Text(
                l10n.settingsBenchmarkProcessorTest,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              for (final result in state.processors) ...[
                _ProcessorCard(result),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 14),
            ],

            // Latest Result Display
            if (state.latestResult != null) ...[
              Text(
                l10n.settingsBenchmarkLatestResults,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      theme,
                      Icons.bolt,
                      '${state.latestResult!.tokensPerSecond.toStringAsFixed(1)} t/s',
                      l10n.settingsBenchmarkGenerationSpeed,
                      colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      theme,
                      Icons.timer_outlined,
                      '${state.latestResult!.timeToFirstTokenMs} ms',
                      l10n.settingsBenchmarkTimeToFirstToken,
                      state.latestResult!.timeToFirstTokenMs < 1000
                          ? colorScheme.onSurface
                          : colorScheme.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      theme,
                      Icons.format_align_left,
                      l10n.usageTokens('${state.latestResult!.totalTokens}'),
                      state.latestResult!.tokenCountsEstimated
                          ? l10n.settingsBenchmarkEstimatedOutput
                          : l10n.settingsBenchmarkMeasuredOutput,
                      colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildMetricCard(
                      theme,
                      Icons.hourglass_empty,
                      '${(state.latestResult!.totalTimeMs / 1000.0).toStringAsFixed(2)}s',
                      l10n.settingsBenchmarkTotalDuration,
                      colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              PocketActionButton(
                onPressed: () => _copyCompatibilityReport(state.latestResult!),
                icon: Icons.assignment_outlined,
                variant: PocketButtonVariant.secondary,
                label: l10n.settingsBenchmarkCopyReport,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.settingsBenchmarkCopyReportNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // History Panel
            Text(
              l10n.settingsBenchmarkHistory,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            state.history.isEmpty
                ? M3EmptyState(
                    icon: Icons.history_toggle_off,
                    title: l10n.settingsBenchmarkNoPastRuns,
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: state.history.length,
                    itemBuilder: (context, index) {
                      final run = state.history[index];
                      final isFaster =
                          averageTps > 0 && run.tokensPerSecond > averageTps;
                      final percentDiff = averageTps > 0
                          ? (((run.tokensPerSecond - averageTps) / averageTps) *
                                  100)
                              .abs()
                          : 0.0;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GlassPanel(
                          radius: 20,
                          child: Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 8.0,
                              ),
                              leading: const LiquidGlassIconBadge(
                                icon: Icons.offline_bolt_outlined,
                                tone: GlassIconTone.neutral,
                                size: 40,
                              ),
                              title: Text(
                                '${run.tokensPerSecond.toStringAsFixed(1)} t/s • ${run.timeToFirstTokenMs}ms TTFT',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.settingsBenchmarkHistoryModel(
                                      run.modelName,
                                      _promptTypeLabel(l10n, run.promptType),
                                    ),
                                  ),
                                  Text(
                                    l10n.settingsBenchmarkHistoryDate(
                                      run.timestamp
                                          .toLocal()
                                          .toString()
                                          .split('.')[0],
                                    ),
                                  ),
                                  Text(
                                    run.thermalState == null
                                        ? l10n.settingsBenchmarkHistoryBackend(
                                            run.backend,
                                            run.deviceArchitecture,
                                          )
                                        : l10n.settingsBenchmarkHistoryThermal(
                                            run.backend,
                                            run.deviceArchitecture,
                                            run.thermalState!,
                                          ),
                                  ),
                                  if (run.tokenCountsEstimated)
                                    Text(
                                      l10n.settingsBenchmarkTokenCountEstimated,
                                    ),
                                ],
                              ),
                              trailing: averageTps > 0 && percentDiff > 1.0
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isFaster
                                            ? colorScheme.onSurface
                                                .withValues(alpha: 0.08)
                                            : colorScheme.errorContainer
                                                .withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${isFaster ? '+' : '-'}${percentDiff.toStringAsFixed(0)}%',
                                        style: TextStyle(
                                          color: isFaster
                                              ? colorScheme.onSurface
                                              : colorScheme.onErrorContainer,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ],
        ),
      )),
    );
  }

  Future<void> _copyCompatibilityReport(BenchmarkRun run) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final state = ref.read(benchmarkProvider);
    try {
      final profile = await ref.read(deviceHardwareProfileProvider.future);
      final info = await PackageInfo.fromPlatform();
      final report = CompatibilityReport(
        generatedAtUtc: DateTime.now().toUtc(),
        appVersion: info.version,
        androidRelease: profile.androidVersion,
        cpuArchitecture: profile.cpuArchitecture,
        cpuCores: profile.cpuCores,
        chip: profile.socModel,
        totalRamGB: profile.totalRamGB,
        availableRamGB: profile.availableRamGB,
        freeStorageGB: profile.availableStorageGB,
        thermalState: run.thermalState ?? profile.thermalState,
        modelName: run.modelName,
        backend: run.backend,
        promptType: run.promptType,
        timeToFirstTokenMs: run.timeToFirstTokenMs,
        tokensPerSecond: run.tokensPerSecond,
        totalTokens: run.totalTokens,
        totalTimeMs: run.totalTimeMs,
        tokenCountsEstimated: run.tokenCountsEstimated,
        processors: state.processorsModel == run.modelName
            ? state.processors
            : const [],
      );
      await Clipboard.setData(ClipboardData(text: report.toMarkdown()));
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.settingsBenchmarkReportCopied),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.settingsBenchmarkReportFailed('$error'))),
      );
    }
  }

  Widget _buildLiveStatColumn(ThemeData theme, String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    ThemeData theme,
    IconData icon,
    String value,
    String label,
    Color fg,
  ) {
    return GlassPanel(
      radius: 18,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProcessorCard extends StatelessWidget {
  final ProcessorResult result;

  const _ProcessorCard(this.result);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    String seconds(int ms) => (ms / 1000).toStringAsFixed(1);
    final ran = result.error == null;
    final note = !ran
        ? l10n.settingsBenchmarkDidNotRun
        : !result.answeredCorrectly
            ? l10n.settingsBenchmarkWrongAnswer
            : result.fellBack
                ? l10n.settingsBenchmarkRanOn(result.used!.name.toUpperCase())
                : null;
    return GlassPanel(
      radius: 20,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    result.requested.name.toUpperCase(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (ran)
                  Text(
                    '${result.tokensPerSecond.toStringAsFixed(1)} t/s',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            if (ran) ...[
              const SizedBox(height: 4),
              Text(
                l10n.settingsBenchmarkProcessorDetail(
                  seconds(result.firstWordMs),
                  seconds(result.readyMs),
                  (result.peakMemoryBytes / 1e9).toStringAsFixed(1),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(
                note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: ran && result.answeredCorrectly
                      ? colors.onSurfaceVariant
                      : colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
