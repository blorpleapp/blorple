import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pocketllm_lite/features/media/domain/speech_models.dart';
import 'package:pocketllm_lite/services/model_download_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';

class _Storage extends ModelStorageService {
  _Storage(Directory root) : super(directoryProvider: () async => root);

  @override
  Future<int> getAvailableDiskSpace() async => 1 << 40;
}

class _Files implements HttpClientAdapter {
  _Files(this.files);
  final Map<String, List<int>> files;
  final List<String> asked = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final name = options.uri.pathSegments.last;
    if (options.method == 'GET') asked.add(name);
    final bytes = files[name]!;
    return ResponseBody.fromBytes(
      options.method == 'HEAD' ? const [] : bytes,
      200,
      headers: {
        Headers.contentLengthHeader: ['${bytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('blorple_speech_dl_'));
  tearDown(() => root.deleteSync(recursive: true));

  final model = [...'GGUF'.codeUnits, ...List.filled(2000, 1)];
  final tokenizer = '{"model":{}}'.codeUnits;

  SpeechModelFile file(String name, List<int> bytes) => SpeechModelFile(
        repo: 'test/speech',
        commit: 'c' * 40,
        name: name,
        sizeBytes: bytes.length,
        sha256: sha256.convert(bytes).toString(),
      );
  final speech = SpeechModel(
    id: 'test-speech',
    name: 'Test speech',
    runtime: SpeechRuntime.liteRt,
    files: [file('model.gguf', model), file('tokenizer.json', tokenizer)],
  );

  test('both files arrive with one progress, and are not loaded twice',
      () async {
    final adapter = _Files({'model.gguf': model, 'tokenizer.json': tokenizer});
    final storage = _Storage(root);
    final service = ModelDownloadService(
      dio: Dio()..httpClientAdapter = adapter,
      storage: storage,
      networkPolicy: NetworkPolicyService.test(),
    );
    final progress = <double>[];
    await service.downloadSpeechModel(
      speech,
      onProgress: (value) => progress.add(value.progress),
    );
    final folder = await storage.speechModelFolder(speech);
    expect(p.basename(folder.parent.path), 'speech_models');
    for (final expected in speech.files) {
      expect(
        File(p.join(folder.path, expected.name)).lengthSync(),
        expected.sizeBytes,
      );
    }
    expect(progress.last, closeTo(1, 0.001));
    expect(progress, everyElement(lessThanOrEqualTo(1.0)));

    final before = adapter.asked.length;
    await service.downloadSpeechModel(speech);
    expect(adapter.asked, hasLength(before));
  });

  test('a file with another content is refused and removed', () async {
    final wrong = [...tokenizer]..[3] = 0x20;
    final storage = _Storage(root);
    final service = ModelDownloadService(
      dio: Dio()
        ..httpClientAdapter =
            _Files({'model.gguf': model, 'tokenizer.json': wrong}),
      storage: storage,
      networkPolicy: NetworkPolicyService.test(),
    );
    await expectLater(service.downloadSpeechModel(speech), throwsA(anything));
    final folder = await storage.speechModelFolder(speech);
    expect(File(p.join(folder.path, 'tokenizer.json')).existsSync(), isFalse);
  });

  test('a speech model is listed, deleted and never half installed', () async {
    final storage = _Storage(root);
    final real = speechModels.first;
    final folder = await storage.speechModelFolder(real);
    folder.createSync(recursive: true);
    final main = File(p.join(folder.path, real.files.first.name));
    // A file of the right size, without writing 40 MB.
    main.openSync(mode: FileMode.write)
      ..truncateSync(real.files.first.sizeBytes)
      ..closeSync();
    expect(await storage.installedSpeechModelIds(), isEmpty);
    File(p.join(folder.path, real.files.last.name))
        .openSync(mode: FileMode.write)
      ..truncateSync(real.files.last.sizeBytes)
      ..closeSync();
    expect(await storage.installedSpeechModelIds(), {real.id});
  });
}
