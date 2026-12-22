import 'dart:math' as math;

import 'package:llamadart/llamadart.dart' show KvCacheType;

import 'device_spec_service.dart';
import 'gguf_header_parser.dart';
import 'gguf_starter_catalog.dart';
import 'inference_service.dart';
import 'llama_cpp_inference_service.dart';
import 'memory_estimator.dart';

/// How safely a candidate model can run on the current device.
enum ModelFitDecision {
  /// Comfortably fits within device RAM and processor budget.
  safe,

  /// Tight or high-risk fit; may slow down, stutter, or crash under load.
  warn,

  /// Exceeds device RAM or is an incompatible bundle; must not be executed.
  block,
}

/// On-device model runtime families packaged in Android APKs.
enum LocalModelRuntimeKind { gguf, liteRtLm, cactus }

/// Native on-device runtime availability for a device's CPU ABI.
///
/// - `arm64-v8a` / `arm64` / `aarch64`: both llama.cpp and Cactus are present.
/// - Android `x86_64` / `android_x64`: llama.cpp (GGUF) is present; Cactus is missing.
/// - 32-bit `armeabi-v7a` / `armeabi` / `x86`: no native model runtime is present.
class DeviceAbiRuntimeSupport {
  final String primaryAbi;
  final bool supportsLlamaCpp;
  final bool supportsCactus;

  const DeviceAbiRuntimeSupport({
    required this.primaryAbi,
    required this.supportsLlamaCpp,
    required this.supportsCactus,
  });

  bool get supportsAnyLocalRuntime => supportsLlamaCpp || supportsCactus;

  bool supportsRuntime(LocalModelRuntimeKind runtime) => switch (runtime) {
        LocalModelRuntimeKind.gguf ||
        LocalModelRuntimeKind.liteRtLm =>
          supportsLlamaCpp,
        LocalModelRuntimeKind.cactus => supportsCactus,
      };

  factory DeviceAbiRuntimeSupport.fromCpuArchitecture(String cpuArchitecture) {
    final tokens = cpuArchitecture
        .split(',')
        .map((part) => part.trim().toLowerCase())
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    final primary = tokens.isEmpty ? 'unknown' : tokens.first;

    bool hasToken(bool Function(String token) test) => tokens.any(test);

    if (hasToken((t) => t.contains('arm64') || t.contains('aarch64'))) {
      return DeviceAbiRuntimeSupport(
        primaryAbi: primary,
        supportsLlamaCpp: true,
        supportsCactus: true,
      );
    }

    if (hasToken((t) => t == 'x86_64' || t == 'android_x64')) {
      return DeviceAbiRuntimeSupport(
        primaryAbi: primary,
        supportsLlamaCpp: true,
        supportsCactus: false,
      );
    }

    if (hasToken(
      (t) =>
          t.contains('armeabi') ||
          t == 'armv7' ||
          t == 'android_arm' ||
          t == 'x86' ||
          t == 'android_ia32' ||
          t == 'ia32',
    )) {
      return DeviceAbiRuntimeSupport(
        primaryAbi: primary,
        supportsLlamaCpp: false,
        supportsCactus: false,
      );
    }

    return DeviceAbiRuntimeSupport(
      primaryAbi: primary,
      supportsLlamaCpp: true,
      supportsCactus: true,
    );
  }
}

/// Pre-download estimate for catalog and Hugging Face listings.
enum PreDownloadFitStatus {
  /// Estimated runtime RAM fits within device budget.
  fits,

  /// Tight or high-risk estimated fit; may stutter or fail under load.
  tight,

  /// Estimated runtime RAM exceeds physical RAM or variant is incompatible.
  tooLarge,

  /// Model file size or device RAM is unknown; never assumed to fit.
  unknown,
}

/// Result of estimating whether a downloadable model fits on the current phone.
class PreDownloadFitResult {
  final PreDownloadFitStatus status;
  final double? estimatedRamGb;
  final double? safeBudgetGb;
  final bool isIncompatibleFormat;

  const PreDownloadFitResult({
    required this.status,
    this.estimatedRamGb,
    this.safeBudgetGb,
    this.isIncompatibleFormat = false,
  });

  /// True only when both size and device RAM are known and the model fits.
  bool get fitsPhone => status == PreDownloadFitStatus.fits;

  /// Sort priority: fits (0), tight (1), too large (2), unknown (3).
  int get sortRank => switch (status) {
        PreDownloadFitStatus.fits => 0,
        PreDownloadFitStatus.tight => 1,
        PreDownloadFitStatus.tooLarge => 2,
        PreDownloadFitStatus.unknown => 3,
      };
}

/// One dynamically recommended model tailored to the user's device hardware.
class DynamicModelSuggestion {
  /// Installed local model id (when [isInstalled] is true) or catalog model id.
  final String id;
  final String name;
  final int sizeBytes;
  final String formatLabel;
  final String fitNote;
  final bool isInstalled;

  /// Optional Hugging Face repo (e.g. `unsloth/Qwen3-1.7B-GGUF`) for quick
  /// lookup in Model Store when not yet installed.
  final String? hfRepo;

  const DynamicModelSuggestion({
    required this.id,
    required this.name,
    required this.sizeBytes,
    required this.formatLabel,
    required this.fitNote,
    required this.isInstalled,
    this.hfRepo,
  });

  String get formattedSize {
    final gb = sizeBytes / (1024 * 1024 * 1024);
    if (gb >= 1.0) return '${gb.toStringAsFixed(2)} GB';
    return '${(sizeBytes / (1024 * 1024)).round()} MB';
  }
}

/// Full hardware-aware compatibility verdict plus dynamic suggestions.
class ModelFitAssessment {
  final ModelFitDecision decision;
  final String modelName;
  final String headline;
  final String explanation;
  final String deviceSummary;
  final RuntimeMemoryEstimate? memoryEstimate;
  final List<DynamicModelSuggestion> suggestions;
  final bool isIncompatibleFormat;

  const ModelFitAssessment({
    required this.decision,
    required this.modelName,
    required this.headline,
    required this.explanation,
    required this.deviceSummary,
    required this.suggestions,
    this.memoryEstimate,
    this.isIncompatibleFormat = false,
  });

  bool get shouldWarnOrBlock => decision != ModelFitDecision.safe;
  bool get isBlocked => decision == ModelFitDecision.block;
}

/// Evaluates whether a local model fits the user's real-time RAM, CPU cores,
/// architecture, and runtime format, and dynamically recommends models that fit
/// this exact device (never a hardcoded single model).
class DeviceModelFitService {
  const DeviceModelFitService();

  static const _gib = 1024 * 1024 * 1024;

  /// Realistic safe RAM budget based on total physical RAM (Android reclaims
  /// cached background apps automatically, so transient `availMem` undercounts
  /// usable memory and drops while an active model is already resident).
  double _safeTotalRamBudgetGb(DeviceHardwareProfile profile) {
    final total = profile.totalRamGB;
    final tier = DeviceMemoryTier.fromTotalRamGb(total);
    if (total != null && total > 0) {
      return total * tier.maxTotalRamShare;
    }
    final available = profile.availableRamGB;
    if (available != null && available > 0) {
      return available * tier.maxAvailableRamShare;
    }
    return 3.0;
  }

  /// Maximum comfortable weight file size in GiB derived dynamically from
  /// device RAM + processor cores + architecture (32-bit vs 64-bit).
  double dynamicWeightCeilingGb(DeviceHardwareProfile profile) {
    final ramBudgetGb = _safeTotalRamBudgetGb(profile);

    // Reserve ~28% of the safe budget for KV cache + compute buffers.
    var weightCeiling = ramBudgetGb * 0.72;

    // Factor in processor cores and 32-bit vs 64-bit address space so slower
    // CPUs receive smaller, faster models instead of multi-billion sluggish ones.
    if (!profile.is64Bit) {
      weightCeiling = math.min(weightCeiling, 0.9);
    } else if (profile.cpuCores <= 4) {
      weightCeiling = math.min(weightCeiling, 1.4);
    } else if (profile.cpuCores <= 6) {
      weightCeiling = math.min(weightCeiling, 2.5);
    }

    // Penalize slightly if device is already thermally throttled.
    final thermal = profile.thermalState?.toLowerCase();
    if (const {'severe', 'critical', 'emergency', 'shutdown'}
        .contains(thermal)) {
      weightCeiling *= 0.80;
    }

    return weightCeiling.clamp(0.40, 10.0);
  }

  /// Dynamically picks the best-fitting models for [profile]:
  /// 1. Installed local models that safely fit (excluding [excludeModelId]),
  ///    so the user can switch immediately with one tap.
  /// 2. Best-matched models from the catalog whose estimated runtime RAM fits
  ///    comfortably inside this device's RAM + CPU ceiling (largest capable
  ///    comfortable picks first).
  List<DynamicModelSuggestion> suggestModelsForDevice({
    required DeviceHardwareProfile profile,
    List<LLMModel> installedModels = const [],
    String? excludeModelId,
    int maxSuggestions = 3,
    int contextSize = 4096,
    bool liteMode = false,
  }) {
    final ceilingGb = dynamicWeightCeilingGb(profile);
    final excludeLower = excludeModelId?.toLowerCase();
    final suggestions = <DynamicModelSuggestion>[];
    final seenIds = <String>{};

    // 1. Check already-installed local models that actually fit and are runnable.
    final safeInstalled = <(LLMModel, double)>[];
    for (final m in installedModels) {
      if (m.backend != InferenceBackend.local) continue;
      if (excludeLower != null && m.id.toLowerCase() == excludeLower) continue;
      final sizeBytes = m.sizeBytes ?? 0;
      if (sizeBytes <= 0) continue;
      if (LlamaCppInferenceService.incompatibleLiteRtBundleReason(m.id) !=
          null) {
        continue;
      }
      final sizeGb = sizeBytes / _gib;
      if (sizeGb <= ceilingGb * 1.15) {
        safeInstalled.add((m, sizeGb));
      }
    }
    // Prefer the most capable installed model that still fits comfortably.
    safeInstalled.sort((a, b) => b.$2.compareTo(a.$2));
    for (final (model, _) in safeInstalled) {
      if (suggestions.length >= maxSuggestions) break;
      seenIds.add(model.id.toLowerCase());
      suggestions.add(
        DynamicModelSuggestion(
          id: model.id,
          name: model.name,
          sizeBytes: model.sizeBytes ?? 0,
          formatLabel: 'Installed',
          fitNote: 'Ready on device · fits your ${profile.processorSummary}',
          isInstalled: true,
        ),
      );
    }

    // 2. Score starter catalog entries dynamically against this device's RAM
    //    and CPU ceiling so every phone gets hardware-appropriate picks.
    final catalogPool =
        liteMode ? ggufLiteStarterCatalog() : ggufStarterCatalog;
    final scoredCatalog = <(GgufStarterModel, double, MemoryFitVerdict)>[];
    for (final entry in catalogPool) {
      if (excludeLower != null && entry.id.toLowerCase() == excludeLower) {
        continue;
      }
      if (seenIds.contains(entry.id.toLowerCase())) continue;
      final totalBytes = entry.sizeBytes + (entry.companion?.sizeBytes ?? 0);
      final sizeGb = totalBytes / _gib;
      if (sizeGb > ceilingGb * 1.10) continue;
      final verdict = sizeGb <= ceilingGb * 0.85
          ? MemoryFitVerdict.safe
          : MemoryFitVerdict.tight;
      // Score: closest to ~72% of the device's dynamic ceiling gets top priority
      // (fast + smart, never under-powered or over-allocated).
      final targetGb = ceilingGb * 0.72;
      final distance = (sizeGb - targetGb).abs();
      final bonus =
          entry.verifiedOnDevice ? -0.15 : (entry.featured ? -0.05 : 0);
      scoredCatalog.add((entry, distance + bonus, verdict));
    }

    scoredCatalog.sort((a, b) => a.$2.compareTo(b.$2));

    // If the device is extremely constrained and nothing passed the strict
    // filter, always offer the smallest starter model dynamically.
    if (scoredCatalog.isEmpty && suggestions.isEmpty) {
      final smallest = [...catalogPool]
        ..sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
      if (smallest.isNotEmpty) {
        final pick = smallest.first;
        suggestions.add(
          DynamicModelSuggestion(
            id: pick.id,
            name: pick.name,
            sizeBytes: pick.sizeBytes,
            formatLabel: 'GGUF',
            fitNote: 'Lightest pick for ${profile.hardwareSummary}',
            isInstalled: false,
            hfRepo: pick.repo,
          ),
        );
      }
    } else {
      for (final (entry, _, verdict) in scoredCatalog) {
        if (suggestions.length >= maxSuggestions) break;
        final totalBytes = entry.sizeBytes + (entry.companion?.sizeBytes ?? 0);
        suggestions.add(
          DynamicModelSuggestion(
            id: entry.id,
            name: entry.name,
            sizeBytes: totalBytes,
            formatLabel: entry.companion != null ? 'Vision · GGUF' : 'GGUF',
            fitNote: verdict == MemoryFitVerdict.safe
                ? 'Fast fit for your RAM & CPU'
                : 'Balanced fit for your device',
            isInstalled: false,
            hfRepo: entry.repo,
          ),
        );
      }
    }

    return suggestions;
  }

  /// Checks which native on-device runtimes are supported on [profile]'s ABI.
  DeviceAbiRuntimeSupport abiRuntimeSupport(DeviceHardwareProfile? profile) {
    if (profile == null) {
      return const DeviceAbiRuntimeSupport(
        primaryAbi: 'unknown',
        supportsLlamaCpp: true,
        supportsCactus: true,
      );
    }
    return DeviceAbiRuntimeSupport.fromCpuArchitecture(profile.cpuArchitecture);
  }

  /// Pre-download estimate for Model Store and Hugging Face entries.
  ///
  /// Uses the same runtime RAM estimator as [evaluate]. When either the model
  /// size or the device RAM is unknown, returns [PreDownloadFitStatus.unknown]
  /// and never claims the model fits.
  PreDownloadFitResult estimatePreDownloadFit({
    required DeviceHardwareProfile? profile,
    required int? sizeBytes,
    int projectorBytes = 0,
    int contextSize = 4096,
    String? modelName,
    String? filePath,
    KvCacheType cacheTypeK = KvCacheType.q8_0,
    KvCacheType cacheTypeV = KvCacheType.q8_0,
  }) {
    if (filePath != null &&
        LlamaCppInferenceService.incompatibleLiteRtBundleReason(filePath) !=
            null) {
      return const PreDownloadFitResult(
        status: PreDownloadFitStatus.tooLarge,
        isIncompatibleFormat: true,
      );
    }
    if (profile == null || sizeBytes == null || sizeBytes <= 0) {
      return const PreDownloadFitResult(status: PreDownloadFitStatus.unknown);
    }
    final totalRam = profile.totalRamGB;
    final availableRam = profile.availableRamGB;
    final hasRam = (totalRam != null && totalRam > 0) ||
        (availableRam != null && availableRam > 0);
    if (!hasRam) {
      return const PreDownloadFitResult(status: PreDownloadFitStatus.unknown);
    }

    final assessment = evaluate(
      profile: profile,
      modelName: modelName ?? filePath ?? 'Model',
      modelBytes: sizeBytes,
      filePath: filePath,
      projectorBytes: projectorBytes,
      contextSize: contextSize,
      cacheTypeK: cacheTypeK,
      cacheTypeV: cacheTypeV,
    );
    final estGb = assessment.memoryEstimate?.totalGb;
    final safeBudget = _safeTotalRamBudgetGb(profile);

    if (assessment.isIncompatibleFormat) {
      return PreDownloadFitResult(
        status: PreDownloadFitStatus.tooLarge,
        estimatedRamGb: estGb,
        safeBudgetGb: safeBudget,
        isIncompatibleFormat: true,
      );
    }

    if (totalRam == null && availableRam != null && estGb != null) {
      if (estGb >= availableRam * 1.15) {
        return PreDownloadFitResult(
          status: PreDownloadFitStatus.tooLarge,
          estimatedRamGb: estGb,
          safeBudgetGb: safeBudget,
        );
      }
      if (estGb > safeBudget * 1.05) {
        return PreDownloadFitResult(
          status: PreDownloadFitStatus.tight,
          estimatedRamGb: estGb,
          safeBudgetGb: safeBudget,
        );
      }
    }

    return switch (assessment.decision) {
      ModelFitDecision.safe => PreDownloadFitResult(
          status: PreDownloadFitStatus.fits,
          estimatedRamGb: estGb,
          safeBudgetGb: safeBudget,
        ),
      ModelFitDecision.warn => PreDownloadFitResult(
          status: PreDownloadFitStatus.tight,
          estimatedRamGb: estGb,
          safeBudgetGb: safeBudget,
        ),
      ModelFitDecision.block => PreDownloadFitResult(
          status: PreDownloadFitStatus.tooLarge,
          estimatedRamGb: estGb,
          safeBudgetGb: safeBudget,
        ),
    };
  }

  /// Comparator that sorts models best-fit first and unknown last.
  int comparePreDownloadFit({
    required PreDownloadFitResult aFit,
    required int? aSizeBytes,
    required PreDownloadFitResult bFit,
    required int? bSizeBytes,
    DeviceHardwareProfile? profile,
  }) {
    final rankCmp = aFit.sortRank.compareTo(bFit.sortRank);
    if (rankCmp != 0) return rankCmp;
    if (aFit.status == PreDownloadFitStatus.fits &&
        profile != null &&
        aSizeBytes != null &&
        bSizeBytes != null) {
      final targetBytes =
          (dynamicWeightCeilingGb(profile) * 0.72 * _gib).round();
      final aDist = (aSizeBytes - targetBytes).abs();
      final bDist = (bSizeBytes - targetBytes).abs();
      final distCmp = aDist.compareTo(bDist);
      if (distCmp != 0) return distCmp;
    }
    if (aSizeBytes != null && bSizeBytes != null) {
      return aSizeBytes.compareTo(bSizeBytes);
    }
    if (aSizeBytes != null) return -1;
    if (bSizeBytes != null) return 1;
    return 0;
  }

  /// Evaluates a model before loading, running, or downloading.
  ///
  /// When [isAlreadyLoaded] is true, the model is already resident in memory
  /// and running, so transient OS `availableRamGB` fluctuations never trigger
  /// a false memory warning.
  ModelFitAssessment evaluate({
    required DeviceHardwareProfile profile,
    required String modelName,
    required int modelBytes,
    String? modelId,
    String? filePath,
    int projectorBytes = 0,
    int contextSize = 4096,
    GgufHeaderMetadata? header,
    KvCacheType cacheTypeK = KvCacheType.f16,
    KvCacheType cacheTypeV = KvCacheType.f16,
    List<LLMModel> installedModels = const [],
    bool isAlreadyLoaded = false,
    bool liteMode = false,
  }) {
    final deviceSummary = profile.hardwareSummary;

    // 1. Check format / platform compatibility (e.g. -web.litertlm).
    final checkName = filePath ?? modelId ?? modelName;
    final formatProblem =
        LlamaCppInferenceService.incompatibleLiteRtBundleReason(checkName);
    if (formatProblem != null) {
      final suggestions = suggestModelsForDevice(
        profile: profile,
        installedModels: installedModels,
        excludeModelId: modelId ?? modelName,
        contextSize: contextSize,
        liteMode: liteMode,
      );
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Incompatible Model Variant',
        explanation: formatProblem,
        deviceSummary: deviceSummary,
        suggestions: suggestions,
        isIncompatibleFormat: true,
      );
    }

    // 2. If the model is already loaded in RAM, it is proven to fit.
    if (isAlreadyLoaded) {
      return ModelFitAssessment(
        decision: ModelFitDecision.safe,
        modelName: modelName,
        headline: 'Loaded on Device',
        explanation: '$modelName is already loaded and ready.',
        deviceSummary: deviceSummary,
        suggestions: const [],
      );
    }

    // 3. Compute runtime memory requirement against TOTAL physical RAM (not
    //    volatile Android page-cache `availMem`, which fluctuates when
    //    background apps sit in cache or another model is still unloading).
    final estimate = const RuntimeMemoryEstimator().estimate(
      modelBytes: modelBytes,
      projectorBytes: projectorBytes,
      contextSize: contextSize,
      header: header,
      device: profile,
      cacheTypeK: cacheTypeK,
      cacheTypeV: cacheTypeV,
    );

    final totalRam = profile.totalRamGB;
    final safeTotalBudget = _safeTotalRamBudgetGb(profile);
    final fileGb = (modelBytes + projectorBytes) / _gib;
    final estGb = estimate.totalGb;

    // Hard block ONLY when physically impossible on this device's total RAM
    // (weight file alone >= 85% of total RAM, or estimated runtime > 115% of
    // total RAM, or >1.8 GB on a 32-bit process).
    final physicallyImpossible = (totalRam != null &&
            (fileGb >= totalRam * 0.85 || estGb >= totalRam * 1.15)) ||
        (!profile.is64Bit && fileGb > 1.8);

    if (physicallyImpossible) {
      final suggestions = suggestModelsForDevice(
        profile: profile,
        installedModels: installedModels,
        excludeModelId: modelId ?? modelName,
        contextSize: contextSize,
        liteMode: liteMode,
      );
      final totalStr = totalRam != null
          ? '${totalRam.toStringAsFixed(1)} GB total RAM'
          : 'limited RAM';
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Model Too Large for This Device',
        explanation:
            '$modelName needs ~${estGb.toStringAsFixed(1)} GB of runtime RAM '
            '(${fileGb.toStringAsFixed(1)} GB weights + KV cache), which '
            'exceeds your device\'s $totalStr on ${profile.processorSummary}. '
            'Running it will likely fail or crash the app.',
        deviceSummary: deviceSummary,
        memoryEstimate: estimate,
        suggestions: suggestions,
      );
    }

    // Soft warning ONLY when estimated runtime exceeds the safe total-RAM
    // budget (and always allow the user to proceed if they still want to).
    final highRisk = totalRam != null && estGb > safeTotalBudget * 1.05;
    final cpuHeavy = profile.cpuCores <= 4 && fileGb > 2.0;
    if (highRisk || cpuHeavy) {
      final suggestions = suggestModelsForDevice(
        profile: profile,
        installedModels: installedModels,
        excludeModelId: modelId ?? modelName,
        contextSize: contextSize,
        liteMode: liteMode,
      );
      return ModelFitAssessment(
        decision: ModelFitDecision.warn,
        modelName: modelName,
        headline: 'Large Model Warning',
        explanation:
            '$modelName needs ~${estGb.toStringAsFixed(1)} GB of RAM on your '
            'device ($deviceSummary). It may run slowly or crash under load. '
            'You can pick a better-fit model below or continue anyway.',
        deviceSummary: deviceSummary,
        memoryEstimate: estimate,
        suggestions: suggestions,
      );
    }

    return ModelFitAssessment(
      decision: ModelFitDecision.safe,
      modelName: modelName,
      headline: 'Compatible with This Device',
      explanation:
          'Estimated ${estGb.toStringAsFixed(1)} GB RAM fits within your '
          'device budget ($deviceSummary).',
      deviceSummary: deviceSummary,
      memoryEstimate: estimate,
      suggestions: const [],
    );
  }

  /// Builds a clear, device-aware assessment after a runtime failure
  /// (OOM, unsupported LiteRT-LM bundle, or native inference crash).
  ModelFitAssessment fromRuntimeError({
    required DeviceHardwareProfile profile,
    required String modelName,
    required Object error,
    int? modelBytes,
    String? modelId,
    List<LLMModel> installedModels = const [],
    bool liteMode = false,
  }) {
    final deviceSummary = profile.hardwareSummary;
    final suggestions = suggestModelsForDevice(
      profile: profile,
      installedModels: installedModels,
      excludeModelId: modelId ?? modelName,
      liteMode: liteMode,
    );

    if (error is ModelFormatUnsupportedError) {
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Model Cannot Run on This Device',
        explanation: error.message,
        deviceSummary: deviceSummary,
        suggestions: suggestions,
      );
    }

    if (error is InsufficientMemoryError) {
      final sizeNote = modelBytes != null && modelBytes > 0
          ? ' (${(modelBytes / _gib).toStringAsFixed(1)} GB on disk)'
          : '';
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'Not Enough Memory to Run Model',
        explanation: '$modelName$sizeNote ran out of memory on your device '
            '($deviceSummary). Switch to one of the models below sized for '
            'your RAM and processor.',
        deviceSummary: deviceSummary,
        suggestions: suggestions,
      );
    }

    final lower = error.toString().toLowerCase();
    final isMem = lower.contains('memory') ||
        lower.contains('oom') ||
        lower.contains('alloc') ||
        lower.contains('mmap');
    if (!isMem && error is LocalGenerationError) {
      return ModelFitAssessment(
        decision: ModelFitDecision.block,
        modelName: modelName,
        headline: 'The Model Could Not Reply',
        explanation: '$modelName loaded but failed while writing the reply. '
            'Send the message again, or start a new chat. '
            'Details: ${error.cause ?? error.message}',
        deviceSummary: deviceSummary,
        suggestions: suggestions,
      );
    }
    return ModelFitAssessment(
      decision: ModelFitDecision.block,
      modelName: modelName,
      headline: isMem
          ? 'Not Enough Memory to Run Model'
          : 'Local Model Failed to Start',
      explanation: isMem
          ? '$modelName exceeded your device\'s available RAM ($deviceSummary) '
              'and could not run. Pick a model sized for your hardware below.'
          : '$modelName failed to initialize on this device ($deviceSummary). '
              'Details: ${error is InferenceException ? error.message : error}',
      deviceSummary: deviceSummary,
      suggestions: suggestions,
    );
  }
}
