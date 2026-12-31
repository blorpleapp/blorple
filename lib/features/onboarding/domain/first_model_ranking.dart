import '../../../services/device_spec_service.dart';
import '../../../services/download_space.dart';
import '../../../services/model_recommendation_engine.dart';
import '../../model_browser/domain/model_store_model.dart';

/// One candidate shown on the onboarding "first model" step.
class FirstModelOption {
  final ModelStoreModel model;
  final ModelRecommendationResult recommendation;

  /// The storage the download needs, by the rule the download itself uses.
  /// Null when free storage could not be measured.
  final DownloadSpace? space;

  const FirstModelOption({
    required this.model,
    required this.recommendation,
    this.space,
  });

  factory FirstModelOption.measure({
    required ModelStoreModel model,
    required DeviceHardwareProfile profile,
    ModelRecommendationEngine engine = const ModelRecommendationEngine(),
    int savedPartBytes = 0,
  }) {
    final freeGB = profile.availableStorageGB;
    return FirstModelOption(
      model: model,
      recommendation: engine.evaluateFileSize(
        profile: profile,
        fileSizeGB: model.sizeMb / 1024,
      ),
      space: freeGB == null
          ? null
          : DownloadSpace.check(
              sizeBytes: model.mainFileBytes + (model.companionSizeBytes ?? 0),
              freeBytes: (freeGB * 1024 * 1024 * 1024).round(),
              downloadedBytes: savedPartBytes,
            ),
    );
  }

  bool get fitsStorage => space?.fits ?? true;

  bool get fitsMemory =>
      recommendation.badge != RecommendationBadge.highMemoryRisk &&
      recommendation.badge != RecommendationBadge.unsupported;
}

/// Picks up to [limit] on-device chat models worth offering a first-time user.
///
/// Only measured facts are used: catalog size, measured free RAM and storage.
/// Nothing about quality or speed is claimed, and an unmeasured device yields
/// "Experimental" badges rather than a guess. Models too large for the memory
/// are left out. Models that only lack free storage fill the places that no
/// fitting model takes, so the user sees how much room to make.
List<FirstModelOption> rankFirstModels({
  required List<ModelStoreModel> catalog,
  required DeviceHardwareProfile profile,
  ModelRecommendationEngine engine = const ModelRecommendationEngine(),
  int limit = 3,
  Map<String, int> savedPartBytes = const {},
}) {
  final candidates = catalog
      .where((model) =>
          model.runtime == ModelStoreRuntime.onDevice &&
          !model.isEmbedding &&
          model.sizeMb > 0)
      .toList()
    ..sort((left, right) => left.sizeMb.compareTo(right.sizeMb));

  final suitable = [
    for (final model in candidates)
      FirstModelOption.measure(
        model: model,
        profile: profile,
        engine: engine,
        savedPartBytes: savedPartBytes[model.id] ?? 0,
      ),
  ].where((option) => option.fitsMemory).toList();
  if (suitable.length <= limit) return suitable;

  final fitting = suitable.where((option) => option.fitsStorage).toList();
  final Iterable<FirstModelOption> picked;
  if (fitting.length > limit) {
    // Spread the choice across the fitting range: smallest (quickest start),
    // a middle option, and the largest that still fits.
    picked = {
      fitting.first,
      if (limit >= 3) fitting[fitting.length ~/ 2],
      fitting.last,
    };
  } else {
    picked = [
      ...fitting,
      ...suitable
          .where((option) => !option.fitsStorage)
          .take(limit - fitting.length),
    ];
  }
  return picked.toList()
    ..sort((left, right) => left.model.sizeMb.compareTo(right.model.sizeMb));
}
