import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/core/domain/background_task.dart';
import 'package:pocketllm_lite/models/model_manifest.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';

class _TestModelStorageService extends ModelStorageService {
  _TestModelStorageService(
    this.root, {
    this.freeSpaceBytes,
  }) : super(directoryProvider: () async => root);

  final Directory root;
  final int? freeSpaceBytes;

  @override
  Future<int> getAvailableDiskSpace() async {
    final value = freeSpaceBytes;
    if (value == null) {
      throw StateError('Disk space unavailable');
    }
    return value;
  }
}

void main() {
  late Directory tempDir;
  late Directory modelsDir;
  late _TestModelStorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('blorple_storage_test_');
    storage = _TestModelStorageService(
      tempDir,
      freeSpaceBytes: 8 * 1024 * 1024 * 1024,
    );
    modelsDir = await storage.getModelDirectory();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  BackgroundTask downloadTask({
    required String id,
    required BackgroundTaskState state,
    String? destination,
    Map<String, dynamic> metadata = const {},
  }) {
    final now = DateTime.now().toUtc();
    return BackgroundTask(
      id: id,
      type: BackgroundTaskType.modelDownload,
      title: 'Download $id',
      state: state,
      phase: state.name,
      destination: destination,
      metadata: metadata,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('leftover partial download detection', () {
    test(
      'lists orphan partials while never listing running, queued, paused, or resumable downloads',
      () async {
        final downloadsDir = Directory(p.join(modelsDir.path, '.downloads'));
        await downloadsDir.create(recursive: true);

        final runningPart =
            File(p.join(modelsDir.path, 'running-model', 'a.gguf.partial'));
        final queuedPart =
            File(p.join(modelsDir.path, 'queued-model', 'b.gguf.partial'));
        final pausedPart =
            File(p.join(modelsDir.path, 'paused-model', 'c.gguf.partial'));
        final interruptedPart =
            File(p.join(modelsDir.path, 'resumable-worker', 'd.gguf.partial'));
        final failedResumablePart =
            File(p.join(downloadsDir.path, 'cactus-resumable.zip.part'));
        final activeInMemoryPart =
            File(p.join(modelsDir.path, 'in-memory', 'e.gguf.partial'));

        final orphanPart = File(
            p.join(modelsDir.path, 'abandoned-model', 'orphan.gguf.partial'));
        final cancelledPart =
            File(p.join(downloadsDir.path, 'cancelled-bundle.zip.part'));
        final orphanTmp = File(p.join(modelsDir.path, 'stale.tmp'));

        for (final file in [
          runningPart,
          queuedPart,
          pausedPart,
          interruptedPart,
          failedResumablePart,
          activeInMemoryPart,
          orphanPart,
          cancelledPart,
          orphanTmp,
        ]) {
          await file.parent.create(recursive: true);
          await file.writeAsBytes(const [1, 2, 3, 4]);
        }

        final tasks = [
          downloadTask(
            id: 't-running',
            state: BackgroundTaskState.running,
            destination: p.join(modelsDir.path, 'running-model', 'a.gguf'),
            metadata: {'partialPath': runningPart.path},
          ),
          downloadTask(
            id: 't-queued',
            state: BackgroundTaskState.queued,
            destination: p.join(modelsDir.path, 'queued-model', 'b.gguf'),
          ),
          downloadTask(
            id: 't-paused',
            state: BackgroundTaskState.paused,
            metadata: {'partialPath': pausedPart.path},
          ),
          downloadTask(
            id: 't-interrupted',
            state: BackgroundTaskState.interrupted,
            metadata: {
              'worker': true,
              'partialPath': interruptedPart.path,
            },
          ),
          downloadTask(
            id: 't-failed-resumable',
            state: BackgroundTaskState.failed,
            metadata: {
              'modelId': 'cactus-resumable',
              'resumeSupported': true,
            },
          ),
          downloadTask(
            id: 't-cancelled',
            state: BackgroundTaskState.cancelled,
            metadata: {
              'modelId': 'cancelled-bundle',
              'partialPath': cancelledPart.path,
            },
          ),
        ];

        final leftovers = await storage.findLeftoverPartials(
          tasks: tasks,
          activePartialPaths: [activeInMemoryPart.path],
        );
        final leftoverPaths =
            leftovers.map((item) => p.canonicalize(item.path)).toSet();

        expect(leftoverPaths, contains(p.canonicalize(orphanPart.path)));
        expect(leftoverPaths, contains(p.canonicalize(cancelledPart.path)));
        expect(leftoverPaths, contains(p.canonicalize(orphanTmp.path)));

        expect(
            leftoverPaths, isNot(contains(p.canonicalize(runningPart.path))));
        expect(leftoverPaths, isNot(contains(p.canonicalize(queuedPart.path))));
        expect(leftoverPaths, isNot(contains(p.canonicalize(pausedPart.path))));
        expect(
          leftoverPaths,
          isNot(contains(p.canonicalize(interruptedPart.path))),
        );
        expect(
          leftoverPaths,
          isNot(contains(p.canonicalize(failedResumablePart.path))),
        );
        expect(
          leftoverPaths,
          isNot(contains(p.canonicalize(activeInMemoryPart.path))),
        );
      },
    );

    test('deleteLeftoverPartial removes file and empty parent folder safely',
        () async {
      final orphan =
          File(p.join(modelsDir.path, 'orphan-dir', 'broken.gguf.partial'));
      await orphan.parent.create(recursive: true);
      await orphan.writeAsBytes(const [1, 2, 3]);

      await storage.deleteLeftoverPartial(orphan.path);

      expect(await orphan.exists(), isFalse);
      expect(await orphan.parent.exists(), isFalse);
    });

    test('deleteLeftoverPartial refuses non-partial files', () async {
      final modelFile = File(p.join(modelsDir.path, 'real', 'model.gguf'));
      await modelFile.parent.create(recursive: true);
      await modelFile.writeAsBytes(const [0x47, 0x47, 0x55, 0x46]);

      await expectLater(
        () => storage.deleteLeftoverPartial(modelFile.path),
        throwsStateError,
      );
      expect(await modelFile.exists(), isTrue);
    });
  });

  group('inspectStorage and off-UI SHA-256 verification', () {
    test('reports installed models with size, quantisation, and free space',
        () async {
      final gguf = File(
        p.join(modelsDir.path, 'demo-q4', 'Demo-Model-Q4_K_M.gguf'),
      );
      await gguf.parent.create(recursive: true);
      final bytes = <int>[0x47, 0x47, 0x55, 0x46, ...List.filled(64, 7)];
      await gguf.writeAsBytes(bytes);
      final expectedHash = sha256.convert(bytes).toString();

      final overview = await storage.inspectStorage(
        manifests: {
          'demo-q4': ModelManifest(
            id: 'demo-q4',
            displayName: 'Demo Model',
            source: 'huggingface:demo/demo-gguf',
            quantization: 'Q4_K_M',
            fileSizeBytes: bytes.length,
            sha256: expectedHash,
            status: ModelSupportStatus.installedUntested,
            lastVerified: DateTime.utc(2026, 12, 1),
          ),
        },
      );

      expect(overview.freeSpaceBytes, 8 * 1024 * 1024 * 1024);
      expect(overview.models, hasLength(1));
      final item = overview.models.single;
      expect(item.name, 'Demo Model');
      expect(item.sizeBytes, bytes.length);
      expect(item.quantization, 'Q4_K_M');
      expect(item.verifiedState, ModelVerifiedState.hashAvailable);

      final verified = await storage.verifyModelFile(item);
      expect(verified.status, ModelFileVerificationStatus.verified);
      expect(verified.actualSha256, expectedHash);
    });

    test('verifyModelFile reports mismatch when file bytes are corrupted',
        () async {
      final gguf = File(p.join(modelsDir.path, 'corrupt', 'Model-Q4_0.gguf'));
      await gguf.parent.create(recursive: true);
      final original = <int>[0x47, 0x47, 0x55, 0x46, 1, 2, 3, 4];
      final expectedHash = sha256.convert(original).toString();
      await gguf.writeAsBytes(<int>[0x47, 0x47, 0x55, 0x46, 9, 9, 9, 9]);

      final item = StoredModelItem(
        id: 'corrupt',
        name: 'Corrupt Model',
        localPath: gguf.path,
        sizeBytes: 8,
        format: 'GGUF',
        quantization: 'Q4_0',
        trustedSha256: expectedHash,
        verifiedState: ModelVerifiedState.hashAvailable,
      );

      final result = await storage.verifyModelFile(item);
      expect(result.status, ModelFileVerificationStatus.mismatch);
      expect(result.expectedSha256, expectedHash);
      expect(result.actualSha256, isNot(expectedHash));
    });

    test('verifyModelFile reports noHashKnown when no trusted hash exists',
        () async {
      final gguf = File(p.join(modelsDir.path, 'custom', 'Custom.gguf'));
      await gguf.parent.create(recursive: true);
      await gguf.writeAsBytes(const [0x47, 0x47, 0x55, 0x46, 1, 2, 3]);

      final item = StoredModelItem(
        id: 'custom',
        name: 'Custom',
        localPath: gguf.path,
        sizeBytes: 7,
        format: 'GGUF',
        verifiedState: ModelVerifiedState.noHashKnown,
      );

      final result = await storage.verifyModelFile(item);
      expect(result.status, ModelFileVerificationStatus.noHashKnown);
    });
  });
}
