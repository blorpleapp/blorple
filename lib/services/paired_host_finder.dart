import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'network_gateway.dart';
import 'network_policy_service.dart';
import 'paired_host.dart';

/// A model server found on the local network.
class FoundHost {
  const FoundHost({
    required this.baseUrl,
    required this.name,
    this.fingerprint,
    this.needsKey = false,
  });

  final Uri baseUrl;

  /// The program that answered, such as "Ollama".
  final String name;

  /// Set for a computer that runs `blorple-bridge share-models`.
  final String? fingerprint;
  final bool needsKey;
}

/// Tries to open a connection; false when nothing listens there.
typedef PortProbe = Future<bool> Function(
  String address,
  int port,
  Duration timeout,
);

/// Finds out what listens on an open port; null when it is no model server.
typedef HostIdentifier = Future<FoundHost?> Function(String address, int port);

/// Looks for model servers on the network the phone is on.
///
/// Ollama, LM Studio and the others do not announce themselves, so their usual
/// ports are tried on the up to 254 neighbours of the phone.
class PairedHostFinder {
  PairedHostFinder({
    NetworkPolicyService? policy,
    PortProbe? isOpen,
    HostIdentifier? identify,
  })  : _policy = policy ?? NetworkPolicyService(),
        _isOpen = isOpen ?? _connects,
        _identify = identify ?? identifyHost;

  static const sharePort = 8766;
  static const ports = <int, String>{
    sharePort: 'Blorple',
    11434: 'Ollama',
    1234: 'LM Studio',
    8080: 'llama.cpp',
    8000: 'vLLM',
    1337: 'Jan',
  };

  static const _parallel = 64;
  static const _connectTimeout = Duration(milliseconds: 350);

  final NetworkPolicyService _policy;
  final PortProbe _isOpen;
  final HostIdentifier _identify;
  bool _cancelled = false;

  void cancel() => _cancelled = true;

  /// The other addresses in the /24 of [address], or none when it is not a
  /// private one: strangers' computers are never searched.
  static List<String> neighbours(String address) {
    final ip = InternetAddress.tryParse(address);
    if (ip == null || ip.type != InternetAddressType.IPv4) return const [];
    final raw = ip.rawAddress;
    final private = raw[0] == 10 ||
        raw[0] == 172 && raw[1] >= 16 && raw[1] <= 31 ||
        raw[0] == 192 && raw[1] == 168;
    if (!private) return const [];
    return [
      for (var last = 1; last < 255; last++)
        if (last != raw[3]) '${raw[0]}.${raw[1]}.${raw[2]}.$last',
    ];
  }

  /// Emits each server as it is found. [onProgress] gets 0 to 1.
  Stream<FoundHost> find(
    String ownAddress, {
    void Function(double progress)? onProgress,
  }) {
    final results = StreamController<FoundHost>();
    results.onCancel = cancel;
    unawaited(() async {
      try {
        await _search(ownAddress, results, onProgress);
      } catch (error, stack) {
        if (!results.isClosed) results.addError(error, stack);
      } finally {
        await results.close();
      }
    }());
    return results.stream;
  }

  Future<void> _search(
    String ownAddress,
    StreamController<FoundHost> results,
    void Function(double progress)? onProgress,
  ) async {
    final addresses = neighbours(ownAddress);
    if (addresses.isEmpty) return;
    // One decision for the whole search, so the network log gets one entry
    // instead of 1500.
    final subnet = ownAddress.substring(0, ownAddress.lastIndexOf('.'));
    final allowed = _policy.evaluateConnection(
      uri: Uri(scheme: 'http', host: '$subnet.0'),
      purpose: ConnectionPurpose.hostDiscovery,
      trigger: 'find_computers',
      infoSent: 'Connection attempts to model server ports; no content',
    );
    if (!allowed.allowed) {
      throw NetworkPolicyError(allowed.reason ?? 'Network request blocked.');
    }

    final targets = [
      for (final port in ports.keys)
        for (final address in addresses) (address: address, port: port),
    ];
    var next = 0;
    var done = 0;
    Future<void> worker() async {
      while (!_cancelled && next < targets.length) {
        final target = targets[next++];
        if (await _isOpen(target.address, target.port, _connectTimeout) &&
            !_cancelled) {
          final host = await _identify(target.address, target.port);
          if (host != null && !_cancelled) results.add(host);
        }
        onProgress?.call(++done / targets.length);
      }
    }

    await Future.wait([for (var i = 0; i < _parallel; i++) worker()]);
  }

  static Future<bool> _connects(
    String address,
    int port,
    Duration timeout,
  ) async {
    try {
      final socket = await Socket.connect(address, port, timeout: timeout);
      socket.destroy();
      return true;
    } on IOException {
      return false;
    }
  }

  /// Asks for the model list without a key. Nothing about the user is sent.
  static Future<FoundHost?> identifyHost(String address, int port) async {
    final shared = port == sharePort;
    final baseUrl = Uri(
      scheme: shared ? 'https' : 'http',
      host: address,
      port: port,
    );
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 2)
      // Only reads who it is. Pairing compares that with the code.
      ..badCertificateCallback = (_, __, ___) => true;
    try {
      return await () async {
        final request = await client.getUrl(baseUrl.resolve('/v1/models'))
          ..followRedirects = false;
        final response = await request.close();
        final status = response.statusCode;
        if (status != 200 && status != 401) return null;
        final body = StringBuffer();
        await for (final part in response.transform(utf8.decoder)) {
          body.write(part);
          if (body.length > 4 << 20) return null;
        }
        final decoded = jsonDecode('$body');
        if (decoded is! Map) return null;
        final certificate = response.certificate;
        if (shared) {
          if (response.headers.value('server') != 'blorple-share' ||
              certificate == null) {
            return null;
          }
        } else if (status == 200 && decoded['data'] is! List) {
          return null;
        }
        return FoundHost(
          baseUrl: baseUrl,
          name: ports[port] ?? 'Model server',
          fingerprint: shared ? certificateFingerprint(certificate!) : null,
          needsKey: status == 401,
        );
      }()
          .timeout(const Duration(seconds: 3));
    } on Exception {
      return null; // Something else listens there.
    } finally {
      client.close(force: true);
    }
  }
}
