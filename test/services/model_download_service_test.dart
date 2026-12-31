import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:pocketllm_lite/services/download_space.dart';
import 'package:pocketllm_lite/services/model_download_service.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';

final _gguf = <int>[...'GGUF'.codeUnits, ...List.filled(60, 1)];

Future<String> _download(ModelDownloadService service) => service.downloadGguf(
      modelName: 'Fixture',
      url: 'https://example.test/fixture.gguf',
      expectedFilename: 'fixture.gguf',
      expectedSizeBytes: _gguf.length,
    );

void main() {
  test('restarts safely when a resumed file receives HTTP 200', () async {
    final root = await Directory.systemTemp.createTemp('pocketllm_download_');
    addTearDown(() => root.delete(recursive: true));
    final adapter = _RangeIgnoringAdapter(_gguf);
    final storage = _FakeStorage(root);
    final models = await storage.getModelDirectory();
    final partial = File(
      path.join(models.path, 'fixture', 'fixture.gguf.partial'),
    );
    await partial.parent.create(recursive: true);
    await partial.writeAsBytes(_gguf.take(7).toList());

    final installed = await _download(
      ModelDownloadService(
        dio: Dio()..httpClientAdapter = adapter,
        storage: storage,
      ),
    );

    expect(adapter.rangedGets, 1);
    expect(await partial.exists(), isFalse);
    expect(await File(installed).readAsBytes(), _gguf);
  });

  group('free storage', () {
    late Directory root;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('pocketllm_space_');
    });

    tearDown(() => root.delete(recursive: true));

    // The fixture has 64 bytes; the margin is 15%, rounded up to 10.
    Future<String> download(int free, {int saved = 0}) async {
      final storage = _FakeStorage(root, freeBytes: free);
      if (saved > 0) {
        final partial =
            File('${await storage.targetPathFor('fixture.gguf')}.partial');
        await partial.parent.create(recursive: true);
        await partial.writeAsBytes(_gguf.take(saved).toList());
      }
      return _download(
        ModelDownloadService(
          dio: Dio()..httpClientAdapter = _RangeIgnoringAdapter(_gguf),
          networkPolicy: _RecordingPolicy(),
          storage: storage,
        ),
      );
    }

    final refused = throwsA(isA<NotEnoughStorageException>());

    test('a full phone refuses the download', () async {
      await expectLater(download(0), refused);
    });

    test('just enough is accepted, one byte less is not', () async {
      await expectLater(download(73), refused);
      expect(await File(await download(74)).readAsBytes(), _gguf);
    });

    test('a half-finished download only needs the rest', () async {
      await expectLater(download(41, saved: 32), refused);
      expect(
        await File(await download(42, saved: 32)).readAsBytes(),
        _gguf,
      );
    });

    test('a finished part installs on a full phone', () async {
      expect(
        await File(await download(0, saved: _gguf.length)).readAsBytes(),
        _gguf,
      );
    });
  });

  group('redirects', () {
    late Directory root;
    late _FakeStorage storage;

    setUp(() async {
      root = await Directory.systemTemp.createTemp('pocketllm_redirect_');
      storage = _FakeStorage(root);
    });

    tearDown(() => root.delete(recursive: true));

    test('follows an HTTPS redirect and evaluates every hop', () async {
      final adapter = _RedirectingAdapter(
        _gguf,
        redirects: {
          'https://example.test/fixture.gguf':
              'https://cdn.example.test/blob/1',
        },
      );
      final policy = _RecordingPolicy();
      final installed = await _download(
        ModelDownloadService(
          dio: Dio()..httpClientAdapter = adapter,
          networkPolicy: policy,
          storage: storage,
        ),
      );

      expect(await File(installed).exists(), isTrue);
      expect(policy.hosts, contains('example.test'));
      expect(policy.hosts, contains('cdn.example.test'),
          reason: 'the CDN hop must be evaluated by network policy');
    });

    test('a redirect blocked by policy never reaches the network', () async {
      final adapter = _RedirectingAdapter(
        _gguf,
        redirects: {
          'https://example.test/fixture.gguf':
              'https://tracker.example.test/blob',
        },
      );
      final policy = _RecordingPolicy(blockedHosts: {'tracker.example.test'});

      await expectLater(
        _download(
          ModelDownloadService(
            dio: Dio()..httpClientAdapter = adapter,
            networkPolicy: policy,
            storage: storage,
          ),
        ),
        throwsA(anything),
      );
      expect(adapter.requestedHosts, isNot(contains('tracker.example.test')));
    });

    test('refuses an HTTPS to HTTP downgrade', () async {
      final adapter = _RedirectingAdapter(
        _gguf,
        redirects: {
          'https://example.test/fixture.gguf': 'http://cdn.example.test/blob',
        },
      );
      await expectLater(
        _download(
          ModelDownloadService(
            dio: Dio()..httpClientAdapter = adapter,
            networkPolicy: _RecordingPolicy(),
            storage: storage,
          ),
        ),
        throwsA(anything),
      );
      expect(adapter.requestedHosts, isNot(contains('cdn.example.test')));
    });

    test('stops after too many redirects', () async {
      final adapter = _RedirectingAdapter(_gguf, loopForever: true);
      await expectLater(
        _download(
          ModelDownloadService(
            dio: Dio()..httpClientAdapter = adapter,
            networkPolicy: _RecordingPolicy(),
            storage: storage,
          ),
        ),
        throwsA(anything),
      );
      expect(adapter.requestCount, lessThan(20));
    });
  });
}

class _FakeStorage extends ModelStorageService {
  final Directory root;
  final int freeBytes;

  _FakeStorage(this.root, {this.freeBytes = 4 * 1024 * 1024 * 1024});

  @override
  Future<Directory> getModelDirectory() async {
    final directory = Directory(path.join(root.path, 'models'));
    await directory.create(recursive: true);
    return directory;
  }

  @override
  Future<int> getAvailableDiskSpace() async => freeBytes;
}

class _RangeIgnoringAdapter implements HttpClientAdapter {
  final List<int> bundle;
  int rangedGets = 0;
  int fullGets = 0;

  _RangeIgnoringAdapter(this.bundle);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final headers = {
      'accept-ranges': ['bytes'],
      'etag': ['"fixture-v1"'],
      Headers.contentLengthHeader: ['${bundle.length}'],
    };
    if (options.method == 'HEAD') {
      return ResponseBody.fromBytes(const [], 200, headers: headers);
    }
    if (options.headers.keys.any((key) => key.toLowerCase() == 'range')) {
      rangedGets++;
      // Intentionally ignore Range and return the complete body with 200.
    } else {
      fullGets++;
    }
    return ResponseBody.fromBytes(bundle, 200, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

class _RecordingPolicy extends NetworkPolicyService {
  final Set<String> blockedHosts;
  final List<String> hosts = [];

  _RecordingPolicy({this.blockedHosts = const {}}) : super.test();

  @override
  NetworkPolicyResult evaluateConnection({
    required Uri uri,
    required ConnectionPurpose purpose,
    required String trigger,
    required String infoSent,
  }) {
    hosts.add(uri.host);
    if (blockedHosts.contains(uri.host)) {
      return const NetworkPolicyResult(allowed: false, reason: 'blocked');
    }
    return const NetworkPolicyResult(allowed: true);
  }
}

class _RedirectingAdapter implements HttpClientAdapter {
  final List<int> bundle;
  final Map<String, String> redirects;
  final bool loopForever;
  final List<String> requestedHosts = [];
  int requestCount = 0;

  _RedirectingAdapter(
    this.bundle, {
    this.redirects = const {},
    this.loopForever = false,
  });

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    requestedHosts.add(options.uri.host);
    if (loopForever) {
      return ResponseBody.fromBytes(const [], 302,
          headers: {
            'location': ['https://example.test/loop/$requestCount'],
          });
    }
    final target = redirects[options.uri.toString()];
    if (target != null) {
      return ResponseBody.fromBytes(const [], 302,
          headers: {
            'location': [target],
          });
    }
    return ResponseBody.fromBytes(bundle, 200, headers: {
      'content-length': ['${bundle.length}'],
      'etag': ['"fixture"'],
    });
  }

  @override
  void close({bool force = false}) {}
}
