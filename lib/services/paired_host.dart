import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'inference_service.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';
import 'openai_compatible_inference_service.dart';

/// What a scanned or pasted code says about a computer.
///
/// Two codes are understood: the one `blorple-bridge share-models` prints
/// (`blorple://models?...`) and the one Blorple shows for its own server on
/// another phone (`http://address:port/ui#key=...`).
class PairedHostLink {
  const PairedHostLink({
    required this.baseUrl,
    required this.key,
    required this.name,
    this.fingerprint,
  });

  final Uri baseUrl;
  final String key;

  /// Empty when the code did not name the computer.
  final String name;

  /// SHA-256 of the certificate the computer must show.
  final String? fingerprint;

  static final _key = RegExp(r'^[A-Za-z0-9._~-]{8,256}$');
  static final _fingerprint = RegExp(r'^[0-9a-f]{64}$');

  static PairedHostLink? tryParse(String raw) {
    final text = raw.trim();
    if (text.isEmpty || text.length > 2048) return null;
    try {
      final uri = Uri.parse(text);
      if (uri.scheme == 'blorple' && uri.host == 'models') {
        final query = uri.queryParameters;
        if (query['v'] != '1') return null;
        return _checked(
          address: query['url'] ?? '',
          key: query['key'] ?? '',
          fingerprint: query['fp'],
          name: query['name'] ?? '',
        );
      }
      if (uri.path != '/ui' || !uri.fragment.startsWith('key=')) return null;
      return _checked(
        address: uri.removeFragment().replace(path: '').toString(),
        key: Uri.decodeQueryComponent(uri.fragment.substring(4)),
        name: '',
      );
    } on FormatException {
      return null;
    } on ArgumentError {
      return null; // A broken percent escape.
    }
  }

  static PairedHostLink? _checked({
    required String address,
    required String key,
    required String name,
    String? fingerprint,
  }) {
    final baseUrl = parseAddress(address);
    if (baseUrl == null || !_key.hasMatch(key)) return null;
    final print = fingerprint?.toLowerCase();
    if (print != null &&
        (!_fingerprint.hasMatch(print) || baseUrl.scheme != 'https')) {
      return null;
    }
    return PairedHostLink(
      baseUrl: baseUrl,
      key: key,
      fingerprint: print,
      name: cleanName(name),
    );
  }

  /// A code can come from any web page, so it may only name a computer on the
  /// local network, and never this phone.
  static Uri? parseAddress(String address) {
    final uri = Uri.tryParse(address);
    if (uri == null ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !const {'', '/', '/v1', '/v1/'}.contains(uri.path)) {
      return null;
    }
    final policy = NetworkPolicyService();
    if (policy.isLoopback(uri) || !policy.isLocalNetwork(uri)) return null;
    return uri.replace(path: '');
  }

  static String cleanName(String raw) {
    // Control characters and the ones that turn text around.
    final name = raw
        .replaceAll(
          RegExp('[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e'
              '\u2066-\u2069]'),
          '',
        )
        .trim();
    final runes = name.runes;
    return runes.length <= 40
        ? name
        : String.fromCharCodes(runes.take(40)).trim();
  }
}

/// The computer did not answer, or stopped in the middle of a reply.
class PairedHostUnreachableError extends InferenceException {
  PairedHostUnreachableError(this.hostName, [Object? cause])
      : super(
          '$hostName did not answer.\n\n'
          'Check that it is on, awake and on the same network.',
          cause,
        );

  /// Strict Offline Mode kept the request on this phone.
  PairedHostUnreachableError.offline(this.hostName, [Object? cause])
      : super(
          'Strict Offline Mode is on, so $hostName was not asked.\n\n'
          'Pick a model on this phone, or turn it off in '
          'Settings > Privacy & Network Centre.',
          cause,
        );

  final String hostName;
}

/// Another certificate than the one seen when pairing: someone else answered.
class PairedHostIdentityError extends InferenceException {
  const PairedHostIdentityError()
      : super("This computer's identity changed. Pair it again.");
}

String certificateFingerprint(X509Certificate certificate) =>
    sha256.convert(certificate.der).toString();

/// An HTTP client that talks only to the computer with this certificate.
///
/// The certificate is checked before anything is sent, so the key and the
/// messages never reach a computer that merely has the same address. No
/// authority is trusted instead: a valid certificate of another owner is still
/// the wrong computer.
http.Client pairedHostClient(String? certificateSha256) {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  if (certificateSha256 != null) {
    client
      ..findProxy = ((_) => 'DIRECT')
      ..connectionFactory = (uri, _, __) async {
        if (uri.scheme != 'https') throw const PairedHostIdentityError();
        final task = await SecureSocket.startConnect(
          uri.host,
          uri.port,
          context: SecurityContext(withTrustedRoots: false),
          onBadCertificate: (_) => true,
        );
        return ConnectionTask.fromSocket(
          task.socket.then((socket) {
            final certificate = socket.peerCertificate;
            if (certificate == null ||
                certificateFingerprint(certificate) != certificateSha256) {
              socket.destroy();
              throw const PairedHostIdentityError();
            }
            return socket;
          }),
          task.cancel,
        );
      };
  }
  return IOClient(client);
}

/// Chats with a paired computer and notices when it is gone.
///
/// A model server can be silent for minutes while it loads a model, so silence
/// alone says nothing. Each time it lasts [silence], the computer is asked for
/// its model list; only when that fails too is it given up.
class PairedHostInferenceService extends OpenAiCompatibleInferenceService {
  PairedHostInferenceService(
    super.config, {
    super.network,
    super.onUsageRecorded,
    super.clock,
    this.checkTimeout = const Duration(seconds: 4),
    this.silence = const Duration(seconds: 20),
    this.freshFor = const Duration(seconds: 30),
  });

  final Duration checkTimeout;
  final Duration silence;

  /// How long an answer counts as "it is there".
  final Duration freshFor;

  final Stopwatch _sinceAnswer = Stopwatch();

  Future<void> _check() async {
    await listModels().timeout(checkTimeout);
    _answered();
  }

  void _answered() => _sinceAnswer
    ..reset()
    ..start();

  @override
  Stream<ChatToken> chatStream(ChatRequest request) async* {
    StreamIterator<ChatToken>? tokens;
    try {
      if (!_sinceAnswer.isRunning || _sinceAnswer.elapsed > freshFor) {
        await _check();
      }
      tokens = StreamIterator(super.chatStream(request));
      while (true) {
        final next = tokens.moveNext().then<bool?>((more) => more);
        bool? more;
        while ((more = await next.timeout(silence, onTimeout: () => null)) ==
            null) {
          await _check();
        }
        if (more != true) break;
        _answered();
        yield tokens.current;
      }
    } catch (error, stack) {
      _sinceAnswer.stop();
      Error.throwWithStackTrace(explain(error), stack);
    } finally {
      // Not awaited: a dead connection would hold the reply back.
      if (tokens != null) unawaited(tokens.cancel());
    }
  }

  /// What [error] means for a paired computer.
  Object explain(Object error) => switch (error) {
        RemoteProviderError(statusCode: 401 || 403) => RemoteProviderError(
            '${config.name} no longer accepts this phone. Pair it again.',
            error,
            error.statusCode,
          ),
        RemoteProviderError(statusCode: 502 || 503 || 504) ||
        IOException() ||
        http.ClientException() ||
        TimeoutException() =>
          PairedHostUnreachableError(config.name, error),
        StrictOfflineError() =>
          PairedHostUnreachableError.offline(config.name, error),
        _ => error,
      };
}
