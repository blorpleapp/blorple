import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../core/domain/background_task.dart';
import '../features/media/domain/speech_models.dart';
import '../features/rag/domain/rag_models.dart';
import '../models/model_manifest.dart';
import 'gguf_starter_catalog.dart';
import 'llama_cpp_inference_service.dart'
    show findProjector, pickPrimaryGguf, pickPrimaryLiteRtLm;
import 'model_bundle_validator.dart';

enum ModelFileVerificationStatus { verified, mismatch, noHashKnown, error }

class ModelFileVerificationResult {
  final ModelFileVerificationStatus status;
  final String? expectedSha256;
  final String? actualSha256;
  final String? errorMessage;

  const ModelFileVerificationResult({
    required this.status,
    this.expectedSha256,
    this.actualSha256,
    this.errorMessage,
  });
}

enum ModelVerifiedState { verified, hashAvailable, noHashKnown, mismatch }

class StoredModelItem {
  final String id;
  final String name;
  final String localPath;
  final int sizeBytes;
  final String format;
  final String? quantization;
  final String? trustedSha256;
  final String? companionPath;
  final String? companionTrustedSha256;
  final ModelVerifiedState verifiedState;
  final bool isLoaded;

  const StoredModelItem({
    required this.id,
    required this.name,
    required this.localPath,
    required this.sizeBytes,
    required this.format,
    required this.verifiedState,
    this.quantization,
    this.trustedSha256,
    this.companionPath,
    this.companionTrustedSha256,
    this.isLoaded = false,
  });

  bool get hasTrustedHash =>
      trustedSha256 != null && trustedSha256!.trim().isNotEmpty;

  StoredModelItem copyWith({
    ModelVerifiedState? verifiedState,
    bool? isLoaded,
  }) =>
      StoredModelItem(
        id: id,
        name: name,
        localPath: localPath,
        sizeBytes: sizeBytes,
        format: format,
        quantization: quantization,
        trustedSha256: trustedSha256,
        companionPath: companionPath,
        companionTrustedSha256: companionTrustedSha256,
        verifiedState: verifiedState ?? this.verifiedState,
        isLoaded: isLoaded ?? this.isLoaded,
      );
}

class LeftoverPartialItem {
  final String path;
  final String filename;
  final int sizeBytes;
  final DateTime modifiedAt;

  const LeftoverPartialItem({
    required this.path,
    required this.filename,
    required this.sizeBytes,
    required this.modifiedAt,
  });
}

class StorageOverview {
  final List<StoredModelItem> models;
  final List<LeftoverPartialItem> leftoverPartials;
  final int? freeSpaceBytes;

  const StorageOverview({
    required this.models,
    required this.leftoverPartials,
    required this.freeSpaceBytes,
  });

  int get totalModelBytes => models.fold(0, (sum, m) => sum + m.sizeBytes);
  int get totalLeftoverBytes =>
      leftoverPartials.fold(0, (sum, item) => sum + item.sizeBytes);
}

class ModelStorageService {
  final Future<Directory> Function() _directoryProvider;
  final MethodChannel _storageChannel;

  ModelStorageService({
    Future<Directory> Function()? directoryProvider,
    MethodChannel? storageChannel,
  })  : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory,
        _storageChannel =
            storageChannel ?? const MethodChannel('pocketllm_lite/storage');

  static final ModelStorageService instance = ModelStorageService();

  /// Gets the safest, non-cache system directory for multi-gigabyte models.
  /// Unifies storage under applicationDocuments/models where Cactus looks.
  Future<Directory> getModelDirectory() async {
    final appDir = await _directoryProvider();
    final modelDir = Directory(p.join(appDir.path, 'models'));
    if (!await modelDir.exists()) {
      await modelDir.create(recursive: true);
    }
    return modelDir;
  }

  /// Natively extracts free disk space in bytes before starting a download task.
  /// Speech models live beside the chat models, not among them, so nothing
  /// that looks for a chat model finds one.
  Future<Directory> getSpeechModelDirectory() async =>
      Directory(p.join((await _directoryProvider()).path, 'speech_models'));

  Future<Directory> speechModelFolder(SpeechModel model) async => Directory(
        p.join(
          (model.isOffered
                  ? await getSpeechModelDirectory()
                  : await getModelDirectory())
              .path,
          model.id,
        ),
      );

  /// Only a model with all of its files counts.
  Future<Set<String>> installedSpeechModelIds() async => {
        for (final model in speechModels)
          if (await _hasSpeechModel(model)) model.id,
      };

  Future<bool> _hasSpeechModel(SpeechModel model) async {
    final folder = await speechModelFolder(model);
    if (!model.isOffered) {
      return (await const ModelBundleValidator().inspect(folder)).isRunnable;
    }
    for (final expected in model.files) {
      final file = File(p.join(folder.path, expected.name));
      if (!await file.exists() || await file.length() != expected.sizeBytes) {
        return false;
      }
    }
    return true;
  }

  Future<List<Directory>> _modelRoots() async =>
      [await getModelDirectory(), await getSpeechModelDirectory()];

  /// The model folder root that holds [path], or null when none does.
  Future<String?> _rootOf(String path) async {
    final resolved = p.canonicalize(path);
    for (final root in await _modelRoots()) {
      final canonical = p.canonicalize(root.path);
      if (p.isWithin(canonical, resolved)) return canonical;
    }
    return null;
  }

  Future<int> getAvailableDiskSpace() async {
    try {
      final int freeBytes =
          await _storageChannel.invokeMethod('getFreeDiskSpace');
      return freeBytes;
    } catch (error) {
      throw StateError('Free storage could not be measured: $error');
    }
  }

  /// Validates GGUF magic header (0x46554747 in little endian or 'GGUF' in ASCII)
  Future<bool> isValidGGUFFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return false;

    try {
      final accessFile = await file.open(mode: FileMode.read);
      final headerBytes = await accessFile.read(4);
      await accessFile.close();

      if (headerBytes.length < 4) return false;

      // Check for 'G' 'G' 'U' 'F'
      return headerBytes[0] == 0x47 &&
          headerBytes[1] == 0x47 &&
          headerBytes[2] == 0x55 &&
          headerBytes[3] == 0x46;
    } catch (e) {
      return false;
    }
  }

  /// Validates LiteRT-LM magic header ('LITERTLM' in ASCII).
  Future<bool> isValidLiteRtLmFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) return false;
    try {
      final accessFile = await file.open(mode: FileMode.read);
      final headerBytes = await accessFile.read(8);
      await accessFile.close();
      return _hasLiteRtLmMagic(headerBytes);
    } catch (_) {
      return false;
    }
  }

  static bool _hasGgufMagic(List<int> bytes) =>
      bytes.length >= 4 &&
      bytes[0] == 0x47 &&
      bytes[1] == 0x47 &&
      bytes[2] == 0x55 &&
      bytes[3] == 0x46;

  static bool _hasLiteRtLmMagic(List<int> bytes) =>
      bytes.length >= 8 &&
      bytes[0] == 0x4C &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x54 &&
      bytes[3] == 0x45 &&
      bytes[4] == 0x52 &&
      bytes[5] == 0x54 &&
      bytes[6] == 0x4C &&
      bytes[7] == 0x4D;

  Future<bool> isValidLocalModelFile(String filePath) async =>
      await isValidGGUFFile(filePath) || await isValidLiteRtLmFile(filePath);

  /// Resolves selected file picker path, validates GGUF or LiteRT-LM, and
  /// safely imports/registers it.
  Future<File?> importExternalGGUF(FilePickerResult result) async {
    if (result.files.isEmpty) return null;

    final pickedFile = result.files.first;
    final sourcePath = pickedFile.path;

    if (sourcePath == null) {
      // Handle scoped URI fallback on Android/iOS if direct path is missing
      final bytes = pickedFile.bytes;
      if (bytes != null) {
        if (!_hasGgufMagic(bytes) && !_hasLiteRtLmMagic(bytes)) {
          throw Exception(
            'Selected file is not a valid GGUF or LiteRT-LM (.litertlm) model.',
          );
        }

        final finalPath = await targetPathFor(pickedFile.name);
        final importedFile = File(finalPath);
        await importedFile.parent.create(recursive: true);
        final partial = File('$finalPath.partial');
        await partial.writeAsBytes(bytes, flush: true);
        await partial.rename(finalPath);
        return importedFile;
      }
      throw Exception('Could not resolve physical file path.');
    }

    // Validate the physical GGUF or LiteRT-LM file
    final isValid = await isValidLocalModelFile(sourcePath);
    if (!isValid) {
      throw Exception(
        'Selected file is not a valid GGUF or LiteRT-LM (.litertlm) model.',
      );
    }

    final finalPath = await targetPathFor(pickedFile.name);
    await File(finalPath).parent.create(recursive: true);

    // If file is already inside the model directory (e.g. copied/selected there), return it directly
    if (p.canonicalize(sourcePath) == p.canonicalize(finalPath)) {
      return File(sourcePath);
    }

    // Copy file to app sandbox to prevent security tokens from expiring
    final sourceFile = File(sourcePath);
    final partialPath = '$finalPath.partial';
    final partial = await sourceFile.copy(partialPath);
    final copiedFile = await partial.rename(finalPath);
    return copiedFile;
  }

  static String folderIdForFilename(String filename) {
    final base = p
        .basenameWithoutExtension(filename)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9._-]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    return base.isEmpty ? 'imported-model' : base;
  }

  Future<String> targetPathFor(String filename) async {
    final modelDir = await getModelDirectory();
    final id = folderIdForFilename(filename);
    return p.join(modelDir.path, id, p.basename(filename));
  }

  static final RegExp _sha256HexPattern = RegExp(r'^[a-fA-F0-9]{64}$');

  static bool isValidSha256Hex(String? value) =>
      value != null && _sha256HexPattern.hasMatch(value.trim());

  static bool isPartialFilename(String filename) {
    final lower = filename.toLowerCase();
    return lower.endsWith('.part') ||
        lower.endsWith('.partial') ||
        lower.endsWith('.tmp');
  }

  /// Computes the canonical set of partial file paths that belong to active or
  /// paused/resumable model downloads and therefore must NEVER be reported as
  /// leftover partials.
  static Set<String> protectedPartialPaths({
    required String modelsRootPath,
    Iterable<BackgroundTask> tasks = const [],
    Iterable<String> activePaths = const [],
  }) {
    final protected = <String>{
      for (final raw in activePaths)
        if (raw.trim().isNotEmpty) p.canonicalize(raw),
    };
    for (final task in tasks) {
      if (task.type != BackgroundTaskType.modelDownload) continue;
      final isProtectedState = switch (task.state) {
        BackgroundTaskState.queued ||
        BackgroundTaskState.running ||
        BackgroundTaskState.paused ||
        BackgroundTaskState.interrupted =>
          true,
        BackgroundTaskState.failed =>
          task.metadata['resumeSupported'] == true ||
              task.metadata['worker'] == true,
        BackgroundTaskState.completed || BackgroundTaskState.cancelled => false,
      };
      if (!isProtectedState) continue;

      final partialPath = task.metadata['partialPath'] as String?;
      if (partialPath != null && partialPath.trim().isNotEmpty) {
        protected.add(p.canonicalize(partialPath));
      }
      final destination = task.destination;
      if (destination != null && destination.trim().isNotEmpty) {
        protected.add(p.canonicalize('$destination.partial'));
      }
      final modelId = task.metadata['modelId'] as String?;
      if (modelId != null && modelId.trim().isNotEmpty) {
        protected.add(
          p.canonicalize(
            p.join(modelsRootPath, '.downloads', '$modelId.zip.part'),
          ),
        );
      }
    }
    return protected;
  }

  /// Computes a file's SHA-256 hex digest on a background isolate so large
  /// multi-gigabyte models never block the UI isolate.
  static Future<String> computeFileSha256OffUi(String filePath) {
    return Isolate.run(() async {
      final digest = await sha256.bind(File(filePath).openRead()).first;
      return digest.toString().toLowerCase();
    });
  }

  static EmbeddingModelOption? _findEmbeddingModelMatch(
    String id,
    String filename,
  ) =>
      embeddingModelById(id) ?? embeddingModelByFilename(p.basename(filename));

  static GgufStarterModel? _findStarterCatalogMatch(
    String id,
    String filename,
  ) {
    final idLower = id.toLowerCase();
    final fileLower = p.basename(filename).toLowerCase();
    for (final entry in ggufStarterCatalog) {
      if (entry.id.toLowerCase() == idLower ||
          entry.filename.toLowerCase() == fileLower) {
        return entry;
      }
    }
    return null;
  }

  static String? _parseQuantizationFromFilename(String filename) {
    final match = RegExp(
      r'(I?Q\d(?:_[A-Z0-9]+)+|BF16|FP16|FP32|F16|F32|INT[48])',
      caseSensitive: false,
    ).firstMatch(filename);
    return match?.group(0)?.toUpperCase();
  }

  static Future<String?> _parseCactusQuantization(Directory directory) async {
    final config = File(p.join(directory.path, 'config.txt'));
    if (!await config.exists()) return null;
    try {
      final content = await config.readAsString();
      final match =
          RegExp(r'precision\s*=\s*([A-Za-z0-9_]+)').firstMatch(content);
      return match?.group(1)?.toUpperCase();
    } catch (_) {
      return null;
    }
  }

  /// Inspects installed models, leftover partial downloads (excluding active
  /// and paused/resumable downloads), and free disk space.
  Future<StorageOverview> inspectStorage({
    Map<String, ModelManifest> manifests = const {},
    Iterable<BackgroundTask> tasks = const [],
    Iterable<String> activePartialPaths = const [],
    String? activeLoadedModelId,
    Map<String, ModelVerifiedState> sessionVerificationOverrides = const {},
  }) async {
    final modelRoot = await getModelDirectory();
    int? freeBytes;
    try {
      freeBytes = await getAvailableDiskSpace();
    } catch (_) {
      freeBytes = null;
    }

    final models = <StoredModelItem>[];
    if (await modelRoot.exists()) {
      await for (final entity in modelRoot.list(followLinks: false)) {
        try {
          final entryName = p.basename(entity.path);
          if (entryName.startsWith('.')) continue;

          if (entity is Directory) {
            final inspection = await const ModelBundleValidator().inspect(
              entity,
            );
            final id = entryName;
            final manifest = manifests[id];
            if (inspection.isRunnable) {
              final quant = manifest?.quantization ??
                  await _parseCactusQuantization(entity);
              final trustedHash =
                  isValidSha256Hex(manifest?.sha256) ? manifest!.sha256 : null;
              final state = sessionVerificationOverrides[id] ??
                  (trustedHash != null
                      ? ModelVerifiedState.hashAvailable
                      : ModelVerifiedState.noHashKnown);
              models.add(
                StoredModelItem(
                  id: id,
                  name: manifest?.displayName ?? id,
                  localPath: p.join(entity.path, 'config.txt'),
                  sizeBytes: inspection.totalBytes,
                  format: 'Cactus',
                  quantization: quant,
                  trustedSha256: trustedHash,
                  verifiedState: state,
                  isLoaded: activeLoadedModelId == id,
                ),
              );
            } else if (inspection.format == LocalModelFormat.gguf ||
                inspection.format == LocalModelFormat.liteRtLm) {
              final files = await entity
                  .list(recursive: true, followLinks: false)
                  .where((item) => item is File)
                  .cast<File>()
                  .where(
                    (file) => !ModelBundleValidator.isArchiveJunk(
                      p.relative(file.path, from: entity.path),
                    ),
                  )
                  .toList();
              final isLiteRt = inspection.format == LocalModelFormat.liteRtLm;
              final primary = isLiteRt
                  ? pickPrimaryLiteRtLm(files)
                  : pickPrimaryGguf(files);
              if (primary == null) continue;
              final projector = isLiteRt ? null : findProjector(files);
              final starter = _findStarterCatalogMatch(id, primary.path);
              final embedder = _findEmbeddingModelMatch(id, primary.path);
              final trustedHash = starter?.sha256 ??
                  embedder?.sha256 ??
                  (isValidSha256Hex(manifest?.sha256)
                      ? manifest!.sha256
                      : null);
              final companionHash =
                  projector != null ? starter?.companion?.sha256 : null;
              final quant = manifest?.quantization ??
                  _parseQuantizationFromFilename(p.basename(primary.path));
              final state = sessionVerificationOverrides[id] ??
                  (trustedHash != null
                      ? ModelVerifiedState.hashAvailable
                      : ModelVerifiedState.noHashKnown);
              models.add(
                StoredModelItem(
                  id: id,
                  name: manifest?.displayName ??
                      starter?.name ??
                      embedder?.name ??
                      p.basenameWithoutExtension(primary.path),
                  localPath: primary.path,
                  sizeBytes: inspection.totalBytes,
                  format: isLiteRt ? 'LiteRT-LM' : 'GGUF',
                  quantization: quant,
                  trustedSha256: trustedHash,
                  companionPath: projector?.path,
                  companionTrustedSha256: companionHash,
                  verifiedState: state,
                  isLoaded: activeLoadedModelId == id,
                ),
              );
            }
          } else if (entity is File) {
            final lower = entryName.toLowerCase();
            final isGguf = lower.endsWith('.gguf') && !lower.contains('mmproj');
            final isLiteRt = lower.endsWith('.litertlm');
            if (!isGguf && !isLiteRt) continue;
            final id = p.basenameWithoutExtension(entity.path);
            final manifest = manifests[id];
            final starter = _findStarterCatalogMatch(id, entity.path);
            final embedder = _findEmbeddingModelMatch(id, entity.path);
            final trustedHash = starter?.sha256 ??
                embedder?.sha256 ??
                (isValidSha256Hex(manifest?.sha256) ? manifest!.sha256 : null);
            final quant = manifest?.quantization ??
                _parseQuantizationFromFilename(entryName);
            final state = sessionVerificationOverrides[id] ??
                (trustedHash != null
                    ? ModelVerifiedState.hashAvailable
                    : ModelVerifiedState.noHashKnown);
            models.add(
              StoredModelItem(
                id: id,
                name: manifest?.displayName ??
                    starter?.name ??
                    embedder?.name ??
                    id,
                localPath: entity.path,
                sizeBytes: await entity.length(),
                format: isLiteRt ? 'LiteRT-LM' : 'GGUF',
                quantization: quant,
                trustedSha256: trustedHash,
                verifiedState: state,
                isLoaded: activeLoadedModelId == id,
              ),
            );
          }
        } catch (_) {
          // Skip unreadable entries rather than hiding healthy models.
        }
      }
    }

    final installedSpeech = await installedSpeechModelIds();
    for (final model in speechModels) {
      if (!model.isOffered || !installedSpeech.contains(model.id)) continue;
      final folder = (await speechModelFolder(model)).path;
      models.add(
        StoredModelItem(
          id: model.id,
          name: model.name,
          localPath: p.join(folder, model.files.first.name),
          sizeBytes: model.sizeBytes,
          format: model.runtime == SpeechRuntime.liteRt ? 'LiteRT-LM' : 'GGUF',
          quantization: 'Q8',
          trustedSha256: model.files.first.sha256,
          companionPath: p.join(folder, model.files.last.name),
          companionTrustedSha256: model.files.last.sha256,
          verifiedState: sessionVerificationOverrides[model.id] ??
              ModelVerifiedState.hashAvailable,
        ),
      );
    }

    models.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));

    final leftovers = await findLeftoverPartials(
      tasks: tasks,
      activePartialPaths: activePartialPaths,
    );

    return StorageOverview(
      models: models,
      leftoverPartials: leftovers,
      freeSpaceBytes: freeBytes,
    );
  }

  /// Finds orphaned partial downloads inside app model storage while never
  /// listing any file belonging to an active, queued, paused, or resumable
  /// download.
  Future<List<LeftoverPartialItem>> findLeftoverPartials({
    Iterable<BackgroundTask> tasks = const [],
    Iterable<String> activePartialPaths = const [],
  }) async {
    final protected = protectedPartialPaths(
      modelsRootPath: (await getModelDirectory()).path,
      tasks: tasks,
      activePaths: activePartialPaths,
    );
    final leftovers = <LeftoverPartialItem>[];
    final entities = [
      for (final root in await _modelRoots())
        if (await root.exists())
          ...await root.list(recursive: true, followLinks: false).toList(),
    ];
    for (final entity in entities) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (!isPartialFilename(name)) continue;
      final canonical = p.canonicalize(entity.path);
      if (protected.contains(canonical)) continue;
      try {
        final stat = await entity.stat();
        leftovers.add(
          LeftoverPartialItem(
            path: entity.path,
            filename: name,
            sizeBytes: stat.size,
            modifiedAt: stat.modified,
          ),
        );
      } catch (_) {}
    }
    leftovers.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    return leftovers;
  }

  /// Deletes a single leftover partial file inside app model storage.
  Future<void> deleteLeftoverPartial(String partialPath) async {
    final resolvedRoot = await _rootOf(partialPath);
    final resolvedFile = p.canonicalize(partialPath);
    if (resolvedRoot == null) {
      throw StateError('Refusing to delete a file outside app model storage.');
    }
    if (!isPartialFilename(p.basename(resolvedFile))) {
      throw StateError('Refusing to delete a non-partial file as leftover.');
    }
    final file = File(partialPath);
    if (await file.exists()) {
      await file.delete();
    }
    // Remove an empty model subfolder left behind after removing its partial.
    final parent = Directory(p.dirname(partialPath));
    final parentName = p.basename(parent.path);
    if (p.canonicalize(parent.parent.path) == resolvedRoot &&
        !parentName.startsWith('.') &&
        await parent.exists()) {
      final remaining = await parent.list(followLinks: false).isEmpty;
      if (remaining) {
        await parent.delete();
      }
    }
  }

  /// Verifies a stored model file's SHA-256 off the UI isolate when a trusted
  /// hash exists. Returns [ModelFileVerificationStatus.noHashKnown] when no
  /// trusted hash is known.
  Future<ModelFileVerificationResult> verifyModelFile(
    StoredModelItem item, {
    Future<String> Function(String filePath)? hashFile,
  }) async {
    final expected = item.trustedSha256?.trim().toLowerCase();
    if (!isValidSha256Hex(expected)) {
      return const ModelFileVerificationResult(
        status: ModelFileVerificationStatus.noHashKnown,
      );
    }
    final file = File(item.localPath);
    if (!await file.exists()) {
      return ModelFileVerificationResult(
        status: ModelFileVerificationStatus.error,
        expectedSha256: expected,
        errorMessage: 'Model file is missing from storage.',
      );
    }
    final hasher = hashFile ?? computeFileSha256OffUi;
    try {
      final actual = (await hasher(item.localPath)).trim().toLowerCase();
      if (actual != expected) {
        return ModelFileVerificationResult(
          status: ModelFileVerificationStatus.mismatch,
          expectedSha256: expected,
          actualSha256: actual,
        );
      }
      if (item.companionPath != null &&
          isValidSha256Hex(item.companionTrustedSha256)) {
        final companionFile = File(item.companionPath!);
        if (!await companionFile.exists()) {
          return ModelFileVerificationResult(
            status: ModelFileVerificationStatus.error,
            expectedSha256: item.companionTrustedSha256!.trim().toLowerCase(),
            errorMessage: 'Companion projector file is missing from storage.',
          );
        }
        final companionActual =
            (await hasher(item.companionPath!)).trim().toLowerCase();
        final companionExpected =
            item.companionTrustedSha256!.trim().toLowerCase();
        if (companionActual != companionExpected) {
          return ModelFileVerificationResult(
            status: ModelFileVerificationStatus.mismatch,
            expectedSha256: companionExpected,
            actualSha256: companionActual,
          );
        }
      }
      return ModelFileVerificationResult(
        status: ModelFileVerificationStatus.verified,
        expectedSha256: expected,
        actualSha256: actual,
      );
    } catch (error) {
      return ModelFileVerificationResult(
        status: ModelFileVerificationStatus.error,
        expectedSha256: expected,
        errorMessage: '$error',
      );
    }
  }

  /// Erases physical items and handles cleaning up of temporary fragments
  Future<void> deleteModel(String localPath) async {
    return deleteRegisteredModel(localPath);
  }

  Future<void> deleteRegisteredModel(String localPath) async {
    try {
      final resolvedRoot = await _rootOf(localPath);
      if (resolvedRoot == null) {
        throw StateError('Refusing to delete a model outside app storage.');
      }
      final file = File(localPath);
      if (await file.exists()) {
        await file.delete();
      }

      // Cleanup any stranded .tmp fragments with the same name
      final basePath = p.withoutExtension(localPath);
      final tmpFile = File('$basePath.tmp');
      if (await tmpFile.exists()) {
        await tmpFile.delete();
      }
      final parent = Directory(p.dirname(localPath));
      if (p.canonicalize(parent.parent.path) == resolvedRoot &&
          await parent.exists()) {
        await parent.delete(recursive: true);
      }
    } catch (e) {
      throw Exception('Error deleting local model file: $e');
    }
  }
}
