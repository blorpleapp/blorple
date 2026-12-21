import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'network_gateway.dart';
import 'network_policy_service.dart';

class McpOAuthException implements Exception {
  const McpOAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One signed-in MCP server: its tokens and what is needed to renew them.
class McpOAuthGrant {
  const McpOAuthGrant({
    required this.serverUrl,
    required this.accessToken,
    required this.clientId,
    required this.tokenEndpoint,
    required this.resource,
    this.clientSecret,
    this.refreshToken,
    this.expiresAt,
    this.revocationEndpoint,
  });

  final String serverUrl;
  final String accessToken;
  final String clientId;
  final String? clientSecret;
  final String tokenEndpoint;
  final String resource;
  final String? refreshToken;
  final DateTime? expiresAt;
  final String? revocationEndpoint;

  bool expired(DateTime now) =>
      expiresAt != null &&
      now.add(const Duration(minutes: 1)).isAfter(expiresAt!);

  Map<String, dynamic> toJson() => {
        'serverUrl': serverUrl,
        'accessToken': accessToken,
        'clientId': clientId,
        'clientSecret': clientSecret,
        'tokenEndpoint': tokenEndpoint,
        'resource': resource,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt?.toIso8601String(),
        'revocationEndpoint': revocationEndpoint,
      };

  static McpOAuthGrant? fromJson(Object? json) {
    if (json is! Map) return null;
    final serverUrl = json['serverUrl'];
    final accessToken = json['accessToken'];
    final clientId = json['clientId'];
    final tokenEndpoint = json['tokenEndpoint'];
    final resource = json['resource'];
    if (serverUrl is! String ||
        accessToken is! String ||
        clientId is! String ||
        tokenEndpoint is! String ||
        resource is! String) {
      return null;
    }
    return McpOAuthGrant(
      serverUrl: serverUrl,
      accessToken: accessToken,
      clientId: clientId,
      clientSecret: json['clientSecret'] as String?,
      tokenEndpoint: tokenEndpoint,
      resource: resource,
      refreshToken: json['refreshToken'] as String?,
      expiresAt: DateTime.tryParse('${json['expiresAt']}'),
      revocationEndpoint: json['revocationEndpoint'] as String?,
    );
  }
}

/// Signs in to MCP servers the way the MCP authorization spec describes: find
/// the sign-in server, register this app with it, send the user to its page in
/// the browser with PKCE, and catch the answer on a loopback address.
///
/// Grants have their own secure storage slot and are never backed up: a
/// refresh token works once, so two phones sharing one would sign each other
/// out.
class McpOAuthService {
  McpOAuthService({
    NetworkGateway? gateway,
    FlutterSecureStorage storage = const FlutterSecureStorage(),
    DateTime Function()? now,
  })  : _gateway = gateway ?? NetworkGateway(),
        _storage = storage,
        _now = now ?? DateTime.now;

  static const slotPrefix = 'mcp_oauth_v1_';
  static const _timeout = Duration(seconds: 25);

  final NetworkGateway _gateway;
  final FlutterSecureStorage _storage;
  final DateTime Function() _now;
  final Map<String, Future<String?>> _renewing = {};

  Future<McpOAuthGrant?> _read(String serverId) async {
    final raw = await _storage.read(key: '$slotPrefix$serverId');
    if (raw == null) return null;
    try {
      return McpOAuthGrant.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  Future<void> save(String serverId, McpOAuthGrant grant) => _storage.write(
        key: '$slotPrefix$serverId',
        value: jsonEncode(grant.toJson()),
      );

  /// A token that works for [serverUrl] now, renewed when needed. Null when
  /// the user has not signed in or has to sign in again. A grant is never sent
  /// to another address than the one it was given for.
  Future<String?> accessToken(String serverId, String serverUrl) async {
    final grant = await _read(serverId);
    if (grant == null || grant.serverUrl != serverUrl.trim()) return null;
    if (!grant.expired(_now())) return grant.accessToken;
    if (grant.refreshToken == null) return null;
    // Refresh tokens work once, so calls at the same time share one renewal.
    return _renewing[serverId] ??= _renew(serverId, grant).whenComplete(() {
      _renewing.remove(serverId);
    });
  }

  Future<String?> _renew(String serverId, McpOAuthGrant grant) async {
    final response = await _postForm(Uri.parse(grant.tokenEndpoint), {
      'grant_type': 'refresh_token',
      'refresh_token': grant.refreshToken!,
      'client_id': grant.clientId,
      if (grant.clientSecret != null) 'client_secret': grant.clientSecret!,
      'resource': grant.resource,
    });
    if (response.statusCode == 400 || response.statusCode == 401) {
      await _storage.delete(key: '$slotPrefix$serverId');
      return null;
    }
    final renewed = _grantFrom(response, grant);
    await save(serverId, renewed);
    return renewed.accessToken;
  }

  /// Forgets the sign-in and tells the server, when it offers that.
  Future<void> signOut(String serverId) async {
    final grant = await _read(serverId);
    await _storage.delete(key: '$slotPrefix$serverId');
    final revoke = grant?.revocationEndpoint;
    if (grant == null || revoke == null) return;
    try {
      await _postForm(Uri.parse(revoke), {
        'token': grant.refreshToken ?? grant.accessToken,
        'client_id': grant.clientId,
        if (grant.clientSecret != null) 'client_secret': grant.clientSecret!,
      });
    } catch (_) {
      // The local copy is gone either way.
    }
  }

  /// Runs the whole sign-in. [openBrowser] shows the page to the user and
  /// [waitForForeground] completes once the app is in front again: Android
  /// blocks its network calls before that. Completing [cancel] stops it.
  Future<McpOAuthGrant> signIn(
    String serverUrl, {
    required Future<void> Function(Uri page) openBrowser,
    Future<void> Function()? waitForForeground,
    Future<void>? cancel,
    Duration timeout = const Duration(minutes: 5),
  }) async {
    final target = Uri.parse(serverUrl.trim());
    final (resource, issuer, scope) = await _findIssuer(target);
    final server = await _metadata(issuer);
    final authorize = _endpoint(server, 'authorization_endpoint');
    final token = _endpoint(server, 'token_endpoint');
    if (authorize == null || token == null) {
      throw const McpOAuthException('This server does not offer sign-in.');
    }
    final methods = server['code_challenge_methods_supported'];
    if (methods is! List || !methods.contains('S256')) {
      throw const McpOAuthException(
        'This server does not support a secure sign-in.',
      );
    }

    final listener = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      final redirect = 'http://127.0.0.1:${listener.port}/callback';
      final client = await _register(server, redirect);
      final verifier = _random(48);
      final state = _random(24);
      final page = authorize.replace(
        queryParameters: {
          ...authorize.queryParameters,
          'response_type': 'code',
          'client_id': client.id,
          'redirect_uri': redirect,
          'code_challenge':
              base64UrlEncode(sha256.convert(ascii.encode(verifier)).bytes)
                  .replaceAll('=', ''),
          'code_challenge_method': 'S256',
          'state': state,
          'resource': resource,
          if (scope != null) 'scope': scope,
        },
      );
      final answer = _answer(listener, state, server);
      answer.ignore();
      await openBrowser(page);
      final code = await Future.any([
        answer,
        if (cancel != null)
          cancel.then<String>(
            (_) => throw const McpOAuthException('Sign-in cancelled.'),
          ),
      ]).timeout(
        timeout,
        onTimeout: () =>
            throw const McpOAuthException('Sign-in took too long. Try again.'),
      );
      await waitForForeground?.call();
      final response = await _postForm(token, {
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': redirect,
        'client_id': client.id,
        if (client.secret != null) 'client_secret': client.secret!,
        'code_verifier': verifier,
        'resource': resource,
      });
      return _grantFrom(
        response,
        McpOAuthGrant(
          serverUrl: serverUrl.trim(),
          accessToken: '',
          clientId: client.id,
          clientSecret: client.secret,
          tokenEndpoint: '$token',
          resource: resource,
          revocationEndpoint:
              _endpoint(server, 'revocation_endpoint')?.toString(),
        ),
      );
    } finally {
      await listener.close(force: true);
    }
  }

  /// The resource name to ask for, the server that signs people in, and the
  /// access it wants.
  Future<(String, Uri, String?)> _findIssuer(Uri target) async {
    // An unsigned call says where the description is.
    String? named;
    String? scope;
    final probe = await _send(
      () => _gateway.post(
        target,
        purpose: ConnectionPurpose.remoteInference,
        trigger: 'mcp_sign_in',
        infoSent: 'Looking up how to sign in',
        headers: const {
          'Accept': 'application/json, text/event-stream',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'jsonrpc': '2.0', 'id': 1, 'method': 'ping'}),
      ),
    );
    final challenge = probe.headers['www-authenticate'] ?? '';
    named = RegExp(r'resource_metadata="?([^",\s]+)').firstMatch(challenge)?[1];
    scope = RegExp(r'scope="([^"]+)"').firstMatch(challenge)?[1];

    final path = target.path == '/' ? '' : target.path;
    for (final candidate in [
      if (named != null) target.resolve(named),
      target.replace(
        path: '/.well-known/oauth-protected-resource$path',
        query: '',
      ),
      target.replace(path: '/.well-known/oauth-protected-resource', query: ''),
    ]) {
      final info = await _json(candidate);
      final servers = info?['authorization_servers'];
      if (info == null || servers is! List || servers.isEmpty) continue;
      final resource = info['resource'];
      if (resource is! String || !_covers(Uri.parse(resource), target)) {
        throw const McpOAuthException(
          'The sign-in details belong to another server.',
        );
      }
      final scopes = info['scopes_supported'];
      return (
        resource,
        _secure(Uri.parse('${servers.first}')),
        scope ??
            (scopes is List && scopes.isNotEmpty ? scopes.join(' ') : null),
      );
    }
    // Servers from before the 2025-06 spec sign people in themselves.
    return (
      '${target.replace(query: '')}'.replaceAll('?', ''),
      Uri.parse(target.origin),
      scope
    );
  }

  static bool _covers(Uri resource, Uri target) =>
      resource.origin == target.origin &&
      target.path.startsWith(
        resource.path.endsWith('/')
            ? resource.path.substring(0, resource.path.length - 1)
            : resource.path,
      );

  Future<Map<String, dynamic>> _metadata(Uri issuer) async {
    final path = issuer.path == '/' ? '' : issuer.path;
    for (final candidate in [
      issuer.replace(path: '/.well-known/oauth-authorization-server$path'),
      issuer.replace(path: '/.well-known/openid-configuration$path'),
      issuer.replace(path: '$path/.well-known/openid-configuration'),
    ]) {
      final info = await _json(candidate);
      if (info == null) continue;
      if (_trim('${info['issuer']}') != _trim('$issuer')) {
        throw const McpOAuthException(
          'The sign-in details belong to another server.',
        );
      }
      return info;
    }
    throw const McpOAuthException('This server does not offer sign-in.');
  }

  Future<({String id, String? secret})> _register(
    Map<String, dynamic> server,
    String redirect,
  ) async {
    final endpoint = _endpoint(server, 'registration_endpoint');
    if (endpoint == null) {
      throw const McpOAuthException(
        'This server does not let apps register. Use an access token instead.',
      );
    }
    // A phone app cannot keep a secret, so ask for none. Some servers insist on
    // giving one; PKCE still protects the sign-in.
    final methods = server['token_endpoint_auth_methods_supported'];
    final method = methods is List &&
            !methods.contains('none') &&
            methods.contains('client_secret_post')
        ? 'client_secret_post'
        : 'none';
    final response = await _send(
      () => _gateway.post(
        endpoint,
        purpose: ConnectionPurpose.remoteInference,
        trigger: 'mcp_sign_in',
        infoSent: 'App name and return address',
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'client_name': 'Blorple',
          'client_uri': 'https://www.blorple.app',
          'redirect_uris': [redirect],
          'grant_types': ['authorization_code', 'refresh_token'],
          'response_types': ['code'],
          'token_endpoint_auth_method': method,
        }),
      ),
    );
    final body = _decode(response);
    final id = body?['client_id'];
    if (response.statusCode >= 400 || id is! String) {
      throw McpOAuthException(
        _reason(body) ?? 'The server did not accept Blorple.',
      );
    }
    return (id: id, secret: body!['client_secret'] as String?);
  }

  Future<String> _answer(
    HttpServer listener,
    String state,
    Map<String, dynamic> server,
  ) async {
    await for (final request in listener) {
      final query = request.uri.queryParameters;
      final ours = request.uri.path == '/callback' && query['state'] == state;
      if (!ours) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        continue;
      }
      final issuer = query['iss'];
      final code = query['code'];
      final error = issuer != null && issuer != server['issuer']
          ? 'The answer came from another server.'
          : code == null || code.isEmpty
              ? query['error'] == 'access_denied'
                  ? 'Sign-in cancelled.'
                  : query['error_description'] ?? 'Sign-in failed.'
              : null;
      request.response
        ..headers.contentType = ContentType.html
        ..write(_page(error == null));
      await request.response.close();
      if (error != null) throw McpOAuthException(error);
      return code!;
    }
    throw const McpOAuthException('Sign-in cancelled.');
  }

  static String _page(bool ok) => '<!doctype html><html><head>'
      '<meta name="viewport" content="width=device-width, initial-scale=1">'
      '<title>Blorple</title>'
      '${ok ? '<meta http-equiv="refresh" content="0;url=blorple://oauth-return">' : ''}'
      '<style>body{font:17px system-ui;margin:20vh 24px;text-align:center}'
      'a{color:inherit}</style></head><body><h2>'
      '${ok ? 'Signed in' : 'Sign-in did not finish'}</h2>'
      '<p><a href="blorple://oauth-return">Back to Blorple</a></p>'
      '</body></html>';

  McpOAuthGrant _grantFrom(http.Response response, McpOAuthGrant base) {
    final body = _decode(response);
    final access = body?['access_token'];
    if (response.statusCode >= 400 || access is! String || access.isEmpty) {
      throw McpOAuthException(_reason(body) ?? 'Sign-in failed.');
    }
    final seconds = num.tryParse('${body!['expires_in']}');
    final refresh = body['refresh_token'];
    return McpOAuthGrant(
      serverUrl: base.serverUrl,
      accessToken: access,
      clientId: base.clientId,
      clientSecret: base.clientSecret,
      tokenEndpoint: base.tokenEndpoint,
      resource: base.resource,
      refreshToken: refresh is String ? refresh : base.refreshToken,
      expiresAt: seconds == null
          ? null
          : _now().toUtc().add(Duration(seconds: seconds.toInt())),
      revocationEndpoint: base.revocationEndpoint,
    );
  }

  Future<http.Response> _postForm(Uri uri, Map<String, String> fields) => _send(
        () => _gateway.post(
          _secure(uri),
          purpose: ConnectionPurpose.remoteInference,
          trigger: 'mcp_sign_in',
          infoSent: 'Sign-in tokens for this server',
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
          body: Uri(queryParameters: fields).query,
        ),
      );

  Future<Map<String, dynamic>?> _json(Uri uri) async {
    final response = await _send(
      () => _gateway.get(
        _secure(uri),
        purpose: ConnectionPurpose.remoteInference,
        trigger: 'mcp_sign_in',
        infoSent: 'Looking up how to sign in',
        headers: const {'Accept': 'application/json'},
      ),
    );
    return response.statusCode == 200 ? _decode(response) : null;
  }

  static Future<http.Response> _send(Future<http.Response> Function() call) =>
      call().timeout(_timeout);

  static Map<String, dynamic>? _decode(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      return body is Map ? Map<String, dynamic>.from(body) : null;
    } on FormatException {
      return null;
    }
  }

  static String? _reason(Map<String, dynamic>? body) {
    final text = body?['error_description'] ?? body?['error'];
    if (text is! String || text.isEmpty) return null;
    return text.length > 200 ? '${text.substring(0, 200)}…' : text;
  }

  static Uri? _endpoint(Map<String, dynamic> server, String name) {
    final value = server[name];
    return value is String ? _secure(Uri.parse(value)) : null;
  }

  /// Sign-in data only travels encrypted, except on the local network.
  static Uri _secure(Uri uri) {
    if (uri.scheme == 'https' ||
        (uri.scheme == 'http' && NetworkPolicyService().isLocalNetwork(uri))) {
      return uri;
    }
    throw const McpOAuthException('This server\'s sign-in is not encrypted.');
  }

  static String _trim(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;

  static String _random(int bytes) {
    final random = Random.secure();
    return base64UrlEncode(List.generate(bytes, (_) => random.nextInt(256)))
        .replaceAll('=', '');
  }
}
