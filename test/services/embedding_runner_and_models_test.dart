import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart' hide ProgressCallback;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/features/rag/domain/rag_models.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/device_spec_service.dart';
import 'package:pocketllm_lite/services/document_ingestion_service.dart';
import 'package:pocketllm_lite/services/embedding_service.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/llama_cpp_inference_service.dart';
import 'package:pocketllm_lite/services/llama_embedding_runner.dart';
import 'package:pocketllm_lite/services/model_download_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';
import 'package:pocketllm_lite/services/rag_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/vector_store_service.dart';

class _MemoryStorage extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      values.containsKey(key) ? values[key] : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    values[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    values.remove(key);
  }
}

class _FakeModelStorage extends ModelStorageService {
  final Directory root;

  _FakeModelStorage(this.root);

  @override
  Future<Directory> getModelDirectory() async {
    final dir = Directory(p.join(root.path, 'models'));
    await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<int> getAvailableDiskSpace() async => 8 * 1024 * 1024 * 1024;
}

class _StaticBytesAdapter implements HttpClientAdapter {
  final List<int> payload;

  _StaticBytesAdapter(this.payload);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final headers = <String, List<String>>{
      'accept-ranges': ['bytes'],
      Headers.contentLengthHeader: ['${payload.length}'],
    };
    if (options.method == 'HEAD') {
      return ResponseBody.fromBytes(const [], 200, headers: headers);
    }
    return ResponseBody.fromBytes(payload, 200, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeTimer implements Timer {
  final Duration duration;
  final void Function() callback;
  bool _active = true;
  bool cancelled = false;

  _FakeTimer(this.duration, this.callback);

  void fire() {
    if (!_active) return;
    _active = false;
    callback();
  }

  @override
  void cancel() {
    _active = false;
    cancelled = true;
  }

  @override
  bool get isActive => _active;

  @override
  int get tick => _active ? 0 : 1;
}

class _FakeEmbeddingEngine implements EmbeddingEngineHandle {
  final int dimension;
  final int? hardRejectAboveTokens;
  final Duration callDelay;
  final List<String> seenTexts = [];
  int embedCalls = 0;
  int embedBatchCalls = 0;
  int disposeCalls = 0;
  int _inFlight = 0;
  int maxConcurrent = 0;
  bool _rejectedOnce = false;

  _FakeEmbeddingEngine({
    required this.dimension,
    this.hardRejectAboveTokens,
    this.callDelay = Duration.zero,
  });

  int _countTokens(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  @override
  Future<int> getTokenCount(String text) async => _countTokens(text);

  @override
  Future<List<double>> embed(String text, {bool normalize = true}) async {
    embedCalls++;
    return _runSingle(text);
  }

  @override
  Future<List<List<double>>> embedBatch(
    List<String> texts, {
    bool normalize = true,
  }) async {
    embedBatchCalls++;
    final out = <List<double>>[];
    for (final text in texts) {
      out.add(await _runSingle(text));
    }
    return out;
  }

  Future<List<double>> _runSingle(String text) async {
    _inFlight++;
    if (_inFlight > maxConcurrent) maxConcurrent = _inFlight;
    try {
      if (callDelay > Duration.zero) {
        await Future<void>.delayed(callDelay);
      }
      final tokens = _countTokens(text);
      if (hardRejectAboveTokens != null &&
          !_rejectedOnce &&
          tokens > hardRejectAboveTokens!) {
        _rejectedOnce = true;
        throw StateError('Embedding input too long for micro-batch capacity');
      }
      seenTexts.add(text);
      return List<double>.filled(dimension, 1.0 / dimension);
    } finally {
      _inFlight--;
    }
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

class _RecordingBatchInference
    implements InferenceService, BatchEmbeddingSupport {
  final Map<String, int> dimensionsByModel;
  final Future<void> Function(String text, String modelId)? onEmbed;
  final bool failAll;
  final List<(String modelId, String text)> calls = [];
  int batchCallCount = 0;

  _RecordingBatchInference({
    this.dimensionsByModel = const {
      'bge-small-en-v1.5-q8_0': 384,
      'nomic-embed-text-v1.5.q8_0': 768,
      'embeddinggemma-300m-q8_0': 768,
    },
    this.onEmbed,
    this.failAll = false,
  });

  List<double> _vectorFor(String text, String modelId) {
    final dim = dimensionsByModel[modelId] ?? 4;
    final vec = List<double>.filled(dim, 0.0);
    // Deterministic unit-ish vector keyed on model and text so same-model
    // cosine similarity works meaningfully.
    final seed = text.toLowerCase().contains('solar')
        ? 0
        : text.toLowerCase().contains('lunar')
            ? 1
            : 2;
    vec[seed % dim] = 1.0;
    return vec;
  }

  @override
  Future<List<double>> generateEmbeddings(String text, String modelId) async {
    if (failAll) {
      throw const InferenceError('corrupt embedding weights');
    }
    calls.add((modelId, text));
    await onEmbed?.call(text, modelId);
    return _vectorFor(text, modelId);
  }

  @override
  Future<List<List<double>>> generateEmbeddingsBatch(
    List<String> texts,
    String modelId,
  ) async {
    if (failAll) {
      throw const InferenceError('corrupt embedding weights');
    }
    batchCallCount++;
    final out = <List<double>>[];
    for (final text in texts) {
      calls.add((modelId, text));
      await onEmbed?.call(text, modelId);
      out.add(_vectorFor(text, modelId));
    }
    return out;
  }

  @override
  Stream<ChatToken> chatStream(ChatRequest request) => const Stream.empty();
  @override
  Future<InferenceMetrics> getMetrics() async => const InferenceMetrics();
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<List<LLMModel>> listModels() async => const [];
  @override
  Future<void> loadModel(String modelId,
      {ProgressCallback? onProgress}) async {}
  @override
  Future<void> unloadModel(String modelId) async {}
}

void main() {
  group('EmbeddingModelOption table & prefixes', () {
    test('lists three pinned llama.cpp models first and legacy Cactus last',
        () {
      expect(defaultEmbeddingModelId, 'bge-small-en-v1.5-q8_0');
      expect(supportedEmbeddingModels, hasLength(5));

      final gguf = supportedEmbeddingModels.take(3).toList();
      final legacy = supportedEmbeddingModels.skip(3).toList();

      expect(
        gguf.map((m) => m.id).toList(),
        [
          'bge-small-en-v1.5-q8_0',
          'nomic-embed-text-v1.5.q8_0',
          'embeddinggemma-300m-q8_0',
        ],
      );
      expect(
        gguf.every((m) =>
            m.runtime == EmbeddingModelRuntime.llamaCpp &&
            m.offeredForNewDownloads),
        isTrue,
      );
      expect(
        legacy.every((m) =>
            m.runtime == EmbeddingModelRuntime.cactus &&
            !m.offeredForNewDownloads),
        isTrue,
      );

      final bge = embeddingModelById('bge-small-en-v1.5-q8_0')!;
      expect(bge.repo, 'CompendiumLabs/bge-small-en-v1.5-gguf');
      expect(bge.commit, 'd32f8c040ea3b516330eeb75b72bcc2d3a780ab7');
      expect(bge.filename, 'bge-small-en-v1.5-q8_0.gguf');
      expect(bge.sizeBytes, 36806944);
      expect(
        bge.sha256,
        'ec38e8da142596baa913124ae50550de284b6916bf59577ef2f0cb9660c2f514',
      );
      expect(bge.dimension, 384);
      expect(bge.maxTokens, 512);
      expect(
        bge.downloadUrl,
        'https://huggingface.co/CompendiumLabs/bge-small-en-v1.5-gguf/resolve/'
        'd32f8c040ea3b516330eeb75b72bcc2d3a780ab7/bge-small-en-v1.5-q8_0.gguf',
      );

      final nomic = embeddingModelById('nomic-embed-text-v1.5.q8_0')!;
      expect(nomic.sizeBytes, 146146432);
      expect(
        nomic.sha256,
        '3e24342164b3d94991ba9692fdc0dd08e3fd7362e0aacc396a9a5c54a544c3b7',
      );
      expect(nomic.dimension, 768);
      expect(nomic.maxTokens, 2048);

      final gemma = embeddingModelById('embeddinggemma-300m-q8_0')!;
      expect(gemma.sizeBytes, 333590944);
      expect(
        gemma.sha256,
        'b5ce9d77a3fc4b3b39ccb5643c36777911cc4eb46a66962eadfa3f5f60490d63',
      );
      expect(gemma.dimension, 768);
      expect(gemma.maxTokens, 2048);

      final storeModels = ggufEmbeddingStoreModels();
      expect(storeModels, hasLength(3));
      expect(
        storeModels.every(
          (m) => m.isGguf && m.capabilities.contains('Embeddings'),
        ),
        isTrue,
      );
    });

    test(
        'applies exact query and document prefixes per model and none for Cactus or remote',
        () {
      expect(
        applyEmbeddingPrefix(
          'mars rovers',
          'bge-small-en-v1.5-q8_0',
          EmbeddingPurpose.query,
        ),
        'Represent this sentence for searching relevant passages: mars rovers',
      );
      expect(
        applyEmbeddingPrefix(
          'mars rovers',
          'bge-small-en-v1.5-q8_0',
          EmbeddingPurpose.document,
        ),
        'mars rovers',
      );

      expect(
        applyEmbeddingPrefix(
          'mars rovers',
          'nomic-embed-text-v1.5.q8_0',
          EmbeddingPurpose.query,
        ),
        'search_query: mars rovers',
      );
      expect(
        applyEmbeddingPrefix(
          'mars rovers',
          'nomic-embed-text-v1.5.q8_0',
          EmbeddingPurpose.document,
        ),
        'search_document: mars rovers',
      );

      expect(
        applyEmbeddingPrefix(
          'mars rovers',
          'embeddinggemma-300m-q8_0',
          EmbeddingPurpose.query,
        ),
        'task: search result | query: mars rovers',
      );
      expect(
        applyEmbeddingPrefix(
          'mars rovers',
          'embeddinggemma-300m-q8_0',
          EmbeddingPurpose.document,
        ),
        'title: none | text: mars rovers',
      );

      // Legacy Cactus and remote models receive no prefix.
      for (final modelId in const [
        'qwen3-0.6-embed',
        'nomic2-embed-300m',
        'text-embedding-3-small',
      ]) {
        expect(
          applyEmbeddingPrefix('mars rovers', modelId, EmbeddingPurpose.query),
          'mars rovers',
        );
        expect(
          applyEmbeddingPrefix(
              'mars rovers', modelId, EmbeddingPurpose.document),
          'mars rovers',
        );
      }
    });

    test('EmbeddingService rejects mismatched vector dimensions', () async {
      final wrongDimBackend = _RecordingBatchInference(
        dimensionsByModel: const {'bge-small-en-v1.5-q8_0': 128},
      );
      final service = EmbeddingService.custom(
        resolveService: (_) async => wrongDimBackend,
      );

      await expectLater(
        service.generateEmbedding(
          'hello',
          'bge-small-en-v1.5-q8_0',
          purpose: EmbeddingPurpose.query,
        ),
        throwsA(
          isA<InferenceError>().having(
            (e) => e.message,
            'message',
            allOf(contains('128'), contains('384')),
          ),
        ),
      );

      await expectLater(
        service.generateEmbeddings(
          const ['a', 'b'],
          'bge-small-en-v1.5-q8_0',
          purpose: EmbeddingPurpose.document,
        ),
        throwsA(isA<InferenceError>()),
      );
    });
  });

  group('ModelDownloadService GGUF checksum and size enforcement', () {
    late Directory tempRoot;
    late _FakeModelStorage storage;
    late List<int> validGgufPayload;
    late String validSha256;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('pocketllm_emb_dl_');
      storage = _FakeModelStorage(tempRoot);
      validGgufPayload = <int>[
        0x47, 0x47, 0x55, 0x46, // "GGUF" magic
        ...List<int>.generate(64, (i) => i & 0xff),
      ];
      validSha256 = sha256.convert(validGgufPayload).toString();
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('deletes partial file and refuses install on SHA-256 mismatch',
        () async {
      final downloader = ModelDownloadService(
        dio: Dio()..httpClientAdapter = _StaticBytesAdapter(validGgufPayload),
        storage: storage,
      );
      await expectLater(
        downloader.downloadGguf(
          modelName: 'BGE Small EN v1.5',
          url: 'https://example.test/bge-small-en-v1.5-q8_0.gguf',
          expectedFilename: 'bge-small-en-v1.5-q8_0.gguf',
          expectedSizeBytes: validGgufPayload.length,
          expectedSha256: '0' * 64,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('checksum'),
          ),
        ),
      );
      final modelsDir = await storage.getModelDirectory();
      final targetPath = p.join(
        modelsDir.path,
        'bge-small-en-v1.5-q8_0',
        'bge-small-en-v1.5-q8_0.gguf',
      );
      expect(await File('$targetPath.partial').exists(), isFalse);
      expect(await File(targetPath).exists(), isFalse);
    });

    test('deletes partial file and refuses install on wrong byte size',
        () async {
      final downloader = ModelDownloadService(
        dio: Dio()..httpClientAdapter = _StaticBytesAdapter(validGgufPayload),
        storage: storage,
      );
      await expectLater(
        downloader.downloadGguf(
          modelName: 'BGE Small EN v1.5',
          url: 'https://example.test/bge-small-en-v1.5-q8_0.gguf',
          expectedFilename: 'bge-small-en-v1.5-q8_0.gguf',
          expectedSizeBytes: validGgufPayload.length + 100,
          expectedSha256: validSha256,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('size'),
          ),
        ),
      );
      final modelsDir = await storage.getModelDirectory();
      final targetPath = p.join(
        modelsDir.path,
        'bge-small-en-v1.5-q8_0',
        'bge-small-en-v1.5-q8_0.gguf',
      );
      expect(await File('$targetPath.partial').exists(), isFalse);
      expect(await File(targetPath).exists(), isFalse);
    });

    test('installs verified GGUF when size and SHA-256 match', () async {
      final downloader = ModelDownloadService(
        dio: Dio()..httpClientAdapter = _StaticBytesAdapter(validGgufPayload),
        storage: storage,
      );
      final installedPath = await downloader.downloadGguf(
        modelName: 'BGE Small EN v1.5',
        url: 'https://example.test/bge-small-en-v1.5-q8_0.gguf',
        expectedFilename: 'bge-small-en-v1.5-q8_0.gguf',
        expectedSizeBytes: validGgufPayload.length,
        expectedSha256: validSha256,
      );
      expect(await File(installedPath).exists(), isTrue);
      expect(await File('$installedPath.partial').exists(), isFalse);
      expect(installedPath, contains('bge-small-en-v1.5-q8_0'));
    });
  });

  group('LlamaEmbeddingRunner', () {
    late Directory tempDir;
    late File dummyModel;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('pocketllm_runner_');
      dummyModel = File(p.join(tempDir.path, 'bge-small-en-v1.5-q8_0.gguf'));
      await dummyModel.writeAsBytes(const [0x47, 0x47, 0x55, 0x46, 0, 0, 0, 0]);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('truncates long inputs by tokens and never rejects them', () async {
      final engine = _FakeEmbeddingEngine(
        dimension: 384,
        hardRejectAboveTokens: 510, // simulate BOS/EOS overhead on 1st call
      );
      final loadedContexts = <int>[];
      final runner = LlamaEmbeddingRunner(
        locateModel: (id) async => GgufModelLocation(
          id: id,
          file: dummyModel,
          totalBytes: 36806944,
        ),
        loadEngine: (path, contextSize) async {
          loadedContexts.add(contextSize);
          return engine;
        },
      );

      final longText = List.generate(700, (i) => 'word$i').join(' ');
      final vector = await runner.embed(longText, 'bge-small-en-v1.5-q8_0');

      expect(vector, hasLength(384));
      expect(loadedContexts, [512]);
      expect(engine.seenTexts, hasLength(1));
      final passedTokens = engine.seenTexts.single.split(RegExp(r'\s+')).length;
      expect(passedTokens, lessThanOrEqualTo(510));
      expect(passedTokens, greaterThan(450));
      await runner.dispose();
    });

    test('throws a clear error when engine returns wrong vector dimension',
        () async {
      final engine = _FakeEmbeddingEngine(dimension: 256);
      final runner = LlamaEmbeddingRunner(
        locateModel: (id) async => GgufModelLocation(
          id: id,
          file: dummyModel,
          totalBytes: 36806944,
        ),
        loadEngine: (_, __) async => engine,
      );

      await expectLater(
        runner.embed('hello world', 'bge-small-en-v1.5-q8_0'),
        throwsA(
          isA<InferenceError>().having(
            (e) => e.message,
            'message',
            allOf(contains('256'), contains('384')),
          ),
        ),
      );
      await runner.dispose();
    });

    test('unloads after 60 idle seconds using fake clock and fake timer',
        () async {
      var now = DateTime.utc(2026, 12, 1, 12, 0, 0);
      final timers = <_FakeTimer>[];
      final engines = <_FakeEmbeddingEngine>[];

      final runner = LlamaEmbeddingRunner(
        locateModel: (id) async => GgufModelLocation(
          id: id,
          file: dummyModel,
          totalBytes: 36806944,
        ),
        loadEngine: (_, __) async {
          final e = _FakeEmbeddingEngine(dimension: 384);
          engines.add(e);
          return e;
        },
        now: () => now,
        createTimer: (duration, cb) {
          final t = _FakeTimer(duration, cb);
          timers.add(t);
          return t;
        },
      );

      expect(runner.isLoaded, isFalse);
      await runner.embed('first query', 'bge-small-en-v1.5-q8_0');
      expect(runner.isLoaded, isTrue);
      expect(engines, hasLength(1));
      expect(timers.last.duration, const Duration(seconds: 60));

      // Before 60s elapsed, firing does not unload.
      now = now.add(const Duration(seconds: 59));
      await runner.checkIdleUnload();
      expect(runner.isLoaded, isTrue);
      expect(engines.single.disposeCalls, 0);

      // At 60s elapsed, idle timer frees the engine.
      now = now.add(const Duration(seconds: 1));
      timers.last.fire();
      await Future<void>.delayed(Duration.zero);
      expect(runner.isLoaded, isFalse);
      expect(engines.single.disposeCalls, 1);

      // Next call loads lazily again; memory pressure frees immediately.
      await runner.embed('second query', 'bge-small-en-v1.5-q8_0');
      expect(runner.isLoaded, isTrue);
      expect(engines, hasLength(2));
      await runner.onMemoryPressure();
      expect(runner.isLoaded, isFalse);
      expect(engines.last.disposeCalls, 1);
    });

    test('serializes concurrent calls and uses embedBatch for batches',
        () async {
      final engine = _FakeEmbeddingEngine(
        dimension: 384,
        callDelay: const Duration(milliseconds: 10),
      );
      final runner = LlamaEmbeddingRunner(
        locateModel: (id) async => GgufModelLocation(
          id: id,
          file: dummyModel,
          totalBytes: 36806944,
        ),
        loadEngine: (_, __) async => engine,
      );

      final results = await Future.wait([
        runner.embed('one', 'bge-small-en-v1.5-q8_0'),
        runner.embedBatch(const ['two', 'three'], 'bge-small-en-v1.5-q8_0'),
      ]);

      expect(results[0], hasLength(384));
      expect(results[1], hasLength(2));
      expect(engine.maxConcurrent, 1);
      expect(engine.embedBatchCalls, 1);
      await runner.dispose();
    });

    test(
        'unloads chat model briefly with notice when memory is too tight for both',
        () async {
      final engine = _FakeEmbeddingEngine(dimension: 384);
      var chatUnloaded = false;
      final runner = LlamaEmbeddingRunner(
        locateModel: (id) async => GgufModelLocation(
          id: id,
          file: dummyModel,
          totalBytes: 36806944,
        ),
        loadEngine: (_, __) async => engine,
        readHardwareProfile: () async => const DeviceHardwareProfile(
          totalRamGB: 4.0,
          availableRamGB: 1.5,
          cpuArchitecture: 'arm64-v8a',
          cpuCores: 8,
          hasGpuAcceleration: true,
          availableStorageGB: 20.0,
          thermalState: 'none',
        ),
        isChatModelLoaded: () => true,
        loadedChatModelBytes: () => 2 * 1024 * 1024 * 1024,
        loadedChatContextSize: () => 4096,
        unloadChatModel: () async {
          chatUnloaded = true;
          return true;
        },
      );

      final vector =
          await runner.embed('low ram check', 'bge-small-en-v1.5-q8_0');
      expect(vector, hasLength(384));
      expect(chatUnloaded, isTrue);
      // Freed immediately after embedding so chat model can reload cleanly.
      expect(runner.isLoaded, isFalse);
      final notice = runner.takeMemoryNotice();
      expect(notice, isNotNull);
      expect(notice!.toLowerCase(), contains('memory'));
    });
  });

  group('Model switching, interrupted re-index, and missing/broken embedder',
      () {
    late Directory hiveDir;
    late Directory docsDir;
    late VectorStoreService vectorStore;
    late BackgroundTaskService tasks;
    late _MemoryStorage storage;

    setUp(() async {
      hiveDir = await Directory.systemTemp.createTemp('pocketllm_switch_hive_');
      docsDir = await Directory.systemTemp.createTemp('pocketllm_switch_docs_');
      Hive.init(hiveDir.path);
      vectorStore = VectorStoreService();
      await vectorStore.init();
      tasks = BackgroundTaskService();
      await tasks.init();
      storage = _MemoryStorage();
    });

    tearDown(() async {
      await Hive.close();
      if (await hiveDir.exists()) await hiveDir.delete(recursive: true);
      if (await docsDir.exists()) await docsDir.delete(recursive: true);
    });

    test(
        'documents remember their embedding model, never compare vectors across models, and keyword fallback still finds outdated docs',
        () async {
      final backend = _RecordingBatchInference();
      final embeddingService = EmbeddingService.custom(
        resolveService: (_) async => backend,
        isModelInstalled: (_) async => true,
      );
      final rag = RAGService(
        DocumentIngestionService(),
        embeddingService,
        vectorStore,
        storage,
        tasks,
      );

      await rag.configure(
        mode: RagRetrievalMode.hybrid,
        embeddingModelId: 'bge-small-en-v1.5-q8_0',
      );
      final solarFile = File(p.join(docsDir.path, 'solar.txt'));
      await solarFile.writeAsString(
        'Solar panel inverters convert direct current into alternating current '
        'for household circuits.',
      );
      final solarDoc = await rag.ingestDocument(solarFile);
      expect(solarDoc.embeddingModelId, 'bge-small-en-v1.5-q8_0');

      // Switch embedding model to Nomic (768d) and index a second document.
      await rag.configure(
        mode: RagRetrievalMode.hybrid,
        embeddingModelId: 'nomic-embed-text-v1.5.q8_0',
      );
      final lunarFile = File(p.join(docsDir.path, 'lunar.txt'));
      await lunarFile.writeAsString(
        'Lunar regolith shields habitats against cosmic radiation on the Moon.',
      );
      final lunarDoc = await rag.ingestDocument(lunarFile);
      expect(lunarDoc.embeddingModelId, 'nomic-embed-text-v1.5.q8_0');

      final docs = await rag.getDocuments();
      final outdated = docs
          .where(
            (d) => d.needsReindexFor(
              requiresEmbedding: true,
              activeEmbeddingModelId: 'nomic-embed-text-v1.5.q8_0',
            ),
          )
          .toList();
      expect(outdated.map((d) => d.id), [solarDoc.id]);

      // Hybrid search with Nomic (768d) must not crash on 384d solar vectors
      // and must still find solar.txt via keywords.
      final hybrid = await rag.retrieveContext(
        'solar panel inverters alternating current',
        topK: 4,
      );
      expect(
        hybrid.results.any((r) => r.chunk.documentId == solarDoc.id),
        isTrue,
      );
      // Even in pure semantic mode, outdated docs remain findable by keywords
      // until re-indexed, without ever comparing 384d vs 768d vectors.
      await rag.configure(
        mode: RagRetrievalMode.semantic,
        embeddingModelId: 'nomic-embed-text-v1.5.q8_0',
      );
      final semantic = await rag.retrieveContext(
        'solar panel inverters',
        topK: 4,
      );
      expect(
        semantic.results.any((r) => r.chunk.documentId == solarDoc.id),
        isTrue,
      );
      // Verify prefixes were applied for Nomic query.
      expect(
        backend.calls.any(
          (c) =>
              c.$1 == 'nomic-embed-text-v1.5.q8_0' &&
              c.$2.startsWith('search_query: '),
        ),
        isTrue,
      );
    });

    test(
        'interrupted batch re-index leaves every document either old+complete or new+complete',
        () async {
      final token = IndexingCancellationToken();
      var nomicEmbedCalls = 0;
      final backend = _RecordingBatchInference(
        onEmbed: (text, modelId) async {
          if (modelId == 'nomic-embed-text-v1.5.q8_0') {
            nomicEmbedCalls++;
            // Cancel during the second document so doc1 finishes and commits
            // while doc2 is aborted before commit.
            if (nomicEmbedCalls == 2) {
              token.cancel();
            }
          }
        },
      );
      final rag = RAGService(
        DocumentIngestionService(),
        EmbeddingService.custom(
          resolveService: (_) async => backend,
          isModelInstalled: (_) async => true,
        ),
        vectorStore,
        storage,
        tasks,
      );

      await rag.configure(
        mode: RagRetrievalMode.hybrid,
        embeddingModelId: 'bge-small-en-v1.5-q8_0',
      );

      final file1 = File(p.join(docsDir.path, 'alpha.txt'));
      await file1.writeAsString('Alpha document content about turbines.');
      final file2 = File(p.join(docsDir.path, 'beta.txt'));
      await file2.writeAsString('Beta document content about batteries.');

      final doc1 = await rag.ingestDocument(file1);
      final doc2 = await rag.ingestDocument(file2);

      // Switch to Nomic and trigger batch re-index with cancellation.
      await rag.configure(
        mode: RagRetrievalMode.hybrid,
        embeddingModelId: 'nomic-embed-text-v1.5.q8_0',
      );

      await expectLater(
        rag.reindexAllDocuments(
          onlyOutdated: true,
          cancellationToken: token,
        ),
        throwsA(isA<IndexingCancelledError>()),
      );

      final docsAfter = {
        for (final d in await rag.getDocuments()) d.id: d,
      };
      final d1 = docsAfter[doc1.id]!;
      final d2 = docsAfter[doc2.id]!;

      // One document is completely on the new model; the other stays completely
      // on the old model — no document is left half-indexed.
      final models = {d1.embeddingModelId, d2.embeddingModelId};
      expect(
        models,
        containsAll(['nomic-embed-text-v1.5.q8_0', 'bge-small-en-v1.5-q8_0']),
      );
      for (final d in [d1, d2]) {
        final chunks = await vectorStore.getChunksForDocument(d.id);
        expect(chunks, isNotEmpty);
        expect(chunks.length, d.totalChunks);
      }
    });

    test(
        'missing or broken embedder falls back to keyword search with clear notice',
        () async {
      final docFile = File(p.join(docsDir.path, 'guide.txt'));
      await docFile.writeAsString(
        'Emergency valve shutoff requires turning the red lever ninety degrees.',
      );

      // Index in keyword mode first, then switch to hybrid with missing embedder.
      final missingRag = RAGService(
        DocumentIngestionService(),
        EmbeddingService.custom(
          resolveService: (_) async => _RecordingBatchInference(),
          isModelInstalled: (_) async => false,
        ),
        vectorStore,
        storage,
        tasks,
      );
      await missingRag.configure(mode: RagRetrievalMode.keyword);
      await missingRag.ingestDocument(docFile);

      await missingRag.configure(
        mode: RagRetrievalMode.hybrid,
        embeddingModelId: 'bge-small-en-v1.5-q8_0',
      );
      final missingResult = await missingRag.retrieveContext(
        'emergency valve shutoff red lever',
        topK: 3,
      );
      expect(missingResult.results, isNotEmpty);
      expect(missingResult.notice, isNotNull);
      expect(missingResult.notice!.toLowerCase(), contains('keyword'));

      // Broken embedder (installed, but throws at runtime).
      final brokenRag = RAGService(
        DocumentIngestionService(),
        EmbeddingService.custom(
          resolveService: (_) async => _RecordingBatchInference(failAll: true),
          isModelInstalled: (_) async => true,
        ),
        vectorStore,
        storage,
        tasks,
      );
      final brokenResult = await brokenRag.retrieveContext(
        'emergency valve shutoff red lever',
        topK: 3,
      );
      expect(brokenResult.results, isNotEmpty);
      expect(brokenResult.notice, isNotNull);
      expect(brokenRag.lastEmbedderError, isNotNull);
    });
  });
}
