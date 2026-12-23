import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/features/chat/domain/models/reply_fallback.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/openai_compatible_inference_service.dart';
import 'package:pocketllm_lite/services/paired_host.dart';
import 'package:pocketllm_lite/services/paired_host_finder.dart';
import 'package:pocketllm_lite/services/qr_photo_reader.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart' as zx;

/// Two self-signed computers, made for this run: no key is kept in the repo.
final _fixtures = () {
  final folder = Directory.systemTemp.createTempSync('blorple_hosts_').path;
  final git =
      '${Platform.environment['ProgramFiles']}/Git/mingw64/bin/openssl.exe';
  final openssl =
      Platform.isWindows && File(git).existsSync() ? git : 'openssl';
  for (final name in ['a', 'b']) {
    final made = Process.runSync(openssl, [
      ...['req', '-x509', '-newkey', 'ec', '-nodes', '-days', '2'],
      ...['-pkeyopt', 'ec_paramgen_curve:prime256v1', '-subj', '/CN=$name'],
      ...['-keyout', '$folder/$name.key.pem', '-out', '$folder/$name.crt.pem'],
    ]);
    if (made.exitCode != 0) throw StateError('openssl: ${made.stderr}');
  }
  return folder;
}();
final _key = 'blrm_${'a' * 64}';
const _models = '{"data":[{"id":"qwen3:8b"},{"id":"llava"}]}';

String _fingerprintOf(String name) {
  final pem = File('$_fixtures/$name.crt.pem').readAsStringSync();
  final body = pem.split('\n').where((l) => !l.startsWith('-')).join();
  return sha256.convert(base64Decode(body.replaceAll('\r', ''))).toString();
}

Future<HttpServer> _serve(
  String name,
  FutureOr<void> Function(HttpRequest request) answer,
) async {
  final server = await HttpServer.bindSecure(
    InternetAddress.loopbackIPv4,
    0,
    SecurityContext()
      ..useCertificateChain('$_fixtures/$name.crt.pem')
      ..usePrivateKey('$_fixtures/$name.key.pem'),
  );
  server.listen((request) async => answer(request), onError: (_) {});
  addTearDown(() => server.close(force: true));
  return server;
}

RemoteProviderConfig _config({
  String baseUrl = 'http://192.168.1.20:11434',
  String? fingerprint,
}) =>
    RemoteProviderConfig(
      id: 'computer-1',
      name: 'Desk',
      baseUrl: baseUrl,
      apiKey: _key,
      modelId: 'qwen3:8b',
      paired: true,
      certificateSha256: fingerprint,
      fallbackModelId: 'phone-model',
      pairedModels: const ['qwen3:8b', 'llava'],
    );

const _request = ChatRequest(
  modelId: 'remote::computer-1::qwen3:8b',
  messages: [
    ChatRequestMessage(role: 'user', content: 'hi'),
  ],
);

String _event(String text) => 'data: ${jsonEncode({
          'choices': [
            {
              'delta': {'content': text},
            }
          ],
        })}\n\n';

PairedHostInferenceService _service(
  http.Client client, {
  Duration silence = const Duration(milliseconds: 40),
}) =>
    PairedHostInferenceService(
      _config(),
      network: NetworkGateway(client: client),
      checkTimeout: const Duration(milliseconds: 40),
      silence: silence,
    );

class _StrictOffline implements NetworkPolicyService {
  @override
  bool get isStrictOfflineMode => true;

  @override
  bool isLocalNetwork(Uri uri) => true;

  @override
  NetworkPolicyResult evaluateConnection({
    required Uri uri,
    required ConnectionPurpose purpose,
    required String trigger,
    required String infoSent,
  }) =>
      const NetworkPolicyResult(allowed: false, reason: 'blocked');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDownAll(() => Directory(_fixtures).deleteSync(recursive: true));
  TestWidgetsFlutterBinding.ensureInitialized();
  // flutter_test replaces HttpClient with one that always answers 400.
  setUp(() => HttpOverrides.global = null);

  group('codes', () {
    final fingerprint = 'ab' * 32;
    String code({
      String url = 'https://192.168.1.20:8766',
      String? fp,
      String? key,
      String v = '1',
      String name = 'My PC',
    }) =>
        Uri(
          scheme: 'blorple',
          host: 'models',
          queryParameters: {
            'v': v,
            'url': url,
            'fp': fp ?? fingerprint,
            'key': key ?? _key,
            'name': name,
          },
        ).toString();

    test('reads the code of share-models', () {
      final link = PairedHostLink.tryParse(' ${code()}\n')!;
      expect('${link.baseUrl}', 'https://192.168.1.20:8766');
      expect(link.fingerprint, fingerprint);
      expect(link.key, _key);
      expect(link.name, 'My PC');
    });

    test('reads the code another phone shows for its server', () {
      final link =
          PairedHostLink.tryParse('http://192.168.1.4:8080/ui#key=secret-key')!;
      expect('${link.baseUrl}', 'http://192.168.1.4:8080');
      expect(link.key, 'secret-key');
      expect(link.fingerprint, isNull);
    });

    test('refuses everything else', () {
      for (final raw in [
        '',
        'hello',
        'https://example.com',
        'blorple://pair?v=1',
        code(v: '2'),
        code(url: 'https://example.com:8766'), // not on this network
        code(url: 'https://127.0.0.1:8766'), // this phone
        code(url: 'https://user:pass@192.168.1.20:8766'),
        code(url: 'https://192.168.1.20:8766/other'),
        code(url: 'http://192.168.1.20:8766'), // pinned but not encrypted
        code(url: 'file:///etc/hosts'),
        code(fp: 'abc'),
        code(key: 'short'),
        code(key: 'has space in it'),
        code() + 'x' * 2048,
      ]) {
        expect(PairedHostLink.tryParse(raw), isNull, reason: raw);
      }
    });

    test('cleans the name', () {
      expect(PairedHostLink.cleanName('  a\u202eb\u0000c\n '), 'abc');
      expect(PairedHostLink.cleanName('é' * 60).runes.length, 40);
    });
  });

  test('a computer survives saving, and old entries stay plain providers', () {
    final saved = RemoteProviderConfig.fromJson(
      jsonDecode(jsonEncode(_config(fingerprint: 'ab' * 32).toJson()))
          as Map<String, dynamic>,
    );
    expect(saved.paired, isTrue);
    expect(saved.certificateSha256, 'ab' * 32);
    expect(saved.fallbackModelId, 'phone-model');
    expect(saved.pairedModels, ['qwen3:8b', 'llava']);
    expect(saved.offers('anything'), isTrue);
    expect(saved.copyWith(fallbackModelId: () => null).fallbackModelId, isNull);
    expect(saved.copyWith(name: 'x').fallbackModelId, 'phone-model');

    final old = RemoteProviderConfig.fromJson(const {
      'id': 'a',
      'name': 'A',
      'baseUrl': 'https://api.example.com',
      'apiKey': 'k',
      'modelId': 'm',
    });
    expect(old.paired, isFalse);
    expect(old.offers('m'), isTrue);
    expect(old.offers('n'), isFalse);
    expect(old.toJson().containsKey('paired'), isFalse);
  });

  group('certificate', () {
    test('the right computer gets the key and answers', () async {
      String? authorization;
      final server = await _serve('a', (request) async {
        authorization = request.headers.value('authorization');
        request.response.write(_models);
        await request.response.close();
      });
      final service = PairedHostInferenceService(
        _config(
          baseUrl: 'https://127.0.0.1:${server.port}',
          fingerprint: _fingerprintOf('a'),
        ),
      );
      final models = await service.listModels();
      expect(models, hasLength(2));
      expect(authorization, 'Bearer $_key');
    });

    test('another computer at the same address gets nothing', () async {
      var requests = 0;
      final server = await _serve('b', (request) async {
        requests++;
        await request.response.close();
      });
      final service = PairedHostInferenceService(
        _config(
          baseUrl: 'https://127.0.0.1:${server.port}',
          fingerprint: _fingerprintOf('a'),
        ),
      );
      Object? error;
      try {
        await service.chatStream(_request).drain<void>();
      } catch (e) {
        error = e;
      }
      expect(error, isNotNull);
      // Falling back quietly would hide that someone else answers there.
      expect(error, isA<PairedHostIdentityError>());
      expect(requests, 0);
    });
  });

  group('a computer that stops answering', () {
    test('is noticed before the message is sent', () async {
      var chats = 0;
      final service = _service(
        MockClient((request) {
          if (request.method == 'POST') chats++;
          return Completer<http.Response>().future;
        }),
      );
      await expectLater(
        service.chatStream(_request).drain<void>(),
        throwsA(
          isA<PairedHostUnreachableError>()
              .having((e) => e.hostName, 'hostName', 'Desk'),
        ),
      );
      expect(chats, 0);
    });

    test('may be slow as long as it still answers the check', () async {
      final service = _service(
        MockClient.streaming((request, _) async {
          if (request.method == 'GET') {
            return http.StreamedResponse(
              Stream.value(utf8.encode(_models)),
              200,
            );
          }
          // Loading the model takes several silences.
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.StreamedResponse(
            Stream.value(utf8.encode('${_event('hello')}data: [DONE]\n\n')),
            200,
          );
        }),
      );
      final text = await service.chatStream(_request).map((t) => t.text).join();
      expect(text, 'hello');
    });

    test('is given up in the middle of a reply', () async {
      var alive = true;
      final body = StreamController<List<int>>();
      addTearDown(body.close);
      final service = _service(
        MockClient.streaming((request, _) async {
          if (request.method == 'GET') {
            if (!alive) throw const SocketException('gone');
            return http.StreamedResponse(
              Stream.value(utf8.encode(_models)),
              200,
            );
          }
          body.add(utf8.encode(_event('half')));
          return http.StreamedResponse(body.stream, 200);
        }),
      );
      final seen = <String>[];
      await expectLater(
        service.chatStream(_request).forEach((token) {
          seen.add(token.text);
          alive = false;
        }),
        throwsA(isA<PairedHostUnreachableError>()),
      );
      expect(seen.join(), 'half');
    });

    test('a refused key asks to pair again instead', () async {
      final service =
          _service(MockClient((_) async => http.Response('{}', 401)));
      await expectLater(
        service.chatStream(_request).drain<void>(),
        throwsA(
          isA<RemoteProviderError>()
              .having((e) => e.message, 'message', contains('Pair it again')),
        ),
      );
    });

    test('Strict Offline asks nobody and lets the phone take over', () async {
      final service = PairedHostInferenceService(
        _config(),
        network: NetworkGateway(
          client: MockClient((_) async => fail('must stay on the phone')),
          policy: _StrictOffline(),
        ),
      );
      await expectLater(
        service.chatStream(_request).drain<void>(),
        throwsA(
          isA<PairedHostUnreachableError>().having(
            (e) => e.message,
            'message',
            startsWith('Strict Offline Mode is on'),
          ),
        ),
      );
    });

    test('many checks make one log entry', () async {
      final policy = NetworkPolicyService();
      final service = PairedHostInferenceService(
        _config(baseUrl: 'http://192.168.1.99:11434'),
        network: NetworkGateway(
          client: MockClient((_) async => http.Response(_models, 200)),
        ),
      );
      // Another computer than in the tests above, so nothing is logged yet.
      for (var i = 0; i < 5; i++) {
        await service.listModels();
      }
      expect(
        policy.auditLog.where((e) => e.domain.contains('192.168.1.99')),
        hasLength(1),
      );
    });
  });

  group('search', () {
    test('only the neighbours in a private network', () {
      final all = PairedHostFinder.neighbours('192.168.1.7');
      expect(all, hasLength(253));
      expect(all, isNot(contains('192.168.1.7')));
      for (final address in [
        '8.8.8.8',
        '172.32.0.1',
        '169.254.1.1',
        '127.0.0.1',
        'fe80::1',
        'x',
      ]) {
        expect(PairedHostFinder.neighbours(address), isEmpty, reason: address);
      }
    });

    test('finds servers, stays within 64 at once and logs once', () async {
      final policy = NetworkPolicyService();
      int entries() => policy.auditLog
          .where((e) => e.purpose == ConnectionPurpose.hostDiscovery.name)
          .length;
      final before = entries();
      var open = 0;
      var most = 0;
      var tried = 0;
      var progress = 0.0;
      final finder = PairedHostFinder(
        isOpen: (address, port, _) async {
          tried++;
          open++;
          if (open > most) most = open;
          await Future<void>.delayed(Duration.zero);
          open--;
          return address == '10.0.0.9' && (port == 11434 || port == 8080);
        },
        identify: (address, port) async => port == 8080
            ? null // Some other web server.
            : FoundHost(
                baseUrl: Uri.parse('http://$address:$port'),
                name: 'Ollama',
              ),
      );
      final found = await finder
          .find('10.0.0.2', onProgress: (value) => progress = value)
          .toList();
      expect(found.single.baseUrl.host, '10.0.0.9');
      expect(tried, 253 * PairedHostFinder.ports.length);
      expect(most, lessThanOrEqualTo(64));
      expect(progress, 1);
      expect(entries() - before, 1);
    });

    test('stops when cancelled', () async {
      var tried = 0;
      late final PairedHostFinder finder;
      finder = PairedHostFinder(
        isOpen: (_, __, ___) async {
          if (++tried == 10) finder.cancel();
          await Future<void>.delayed(Duration.zero);
          return false;
        },
      );
      expect(await finder.find('10.0.0.2').toList(), isEmpty);
      expect(tried, lessThan(200));
    });

    test('tells a model server from something else', () async {
      Future<FoundHost?> ask(String body, {int status = 200}) async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        server.listen((request) async {
          expect(request.headers.value('authorization'), isNull);
          request.response
            ..statusCode = status
            ..write(body);
          await request.response.close();
        });
        final host =
            await PairedHostFinder.identifyHost('127.0.0.1', server.port);
        await server.close(force: true);
        return host;
      }

      expect((await ask(_models))!.needsKey, isFalse);
      expect((await ask('{"error":"key"}', status: 401))!.needsKey, isTrue);
      expect(await ask('<html>router</html>'), isNull);
      expect(await ask('{"hello":1}'), isNull);
      expect(await ask(_models, status: 404), isNull);
    });
  });

  group('photo of a code', () {
    List<int> photo({int turned = 0, bool code = true}) {
      final image = img.Image(width: 1400, height: 1800)
        ..clear(img.ColorRgb8(215, 210, 200));
      if (code) {
        final matrix = zx.Encoder.encode(
          'blorple://models?v=1&url=https://192.168.1.20:8766'
          '&fp=${'ab' * 32}&key=$_key&name=PC',
          zx.ErrorCorrectionLevel.m,
        ).matrix!;
        const scale = 9;
        for (var y = 0; y < matrix.height; y++) {
          for (var x = 0; x < matrix.width; x++) {
            if (matrix.get(x, y) != 1) continue;
            img.fillRect(
              image,
              x1: 350 + x * scale,
              y1: 600 + y * scale,
              x2: 350 + x * scale + scale - 1,
              y2: 600 + y * scale + scale - 1,
              color: img.ColorRgb8(30, 30, 40),
            );
          }
        }
      }
      return img.encodeJpg(
        turned == 0 ? image : img.copyRotate(image, angle: turned),
        quality: 80,
      );
    }

    test('is read, also when the phone was turned', () {
      for (final angle in [0, 90, 12]) {
        final text = readQrImage(Uint8List.fromList(photo(turned: angle)));
        expect(PairedHostLink.tryParse(text ?? ''), isNotNull,
            reason: '$angle degrees');
      }
    });

    test('without a code gives nothing', () {
      expect(
        readQrImage(Uint8List.fromList(photo(code: false))),
        isNull,
      );
      expect(readQrImage(Uint8List.fromList([1, 2, 3])), isNull);
    });
  });

  test('the note of a fallback reply survives, garbage does not', () {
    const note = ReplyFallback(computer: 'Desk', model: 'Qwen3 0.6B');
    final read = ReplyFallback.tryDecode(note.encode())!;
    expect((read.computer, read.model), ('Desk', 'Qwen3 0.6B'));
    for (final raw in [null, 3, '', '[]', '{"computer":1}']) {
      expect(ReplyFallback.tryDecode(raw), isNull);
    }
  });
}
