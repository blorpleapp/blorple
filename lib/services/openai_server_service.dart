import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'generation_pipeline.dart';
import 'inference_error_messages.dart';
import 'inference_service.dart';
import 'openai_server_web_ui.dart';

/// Configuration for the embedded OpenAI-compatible server.
///
/// Security model (see `SECURITY.md`):
/// * Every request needs the bearer key.
/// * By default the server binds loopback only (IPv4 and, when available,
///   IPv6) and accepts only loopback `Host` names, which defeats DNS
///   rebinding from a web page.
/// * Browsers are refused unless their exact `Origin` is allow-listed.
/// * LAN mode can be limited to listed devices. Loopback is always allowed.
/// * Under Strict Offline only this device may connect.
/// * There is no TLS. LAN mode is for a network you trust and exposes the
///   server (and your key in transit) to that network.
class OpenAiServerConfig {
  final bool enabled;
  final int port;
  final String? apiKey;
  final bool localhostOnly;
  final int maxConcurrentRequests;

  /// Exact browser origins (for example `http://localhost:5173`) that may call
  /// the API. Requests carrying any other `Origin` are rejected with 403.
  /// Non-browser clients send no `Origin` and are unaffected.
  final Set<String> allowedOrigins;

  /// Extra `Host` header names accepted in LAN mode (for example a LAN
  /// hostname). IP literals are accepted in LAN mode without listing.
  final Set<String> allowedHosts;

  /// Devices that may connect in LAN mode. Empty means any device on the
  /// network. This device is always allowed.
  final List<ClientRange> allowedClients;

  /// Longest silence allowed while generating (idle timeout for streaming,
  /// total time for non-streaming).
  final Duration requestTimeout;

  /// Longest time allowed to receive a request body.
  final Duration bodyTimeout;

  const OpenAiServerConfig({
    this.enabled = false,
    this.port = 8080,
    this.apiKey,
    this.localhostOnly = true,
    this.maxConcurrentRequests = 2,
    this.allowedOrigins = const {},
    this.allowedHosts = const {},
    this.allowedClients = const [],
    this.requestTimeout = const Duration(minutes: 5),
    this.bodyTimeout = const Duration(seconds: 30),
  });
}

/// Parses a user-entered, comma/space separated list of browser origins.
///
/// Only `scheme://host[:port]` origins are accepted, with no path, query or
/// wildcard, so an allow-list entry always means exactly one origin.
/// Throws [FormatException] naming the first invalid entry.
Set<String> parseAllowedOrigins(String input) {
  final origins = <String>{};
  for (final raw in input.split(RegExp(r'[,\s]+'))) {
    final entry = raw.trim();
    if (entry.isEmpty) continue;
    final uri = Uri.tryParse(entry);
    final valid = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        !entry.contains('*') &&
        uri.path.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        uri.userInfo.isEmpty;
    if (!valid) {
      throw FormatException('Not a valid origin: $entry');
    }
    origins.add(
      '${uri.scheme}://${uri.host.toLowerCase()}${uri.hasPort ? ':${uri.port}' : ''}',
    );
  }
  return origins;
}

/// One IP address or a range such as `192.168.1.0/24`.
class ClientRange {
  final List<int> _bytes;
  final int prefixLength;

  const ClientRange._(this._bytes, this.prefixLength);

  /// Throws [FormatException] when [entry] is not an address or a range.
  factory ClientRange.parse(String entry) {
    final parts = entry.split('/');
    final address = InternetAddress.tryParse(parts.first);
    if (address == null || parts.length > 2) {
      throw FormatException('Not a valid address: $entry');
    }
    final bytes = _addressBytes(address);
    final prefix =
        parts.length == 1 ? bytes.length * 8 : int.tryParse(parts.last);
    if (prefix == null || prefix < 0 || prefix > bytes.length * 8) {
      throw FormatException('Not a valid range: $entry');
    }
    return ClientRange._(bytes, prefix);
  }

  bool contains(InternetAddress address) {
    final other = _addressBytes(address);
    if (other.length != _bytes.length) return false;
    for (var bit = 0; bit < prefixLength; bit += 8) {
      final left = prefixLength - bit;
      final mask = left >= 8 ? 0xff : (0xff << (8 - left)) & 0xff;
      if ((_bytes[bit ~/ 8] ^ other[bit ~/ 8]) & mask != 0) return false;
    }
    return true;
  }

  /// `::ffff:a.b.c.d` is the IPv4 address a.b.c.d.
  static List<int> _addressBytes(InternetAddress address) {
    final raw = address.rawAddress;
    final isMapped = raw.length == 16 &&
        raw.take(10).every((byte) => byte == 0) &&
        raw[10] == 0xff &&
        raw[11] == 0xff;
    return isMapped ? raw.sublist(12) : raw;
  }
}

/// Parses a comma or space separated list of addresses and ranges. Throws
/// [FormatException] naming the first invalid entry.
List<ClientRange> parseAllowedClients(String input) => [
      for (final entry in input.split(RegExp(r'[,\s]+')))
        if (entry.isNotEmpty) ClientRange.parse(entry),
    ];

class _PayloadTooLarge implements Exception {
  const _PayloadTooLarge();
}

class _HttpFailure implements Exception {
  final int status;
  final String message;
  const _HttpFailure(this.status, this.message);
}

class OpenAiServerLog {
  final DateTime timestamp;
  final String clientIp;
  final String path;
  final int statusCode;

  /// Why the device was turned away before its request was read.
  final String? blockReason;

  const OpenAiServerLog(
    this.timestamp,
    this.clientIp,
    this.path,
    this.statusCode, {
    this.blockReason,
  });
}

/// A model with what a client needs to describe it to the user.
class ServedModel extends LLMModel {
  const ServedModel({
    required super.id,
    required super.name,
    required super.backend,
    super.supportsVision,
    required this.provider,
    required this.engine,
    required this.leavesDevice,
    this.selected = false,
  });

  final String provider;

  /// `local`, `remote`, `chatgpt_plan` or `agent`.
  final String engine;
  final bool leavesDevice;

  /// The model the chat uses.
  final bool selected;
}

/// Answers a request in place of the shared pipeline's defaults.
typedef ServerReply = Stream<ChatToken> Function(
  ChatRequest request,
  GenerationCancellationToken cancel,
);

class OpenAiServerService {
  static const _keyStorageName = 'openai_server_api_key_v1';
  static const _maxBodyBytes = 4 * 1024 * 1024;
  static const _loopbackHostNames = {'localhost', '127.0.0.1', '::1'};

  final GenerationPipeline _pipeline;
  final Future<List<LLMModel>> Function() _listModels;
  final Future<List<double>> Function(String text, String modelId) _embed;
  final ServerReply? _reply;
  final FlutterSecureStorage _secureStorage;
  final bool Function() _isStrictOffline;
  final List<HttpServer> _servers = [];
  OpenAiServerConfig _config = const OpenAiServerConfig();
  String? _activeApiKey;

  /// Keys of single apps, kept in memory only.
  final Map<String, String> _appKeys = {};
  final List<OpenAiServerLog> _logs = [];
  int _activeRequests = 0;
  final Map<String, List<DateTime>> _requestTimes = {};

  OpenAiServerService({
    required GenerationPipeline pipeline,
    required Future<List<LLMModel>> Function() listModels,
    required Future<List<double>> Function(String text, String modelId) embed,
    required bool Function() isStrictOffline,
    ServerReply? reply,
    FlutterSecureStorage? secureStorage,
  })  : _pipeline = pipeline,
        _isStrictOffline = isStrictOffline,
        _listModels = listModels,
        _embed = embed,
        _reply = reply,
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  bool get isRunning => _servers.isNotEmpty;
  OpenAiServerConfig get config => _config;
  String? get activeApiKey => _activeApiKey;
  List<OpenAiServerLog> get logs => List.unmodifiable(_logs);
  int? get boundPort => _servers.isEmpty ? null : _servers.first.port;

  /// A new key for [app]; the one it had stops working.
  String issueAppKey(String app) => _appKeys[app] = generateApiKey();

  void revokeAppKey(String app) => _appKeys.remove(app);

  /// True when the loopback IPv6 listener (`[::1]`) is also running, so
  /// clients that resolve `localhost` to `::1` can connect.
  bool get listensOnIpv6 => _servers.any(
        (server) => server.address.type == InternetAddressType.IPv6,
      );

  Future<bool> startServer(OpenAiServerConfig config) async {
    await stopServer();
    if (config.port < 0 || config.port > 65535) {
      throw ArgumentError.value(config.port, 'port', 'must be 0 to 65535');
    }
    if (config.maxConcurrentRequests < 1) {
      throw ArgumentError.value(
        config.maxConcurrentRequests,
        'maxConcurrentRequests',
        'must be at least 1',
      );
    }
    _config = config;
    if (!config.enabled) return false;
    if (!config.localhostOnly && _isStrictOffline()) {
      throw StateError('Strict Offline Mode keeps the server on this device.');
    }
    if (config.apiKey?.trim().isNotEmpty == true) {
      _activeApiKey = config.apiKey!.trim();
    } else {
      _activeApiKey = await _secureStorage.read(key: _keyStorageName);
      if (_activeApiKey == null || _activeApiKey!.isEmpty) {
        _activeApiKey = generateApiKey();
        await _secureStorage.write(key: _keyStorageName, value: _activeApiKey);
      }
    }
    final primary = await HttpServer.bind(
      config.localhostOnly
          ? InternetAddress.loopbackIPv4
          : InternetAddress.anyIPv4,
      config.port,
    );
    _servers.add(primary);
    primary.listen(_handleRequest);
    if (config.localhostOnly) {
      // Best effort: `localhost` may resolve to ::1 first. IPv6 may be
      // unavailable on a device; that must not stop the IPv4 listener.
      try {
        final v6 = await HttpServer.bind(
          InternetAddress.loopbackIPv6,
          primary.port,
          v6Only: true,
        );
        _servers.add(v6);
        v6.listen(_handleRequest);
      } on SocketException {
        // IPv4 loopback only.
      }
    }
    return true;
  }

  Future<void> stopServer() async {
    final servers = List<HttpServer>.of(_servers);
    _servers.clear();
    for (final server in servers) {
      await server.close(force: true);
    }
  }

  /// Null when a device at [address] may connect, otherwise the reason it may
  /// not. Checked per request, so Strict Offline applies to a running server.
  @visibleForTesting
  String? clientBlockReason(InternetAddress? address) {
    if (address != null && address.isLoopback) return null;
    if (_isStrictOffline()) return 'Strict Offline Mode is on';
    final allowed = _config.allowedClients;
    if (allowed.isEmpty) return null;
    if (address != null && allowed.any((range) => range.contains(address))) {
      return null;
    }
    return 'Device not allowed';
  }

  Future<void> _handleRequest(HttpRequest request) async {
    var status = HttpStatus.internalServerError;
    var acquiredSlot = false;
    String? blockReason;
    try {
      request.response.headers.contentType = ContentType.json;

      // 0. Only devices the owner allowed.
      blockReason = clientBlockReason(request.connectionInfo?.remoteAddress);
      if (blockReason != null) {
        status = HttpStatus.forbidden;
        await _json(request.response, status, {
          'error': {'message': blockReason, 'type': 'permission_error'}
        });
        return;
      }

      // 1. DNS-rebinding defence: the Host header must be one we expect.
      final hostHeader = request.headers.value(HttpHeaders.hostHeader);
      if (!_isAllowedHost(hostHeader)) {
        status = HttpStatus.forbidden;
        await _json(request.response, status, {
          'error': {'message': 'Host not allowed'}
        });
        return;
      }

      // 2. Cross-origin browser requests need an allow-listed origin.
      // Same-origin requests coming from this server's own `/ui` chat page
      // match the already-validated Host header and are allowed without
      // opening cross-origin access.
      final origin = request.headers.value('origin');
      final isSameOrigin = origin != null &&
          hostHeader != null &&
          origin.toLowerCase() == 'http://${hostHeader.trim().toLowerCase()}';
      final originAllowed =
          origin != null && _config.allowedOrigins.contains(origin);
      if (origin != null && !originAllowed && !isSameOrigin) {
        status = HttpStatus.forbidden;
        await _json(request.response, status, {
          'error': {'message': 'Origin not allowed'}
        });
        return;
      }
      if (originAllowed) {
        final headers = request.response.headers;
        headers.set('Access-Control-Allow-Origin', origin);
        headers.set('Vary', 'Origin');
      }
      if (request.method == 'OPTIONS') {
        if (!originAllowed) {
          status = HttpStatus.forbidden;
          await _json(request.response, status, {
            'error': {'message': 'Origin not allowed'}
          });
          return;
        }
        final headers = request.response.headers;
        headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
        headers.set(
            'Access-Control-Allow-Headers', 'authorization, content-type');
        headers.set('Access-Control-Max-Age', '600');
        status = HttpStatus.noContent;
        request.response.statusCode = status;
        await request.response.close();
        return;
      }

      // 3. Rate limit every client, authenticated or not, so a key cannot be
      //    brute-forced at wire speed.
      final clientIp =
          request.connectionInfo?.remoteAddress.address ?? 'unknown';
      if (!_withinRateLimit(clientIp)) {
        status = HttpStatus.tooManyRequests;
        await _json(request.response, status, {
          'error': {'message': 'Rate limit exceeded. Try again shortly.'}
        });
        return;
      }

      // 3b. Built-in browser chat UI shell (`/ui` and `/` redirect).
      // Contains zero secrets or user data; every API call from the page still
      // requires the Bearer API key in step 4.
      if (request.method == 'GET' &&
          (request.uri.path == '/' || request.uri.path == '/ui')) {
        if (request.uri.path == '/') {
          status = HttpStatus.found;
          request.response.statusCode = status;
          request.response.headers.set(HttpHeaders.locationHeader, '/ui');
          await request.response.close();
          return;
        }
        status = HttpStatus.ok;
        request.response.statusCode = status;
        request.response.headers.contentType = ContentType.html;
        request.response.headers.set(
          'Content-Security-Policy',
          "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'",
        );
        request.response.headers.set('X-Frame-Options', 'DENY');
        request.response.headers.set('X-Content-Type-Options', 'nosniff');
        request.response.headers.set('Cache-Control', 'no-store');
        request.response.write(openAiServerWebUiHtml);
        await request.response.close();
        return;
      }

      // 4. Authenticate.
      if (!_isAuthorized(
          request.headers.value(HttpHeaders.authorizationHeader))) {
        status = HttpStatus.unauthorized;
        request.response.headers.set('WWW-Authenticate', 'Bearer');
        await _json(request.response, status, {
          'error': {'message': 'Unauthorized'}
        });
        return;
      }

      final needsGenerationSlot = request.method == 'POST' &&
          (request.uri.path == '/v1/chat/completions' ||
              request.uri.path == '/v1/embeddings');
      if (needsGenerationSlot &&
          _activeRequests >= _config.maxConcurrentRequests) {
        status = HttpStatus.tooManyRequests;
        await _json(request.response, status, {
          'error': {
            'message': 'Local runtime is busy. Retry after the active request.'
          }
        });
        return;
      }
      if (needsGenerationSlot) {
        _activeRequests++;
        acquiredSlot = true;
      }
      if (request.method == 'GET' && request.uri.path == '/v1/models') {
        final models = await _listModels();
        status = HttpStatus.ok;
        await _json(request.response, status, {
          'object': 'list',
          'data': [
            for (final model in models)
              {
                'id': model.id,
                'object': 'model',
                'owned_by': model.backend.name,
                if (model is ServedModel) ...{
                  'name': model.name,
                  'provider': model.provider,
                  'engine': model.engine,
                  'vision': model.supportsVision,
                  'leaves_device': model.leavesDevice,
                  'selected': model.selected,
                },
              },
          ],
        });
      } else if (request.method == 'POST' &&
          request.uri.path == '/v1/chat/completions') {
        status = await _chat(request);
      } else if (request.method == 'POST' &&
          request.uri.path == '/v1/embeddings') {
        status = await _embeddings(request);
      } else {
        status = HttpStatus.notFound;
        await _json(request.response, status, {
          'error': {'message': 'Endpoint not found'}
        });
      }
    } on _PayloadTooLarge {
      status = HttpStatus.requestEntityTooLarge;
      await _tryJson(request.response, status, 'Request too large');
    } on _HttpFailure catch (failure) {
      status = failure.status;
      await _tryJson(request.response, status, failure.message);
    } on FormatException catch (error) {
      status = HttpStatus.badRequest;
      await _tryJson(request.response, status, error.message);
    } on TypeError {
      status = HttpStatus.badRequest;
      await _tryJson(request.response, status, 'Malformed request body');
    } catch (error) {
      status = HttpStatus.internalServerError;
      await _tryJson(request.response, status, error.toString());
    } finally {
      if (acquiredSlot) _activeRequests--;
      _log(request, status, blockReason);
    }
  }

  /// The chat reply that is running or queued last.
  Future<void> _lastChat = Future.value();

  /// Runs [reply] after the replies before it. An on-device model answers one
  /// request at a time, and clients such as opencode send two at once.
  Future<T> _inTurn<T>(Future<T> Function() reply) async {
    final before = _lastChat;
    final done = Completer<void>();
    _lastChat = done.future;
    try {
      await before;
      return await reply();
    } finally {
      done.complete();
    }
  }

  Future<int> _chat(HttpRequest request) async {
    final body = await _body(request);
    final model = body['model'] as String?;
    final rawMessages = body['messages'] as List?;
    if (model == null || rawMessages == null || rawMessages.isEmpty) {
      throw const FormatException('model and messages are required');
    }
    final messages = rawMessages.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      final role = map['role'];
      if (role is! String ||
          !{'system', 'user', 'assistant', 'tool'}.contains(role)) {
        throw const FormatException('Each message requires a valid role.');
      }
      final (content, images) = _content(map['content']);
      return ChatRequestMessage(role: role, content: content, images: images);
    }).toList(growable: false);
    // `max_completion_tokens` is OpenAI's newer name for the same limit.
    final maxTokens =
        ((body['max_completion_tokens'] ?? body['max_tokens']) as num?)
                ?.toInt() ??
            512;
    final generation = ChatRequest(
      modelId: model,
      messages: messages,
      temperature: (body['temperature'] as num?)?.toDouble() ?? 0.7,
      topP: (body['top_p'] as num?)?.toDouble() ?? 0.9,
      maxTokens: maxTokens,
      enableThinking: body['reasoning_effort'] != 'none',
      responseFormat: switch (body['response_format']) {
        final Map format when format['type'] == 'json_schema' =>
          Map<String, dynamic>.from(format),
        _ => null,
      },
    );
    final created = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final id = 'chatcmpl-${DateTime.now().microsecondsSinceEpoch}';
    if (body['stream'] == true) {
      final cancellation = GenerationCancellationToken();
      unawaited(
        request.response.done.catchError((_) {
          cancellation.cancel();
        }),
      );
      request.response.headers.contentType =
          ContentType('text', 'event-stream', charset: 'utf-8');
      request.response.headers.set('Cache-Control', 'no-cache');
      // A comment line: the client sees an answer while it waits its turn.
      request.response.write(': ok\n\n');
      await request.response.flush();
      final streamOptions = body['stream_options'];
      var failed = false;
      InferenceMetrics? metrics;
      try {
        await _inTurn(() async {
          cancellation.throwIfCancelled();
          final source = _withIdleTimeout(
            _reply?.call(generation, cancellation) ??
                _pipeline.stream(
                  generation,
                  options: GenerationOptions(
                    cancellationToken: cancellation,
                    onMetrics: (value) => metrics = value,
                  ),
                ),
            _config.requestTimeout,
            onTimeout: cancellation.cancel,
          );
          await for (final token in source) {
            // Thoughts are not part of the answer a connected app asked for.
            if (_reply != null && token.isThinking) continue;
            request.response.write('data: ${jsonEncode({
                  'id': id,
                  'object': 'chat.completion.chunk',
                  'created': created,
                  'model': model,
                  'choices': [
                    {
                      'index': 0,
                      'delta': {'content': token.text},
                      'finish_reason': null
                    }
                  ],
                })}\n\n');
            await request.response.flush();
          }
        });
      } catch (error) {
        failed = true;
        // Headers are already sent, so report the failure in-band and still
        // terminate the stream instead of leaving the client hanging.
        if (!cancellation.isCancelled || error is TimeoutException) {
          request.response.write('data: ${jsonEncode({
                'error': {
                  // A connected app shows this to the user as it is.
                  'message': _reply == null
                      ? error.toString()
                      : friendlyInferenceError(error),
                  'type': error is TimeoutException
                      ? 'timeout'
                      : 'generation_error',
                },
              })}\n\n');
        }
      }
      if (!failed) {
        request.response.write('data: ${jsonEncode({
              'id': id,
              'object': 'chat.completion.chunk',
              'created': created,
              'model': model,
              'choices': [
                {
                  'index': 0,
                  'delta': {},
                  'finish_reason': _finishReason(metrics, maxTokens),
                }
              ],
            })}\n\n');
        final counted = metrics;
        if (counted != null &&
            streamOptions is Map &&
            streamOptions['include_usage'] == true) {
          request.response.write('data: ${jsonEncode({
                'id': id,
                'object': 'chat.completion.chunk',
                'created': created,
                'model': model,
                'choices': const [],
                'usage': _usage(counted),
              })}\n\n');
        }
      }
      request.response.write('data: [DONE]\n\n');
      await request.response.close();
      return failed ? HttpStatus.internalServerError : HttpStatus.ok;
    }
    if (_reply != null) {
      throw const FormatException('Set stream to true.');
    }
    final GenerationResult result;
    final cancellation = GenerationCancellationToken();
    try {
      result = await _inTurn(
        () => _pipeline
            .complete(
              generation,
              options: GenerationOptions(cancellationToken: cancellation),
            )
            .timeout(_config.requestTimeout),
      );
    } on TimeoutException {
      // The next request needs the model.
      cancellation.cancel();
      throw const _HttpFailure(
        HttpStatus.gatewayTimeout,
        'Generation timed out.',
      );
    }
    final metrics = result.metrics;
    await _json(request.response, HttpStatus.ok, {
      'id': id,
      'object': 'chat.completion',
      'created': created,
      'model': model,
      'choices': [
        {
          'index': 0,
          'message': {'role': 'assistant', 'content': result.text},
          'finish_reason': _finishReason(metrics, maxTokens),
        }
      ],
      'usage': _usage(metrics),
    });
    return HttpStatus.ok;
  }

  /// The text and pictures of a message: a string, or OpenAI's list of parts.
  /// Pictures must be sent along; an address is never fetched.
  static (String, List<String>?) _content(Object? content) {
    if (content is String) return (content, null);
    if (content is! List) {
      throw const FormatException('Each message requires content.');
    }
    final text = <String>[];
    final images = <String>[];
    for (final part in content) {
      switch (part) {
        case {'type': 'text', 'text': final String value}:
          text.add(value);
        case {'type': 'image_url', 'image_url': {'url': final String url}}
            when _imageData.hasMatch(url):
          images.add(url.substring(url.indexOf(',') + 1));
        default:
          throw const FormatException(
            'Content parts must be text or a base64 image_url.',
          );
      }
    }
    return (text.join('\n'), images.isEmpty ? null : images);
  }

  static final _imageData = RegExp(r'^data:image/[a-z]+;base64,');

  static Map<String, int> _usage(InferenceMetrics metrics) => {
        'prompt_tokens': metrics.promptTokens,
        'completion_tokens': metrics.completionTokens,
        'total_tokens': metrics.promptTokens + metrics.completionTokens,
      };

  /// "length" only when the runtime measured, not estimated, that the reply
  /// used all the tokens it was allowed.
  static String _finishReason(InferenceMetrics? metrics, int maxTokens) =>
      metrics != null &&
              !metrics.tokenCountsEstimated &&
              maxTokens > 0 &&
              metrics.completionTokens >= maxTokens
          ? 'length'
          : 'stop';

  Future<int> _embeddings(HttpRequest request) async {
    final body = await _body(request);
    final model = body['model'] as String?;
    final input = body['input'];
    if (model == null || (input is! String && input is! List)) {
      throw const FormatException(
          'model and string or list input are required');
    }
    final texts = input is String ? [input] : input.cast<String>();
    final data = <Map<String, dynamic>>[];
    for (var index = 0; index < texts.length; index++) {
      data.add({
        'object': 'embedding',
        'index': index,
        'embedding': await _embed(texts[index], model),
      });
    }
    await _json(request.response, HttpStatus.ok, {
      'object': 'list',
      'model': model,
      'data': data,
    });
    return HttpStatus.ok;
  }

  Future<Map<String, dynamic>> _body(HttpRequest request) async {
    if (request.contentLength > _maxBodyBytes) throw const _PayloadTooLarge();
    final bytes = BytesBuilder(copy: false);
    final done = Completer<void>();
    final subscription = request.listen(
      (chunk) {
        if (done.isCompleted) return;
        bytes.add(chunk);
        if (bytes.length > _maxBodyBytes) {
          done.completeError(const _PayloadTooLarge());
        }
      },
      onDone: () {
        if (!done.isCompleted) done.complete();
      },
      onError: (Object error) {
        if (!done.isCompleted) done.completeError(error);
      },
      cancelOnError: true,
    );
    // A timer rather than Stream.timeout: cancelling an HttpRequest body
    // subscription destroys the connection, and the 408 could not be sent.
    final timer = Timer(_config.bodyTimeout, () {
      if (!done.isCompleted) {
        done.completeError(const _HttpFailure(
          HttpStatus.requestTimeout,
          'Timed out waiting for the request body.',
        ));
      }
    });
    try {
      await done.future;
    } catch (_) {
      subscription.pause();
      rethrow;
    } finally {
      timer.cancel();
    }
    return Map<String, dynamic>.from(
      jsonDecode(utf8.decode(bytes.takeBytes())) as Map,
    );
  }

  /// Re-emits [source] but fails with a [TimeoutException] when it stays
  /// silent for [limit]. Unlike `Stream.timeout`, it never waits for the
  /// source to acknowledge cancellation: a runtime stuck inside a native call
  /// cannot be cancelled, and the client must still get an answer.
  Stream<ChatToken> _withIdleTimeout(
    Stream<ChatToken> source,
    Duration limit, {
    required void Function() onTimeout,
  }) {
    final controller = StreamController<ChatToken>();
    Timer? idle;
    StreamSubscription<ChatToken>? subscription;

    void arm() {
      idle?.cancel();
      idle = Timer(limit, () {
        if (controller.isClosed) return;
        onTimeout();
        controller.addError(
          TimeoutException('Generation produced no output in time.'),
        );
        unawaited(controller.close());
        // Do not await: a stuck generator may never finish cancelling.
        unawaited(subscription?.cancel());
      });
    }

    controller.onListen = () {
      arm();
      subscription = source.listen(
        (token) {
          arm();
          if (!controller.isClosed) controller.add(token);
        },
        onError: (Object error, StackTrace stack) {
          if (!controller.isClosed) controller.addError(error, stack);
        },
        onDone: () {
          idle?.cancel();
          if (!controller.isClosed) unawaited(controller.close());
        },
      );
    };
    controller.onCancel = () {
      idle?.cancel();
      unawaited(subscription?.cancel());
    };
    return controller.stream;
  }

  /// Accepts loopback names always; in LAN mode also IP literals and any
  /// explicitly allow-listed names. Anything else (a rebinding attacker's own
  /// hostname) is refused even if it resolves to this device.
  bool _isAllowedHost(String? header) {
    if (header == null || header.trim().isEmpty) {
      // HTTP/1.0 clients may omit Host. They cannot be a browser rebinding
      // attack, and they still need the bearer key.
      return true;
    }
    var host = header.trim().toLowerCase();
    if (host.startsWith('[')) {
      final end = host.indexOf(']');
      if (end < 0) return false;
      host = host.substring(1, end);
    } else {
      final colon = host.lastIndexOf(':');
      // A single colon separates a port. More than one means a bare IPv6.
      if (colon >= 0 && host.indexOf(':') == colon) {
        host = host.substring(0, colon);
      }
    }
    if (_loopbackHostNames.contains(host) || host.endsWith('.localhost')) {
      return true;
    }
    if (_config.allowedHosts.map((h) => h.toLowerCase()).contains(host)) {
      return true;
    }
    if (!_config.localhostOnly && InternetAddress.tryParse(host) != null) {
      return true;
    }
    return false;
  }

  bool _isAuthorized(String? header) {
    if (header == null) return false;
    var known = false;
    for (final key in [_activeApiKey, ..._appKeys.values]) {
      if (key != null && _sameBytes('Bearer $key', header)) known = true;
    }
    return known;
  }

  /// Compares every byte so response timing does not reveal a key prefix.
  static bool _sameBytes(String wanted, String given) {
    final expected = utf8.encode(wanted);
    final actual = utf8.encode(given);
    var diff = expected.length ^ actual.length;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected[i] ^ (i < actual.length ? actual[i] : 0);
    }
    return diff == 0;
  }

  Future<void> _tryJson(
    HttpResponse response,
    int status,
    String message,
  ) async {
    try {
      await _json(response, status, {
        'error': {'message': message}
      });
    } on StateError {
      // Headers were already sent or the client closed the connection.
    } on HttpException {
      // The client went away before the error body was written.
    }
  }

  Future<void> _json(HttpResponse response, int status, Object body) async {
    response.statusCode = status;
    response.write(jsonEncode(body));
    await response.close();
  }

  void _log(HttpRequest request, int status, String? blockReason) {
    _logs.insert(
      0,
      OpenAiServerLog(
        DateTime.now(),
        request.connectionInfo?.remoteAddress.address ?? 'unknown',
        request.uri.path,
        status,
        blockReason: blockReason,
      ),
    );
    if (_logs.length > 100) _logs.removeLast();
  }

  static String generateApiKey() {
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    return 'pk-pllm-${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  bool _withinRateLimit(String clientIp) {
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(minutes: 1));
    // Drop idle clients so a scan from many addresses cannot grow the map.
    _requestTimes.removeWhere(
      (_, times) => times.isEmpty || times.last.isBefore(cutoff),
    );
    final times = _requestTimes.putIfAbsent(clientIp, () => []);
    times.removeWhere((time) => time.isBefore(cutoff));
    if (times.length >= 60) return false;
    times.add(now);
    return true;
  }
}
