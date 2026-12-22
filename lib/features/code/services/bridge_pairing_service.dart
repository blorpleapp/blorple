import 'dart:async';

import 'package:flutter/services.dart';

import '../../../services/paired_host.dart';
import '../domain/code_models.dart';

class BridgePairingPayload {
  final String host;
  final int port;
  final String token;
  final ShellBackendType backend;
  final String name;

  const BridgePairingPayload({
    required this.host,
    required this.port,
    required this.token,
    required this.backend,
    required this.name,
  });

  static const Set<String> _loopbackHosts = {'127.0.0.1', 'localhost'};

  /// Bridge tokens are URL-safe and at least 128 bits (`blrp_` + 64 hex by
  /// default).
  static final RegExp _tokenPattern = RegExp(r'^[A-Za-z0-9._~-]{16,256}$');

  static BridgePairingPayload? tryParseUri(String rawUri) {
    final uri = Uri.tryParse(rawUri.trim());
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'blorple' ||
        uri.host.toLowerCase() != 'pair') {
      return null;
    }
    final token = (uri.queryParameters['token'] ?? '').trim();
    if (!_tokenPattern.hasMatch(token)) return null;
    // A pairing link can come from any web page or app, so it may only point
    // at a bridge on this phone. Anything else could send the user's commands
    // and files to someone else's server.
    final rawHost =
        (uri.queryParameters['host'] ?? '127.0.0.1').trim().toLowerCase();
    if (rawHost.isNotEmpty && !_loopbackHosts.contains(rawHost)) return null;
    const host = '127.0.0.1';
    final port = int.tryParse(uri.queryParameters['port'] ?? '') ?? 8765;
    if (port < 1024 || port > 65535) return null;
    final backend = ShellBackendType.fromWire(uri.queryParameters['backend']);
    final defaultName = switch (backend) {
      ShellBackendType.termux => 'Termux · This phone',
      ShellBackendType.avfLinux => 'Android Linux (AVF)',
      ShellBackendType.custom => 'Local Bridge',
    };
    var name = (uri.queryParameters['name'] ?? '')
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .trim();
    if (name.length > 40) name = name.substring(0, 40).trim();
    return BridgePairingPayload(
      host: host,
      port: port,
      token: token,
      backend: backend,
      name: name.isEmpty ? defaultName : name,
    );
  }
}

/// Bridges Android's `blorple://pair?...` and `blorple://models?...` deep links and narrow Termux package
/// helpers into Flutter via `pocketllm_lite/deeplink`.
class BridgePairingChannel {
  BridgePairingChannel({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('pocketllm_lite/deeplink') {
    _channel.setMethodCallHandler(_handleCall);
  }

  final MethodChannel _channel;
  final StreamController<BridgePairingPayload> _pairings =
      StreamController<BridgePairingPayload>.broadcast();

  Stream<BridgePairingPayload> get pairings => _pairings.stream;

  final StreamController<PairedHostLink> _computers =
      StreamController<PairedHostLink>.broadcast();

  /// Computers whose models a link offers.
  Stream<PairedHostLink> get computers => _computers.stream;

  Future<dynamic> _handleCall(MethodCall call) async {
    if (call.method == 'onUri' && call.arguments is String) {
      final parsed = BridgePairingPayload.tryParseUri(call.arguments as String);
      if (parsed != null) {
        _pairings.add(parsed);
      } else {
        _addComputer(call.arguments as String);
      }
    }
  }

  void _addComputer(String raw) {
    final link = PairedHostLink.tryParse(raw);
    if (link != null) _computers.add(link);
  }

  /// The pairing link that opened the app. A link to a computer comes through
  /// [computers] instead, so listen to that first.
  Future<BridgePairingPayload?> takeInitialPairing() async {
    try {
      final raw = await _channel.invokeMethod<String>('takeInitialUri');
      if (raw == null || raw.isEmpty) return null;
      final pairing = BridgePairingPayload.tryParseUri(raw);
      if (pairing == null) _addComputer(raw);
      return pairing;
    } catch (_) {
      return null;
    }
  }

  Future<bool> isTermuxInstalled() async {
    try {
      return await _channel.invokeMethod<bool>('isTermuxInstalled') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openTermux() async {
    try {
      return await _channel.invokeMethod<bool>('openTermux') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openTermuxBatterySettings() async {
    try {
      return await _channel.invokeMethod<bool>('openTermuxBatterySettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_pairings.close());
    unawaited(_computers.close());
  }
}
