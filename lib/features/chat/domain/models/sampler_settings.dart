import 'package:flutter/foundation.dart';

/// Individual sampling parameters supported across inference backends.
enum SamplerSettingKey {
  temperature,
  minP,
  topP,
  topK,
  repeatPenalty,
  presencePenalty,
  frequencyPenalty,
  seed,
  maxTokens,
}

/// Inference backend family for sampler capability lookup.
enum SamplerBackend {
  llamaCpp,
  liteRtLm,
  cactus,
  ollama,
  openAiCompatible,
  chatGptPlan,
  agent,
}

/// Returns the exact sampling settings honoured by [backend].
///
/// The Reply Settings sheet renders only the keys returned here so a setting
/// the runtime ignores is never shown.
Set<SamplerSettingKey> supportedSamplerSettings(SamplerBackend backend) {
  return switch (backend) {
    SamplerBackend.llamaCpp => const {
        SamplerSettingKey.temperature,
        SamplerSettingKey.minP,
        SamplerSettingKey.topP,
        SamplerSettingKey.topK,
        SamplerSettingKey.repeatPenalty,
        SamplerSettingKey.presencePenalty,
        SamplerSettingKey.seed,
        SamplerSettingKey.maxTokens,
      },
    SamplerBackend.liteRtLm => const {
        SamplerSettingKey.temperature,
        SamplerSettingKey.topK,
        SamplerSettingKey.topP,
        SamplerSettingKey.seed,
      },
    SamplerBackend.cactus => const {
        SamplerSettingKey.temperature,
        SamplerSettingKey.topK,
        SamplerSettingKey.topP,
        SamplerSettingKey.maxTokens,
      },
    SamplerBackend.ollama => const {
        SamplerSettingKey.temperature,
        SamplerSettingKey.minP,
        SamplerSettingKey.topP,
        SamplerSettingKey.topK,
        SamplerSettingKey.repeatPenalty,
        SamplerSettingKey.presencePenalty,
        SamplerSettingKey.frequencyPenalty,
        SamplerSettingKey.seed,
        SamplerSettingKey.maxTokens,
      },
    SamplerBackend.openAiCompatible => const {
        SamplerSettingKey.temperature,
        SamplerSettingKey.topP,
        SamplerSettingKey.presencePenalty,
        SamplerSettingKey.frequencyPenalty,
        SamplerSettingKey.seed,
        SamplerSettingKey.maxTokens,
      },
    SamplerBackend.chatGptPlan => const {},
    SamplerBackend.agent => const {},
  };
}

const Object _samplerUnset = Object();

/// Nullable per-chat or fallback sampling overrides.
///
/// Any field left `null` falls through to the next layer in the precedence
/// chain: chat override → persona → model settings → app default.
@immutable
class SamplerSettings {
  static const double defaultTemperature = 0.7;
  static const double defaultTopP = 0.9;
  static const int defaultTopK = 40;
  static const double defaultMinP = 0.05;
  static const double defaultRepeatPenalty = 1.1;
  static const double defaultPresencePenalty = 0.0;
  static const double defaultFrequencyPenalty = 0.0;
  static const int defaultMaxTokens = 2048;

  static const SamplerSettings empty = SamplerSettings();

  static const SamplerSettings defaults = SamplerSettings(
    temperature: defaultTemperature,
    topP: defaultTopP,
    topK: defaultTopK,
    minP: defaultMinP,
    repeatPenalty: defaultRepeatPenalty,
    presencePenalty: defaultPresencePenalty,
    frequencyPenalty: defaultFrequencyPenalty,
    seed: null,
    maxTokens: defaultMaxTokens,
  );

  final double? temperature;
  final double? topP;
  final int? topK;
  final double? minP;
  final double? repeatPenalty;
  final double? presencePenalty;
  final double? frequencyPenalty;
  final int? seed;
  final int? maxTokens;

  const SamplerSettings({
    this.temperature,
    this.topP,
    this.topK,
    this.minP,
    this.repeatPenalty,
    this.presencePenalty,
    this.frequencyPenalty,
    this.seed,
    this.maxTokens,
  });

  bool get isEmpty =>
      temperature == null &&
      topP == null &&
      topK == null &&
      minP == null &&
      repeatPenalty == null &&
      presencePenalty == null &&
      frequencyPenalty == null &&
      seed == null &&
      maxTokens == null;

  bool get isNotEmpty => !isEmpty;

  /// Fills any `null` fields from [fallback].
  SamplerSettings mergeFallback(SamplerSettings fallback) => SamplerSettings(
        temperature: temperature ?? fallback.temperature,
        topP: topP ?? fallback.topP,
        topK: topK ?? fallback.topK,
        minP: minP ?? fallback.minP,
        repeatPenalty: repeatPenalty ?? fallback.repeatPenalty,
        presencePenalty: presencePenalty ?? fallback.presencePenalty,
        frequencyPenalty: frequencyPenalty ?? fallback.frequencyPenalty,
        seed: seed ?? fallback.seed,
        maxTokens: maxTokens ?? fallback.maxTokens,
      );

  /// Resolves the full precedence chain: chat → persona → model → defaults.
  static SamplerSettings resolve({
    SamplerSettings chat = empty,
    SamplerSettings persona = empty,
    SamplerSettings model = empty,
    SamplerSettings fallback = defaults,
  }) =>
      chat.mergeFallback(persona).mergeFallback(model).mergeFallback(fallback);

  /// Keeps only fields supported by [backend]; clears all others to `null`.
  SamplerSettings filterFor(SamplerBackend backend) {
    final supported = supportedSamplerSettings(backend);
    return SamplerSettings(
      temperature: supported.contains(SamplerSettingKey.temperature)
          ? temperature
          : null,
      topP: supported.contains(SamplerSettingKey.topP) ? topP : null,
      topK: supported.contains(SamplerSettingKey.topK) ? topK : null,
      minP: supported.contains(SamplerSettingKey.minP) ? minP : null,
      repeatPenalty: supported.contains(SamplerSettingKey.repeatPenalty)
          ? repeatPenalty
          : null,
      presencePenalty: supported.contains(SamplerSettingKey.presencePenalty)
          ? presencePenalty
          : null,
      frequencyPenalty: supported.contains(SamplerSettingKey.frequencyPenalty)
          ? frequencyPenalty
          : null,
      seed: supported.contains(SamplerSettingKey.seed) ? seed : null,
      maxTokens:
          supported.contains(SamplerSettingKey.maxTokens) ? maxTokens : null,
    );
  }

  SamplerSettings copyWith({
    Object? temperature = _samplerUnset,
    Object? topP = _samplerUnset,
    Object? topK = _samplerUnset,
    Object? minP = _samplerUnset,
    Object? repeatPenalty = _samplerUnset,
    Object? presencePenalty = _samplerUnset,
    Object? frequencyPenalty = _samplerUnset,
    Object? seed = _samplerUnset,
    Object? maxTokens = _samplerUnset,
  }) {
    return SamplerSettings(
      temperature: identical(temperature, _samplerUnset)
          ? this.temperature
          : temperature as double?,
      topP: identical(topP, _samplerUnset) ? this.topP : topP as double?,
      topK: identical(topK, _samplerUnset) ? this.topK : topK as int?,
      minP: identical(minP, _samplerUnset) ? this.minP : minP as double?,
      repeatPenalty: identical(repeatPenalty, _samplerUnset)
          ? this.repeatPenalty
          : repeatPenalty as double?,
      presencePenalty: identical(presencePenalty, _samplerUnset)
          ? this.presencePenalty
          : presencePenalty as double?,
      frequencyPenalty: identical(frequencyPenalty, _samplerUnset)
          ? this.frequencyPenalty
          : frequencyPenalty as double?,
      seed: identical(seed, _samplerUnset) ? this.seed : seed as int?,
      maxTokens: identical(maxTokens, _samplerUnset)
          ? this.maxTokens
          : maxTokens as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (temperature != null) 'temperature': temperature,
        if (topP != null) 'topP': topP,
        if (topK != null) 'topK': topK,
        if (minP != null) 'minP': minP,
        if (repeatPenalty != null) 'repeatPenalty': repeatPenalty,
        if (presencePenalty != null) 'presencePenalty': presencePenalty,
        if (frequencyPenalty != null) 'frequencyPenalty': frequencyPenalty,
        if (seed != null) 'seed': seed,
        if (maxTokens != null) 'maxTokens': maxTokens,
      };

  factory SamplerSettings.fromJson(Map<String, dynamic> json) {
    return SamplerSettings(
      temperature: (json['temperature'] as num?)?.toDouble(),
      topP: (json['topP'] as num?)?.toDouble(),
      topK: (json['topK'] as num?)?.toInt(),
      minP: (json['minP'] as num?)?.toDouble(),
      repeatPenalty: (json['repeatPenalty'] as num?)?.toDouble(),
      presencePenalty: (json['presencePenalty'] as num?)?.toDouble(),
      frequencyPenalty: (json['frequencyPenalty'] as num?)?.toDouble(),
      seed: (json['seed'] as num?)?.toInt(),
      maxTokens: (json['maxTokens'] as num?)?.toInt(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SamplerSettings &&
          temperature == other.temperature &&
          topP == other.topP &&
          topK == other.topK &&
          minP == other.minP &&
          repeatPenalty == other.repeatPenalty &&
          presencePenalty == other.presencePenalty &&
          frequencyPenalty == other.frequencyPenalty &&
          seed == other.seed &&
          maxTokens == other.maxTokens;

  @override
  int get hashCode => Object.hash(
        temperature,
        topP,
        topK,
        minP,
        repeatPenalty,
        presencePenalty,
        frequencyPenalty,
        seed,
        maxTokens,
      );
}
