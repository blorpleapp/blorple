import 'dart:io';

import 'package:path/path.dart' as p;

/// What a model folder on disk actually contains.
enum LocalModelFormat {
  /// `config.txt` plus `*.weights` tensors: the format of the Cactus engine,
  /// which Blorple shipped until 1.0.68. Nothing runs it any more.
  retiredBundle,

  /// One or more `.gguf` files. They run through the llama.cpp engine
  /// (`LlamaCppInferenceService`).
  gguf,

  /// A Google LiteRT-LM `.litertlm` bundle (Gemma 4 / Gemma 3n / Qwen).
  /// Runs through llamadart's native LiteRT-LM runtime (CPU / GPU / NPU).
  liteRtLm,

  /// No model files at all.
  empty,

  /// Files are present but match neither format, or a bundle is incomplete.
  unrecognized,
}

class ModelBundleInspection {
  final LocalModelFormat format;
  final int weightFileCount;
  final int ggufFileCount;
  final int liteRtLmFileCount;
  final int totalBytes;

  /// Why the folder holds no model that runs, when it does not.
  final String? problem;

  const ModelBundleInspection({
    required this.format,
    this.weightFileCount = 0,
    this.ggufFileCount = 0,
    this.liteRtLmFileCount = 0,
    this.totalBytes = 0,
    this.problem,
  });
}

/// Decides, from facts on disk, what kind of model a folder holds.
class ModelBundleValidator {
  const ModelBundleValidator();

  /// Archive artefacts that are not model data: macOS resource forks
  /// (`__MACOSX/` and `._name` AppleDouble files) and hidden files.
  static bool isArchiveJunk(String path) {
    final normalized = path.replaceAll('\\', '/');
    final segments = normalized.split('/').where((s) => s.isNotEmpty);
    return segments.any(
      (segment) =>
          segment == '__MACOSX' ||
          segment.startsWith('._') ||
          segment == '.DS_Store',
    );
  }

  Future<ModelBundleInspection> inspect(Directory directory) async {
    if (!await directory.exists()) {
      return const ModelBundleInspection(
        format: LocalModelFormat.empty,
        problem: 'The model folder does not exist.',
      );
    }
    final files = <File>[];
    await for (final entity
        in directory.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final relative = p.relative(entity.path, from: directory.path);
      if (isArchiveJunk(relative)) continue;
      files.add(entity);
    }
    if (files.isEmpty) {
      return const ModelBundleInspection(
        format: LocalModelFormat.empty,
        problem: 'The model folder is empty.',
      );
    }

    var total = 0;
    final weights = <File>[];
    final gguf = <File>[];
    final liteRtLm = <File>[];
    File? config;
    for (final file in files) {
      final name = p.basename(file.path).toLowerCase();
      final length = await file.length();
      total += length;
      if (name == 'config.txt' && p.dirname(file.path) == directory.path) {
        config = file;
      } else if (name.endsWith('.weights')) {
        weights.add(file);
      } else if (name.endsWith('.gguf')) {
        gguf.add(file);
      } else if (name.endsWith('.litertlm')) {
        liteRtLm.add(file);
      }
    }

    if (config != null && weights.isNotEmpty) {
      if (await config.length() == 0) {
        return ModelBundleInspection(
          format: LocalModelFormat.unrecognized,
          weightFileCount: weights.length,
          totalBytes: total,
          problem: 'config.txt is empty; the download is incomplete.',
        );
      }
      for (final weight in weights) {
        if (await weight.length() == 0) {
          return ModelBundleInspection(
            format: LocalModelFormat.unrecognized,
            weightFileCount: weights.length,
            totalBytes: total,
            problem: '${p.basename(weight.path)} is empty; the download is '
                'incomplete.',
          );
        }
      }
      return ModelBundleInspection(
        format: LocalModelFormat.retiredBundle,
        weightFileCount: weights.length,
        ggufFileCount: gguf.length,
        liteRtLmFileCount: liteRtLm.length,
        totalBytes: total,
      );
    }

    if (gguf.isNotEmpty) {
      return ModelBundleInspection(
        format: LocalModelFormat.gguf,
        ggufFileCount: gguf.length,
        totalBytes: total,
      );
    }

    if (liteRtLm.isNotEmpty) {
      return ModelBundleInspection(
        format: LocalModelFormat.liteRtLm,
        liteRtLmFileCount: liteRtLm.length,
        totalBytes: total,
      );
    }

    return ModelBundleInspection(
      format: LocalModelFormat.unrecognized,
      weightFileCount: weights.length,
      totalBytes: total,
      problem: config == null
          ? 'No model file was found in this folder.'
          : 'No .weights files were found next to config.txt.',
    );
  }
}
