import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/providers.dart';
import '../../../services/gguf_starter_catalog.dart';
import '../../../services/llama_cpp_inference_service.dart';
import '../../../services/model_bundle_validator.dart';
import '../../../services/model_storage_service.dart';
import '../../media/domain/speech_models.dart';
import '../../rag/domain/rag_models.dart';
import '../domain/model_store_model.dart';

/// The curated models. The list is part of the app, so it needs no server.
final modelStoreCatalogProvider =
    FutureProvider<List<ModelStoreModel>>((ref) async {
  final preset = ref.watch(performancePresetProvider);
  final ggufEmbeddings = ggufEmbeddingStoreModels();
  final speech = speechModels.map((model) => model.toStoreModel()).nonNulls;
  if (preset.isLite) {
    return [
      ...ggufStarterStoreModels(liteOnly: true),
      ...ggufEmbeddings,
      ...speech.where((model) => model.liteEligible),
    ];
  }
  return [
    ...ggufStarterStoreModels(),
    ...ggufEmbeddings,
    ...speech,
  ];
});

final installedStoreModelIdsProvider = FutureProvider<Set<String>>((ref) async {
  final root = await ModelStorageService.instance.getModelDirectory();
  final ids = <String>{};
  await for (final entity in root.list(followLinks: false)) {
    try {
      final name = p.basename(entity.path);
      if (name.startsWith('.')) continue;
      if (entity is Directory) {
        final inspection = await const ModelBundleValidator().inspect(entity);
        if (inspection.format == LocalModelFormat.gguf) {
          final files = await entity
              .list(recursive: true, followLinks: false)
              .where((item) => item is File)
              .cast<File>()
              .where((file) => !ModelBundleValidator.isArchiveJunk(
                  p.relative(file.path, from: entity.path)))
              .toList();
          if (pickPrimaryGguf(files) != null) {
            ids.add(name);
          }
        }
      } else if (entity is File &&
          name.toLowerCase().endsWith('.gguf') &&
          !name.toLowerCase().contains('mmproj')) {
        ids.add(p.basenameWithoutExtension(name));
      }
    } catch (_) {
      // Skip unreadable entries rather than breaking installed model detection.
    }
  }
  return ids
    ..addAll(await ModelStorageService.instance.installedSpeechModelIds());
});
