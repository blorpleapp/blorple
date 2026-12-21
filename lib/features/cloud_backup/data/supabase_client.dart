import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../services/network_gateway.dart';
import '../../../services/network_policy_service.dart';
import 'cloud_connection.dart';
import 'cloud_error.dart';

/// Talks to the user's Supabase project: login, tables, functions and files.
/// Every request passes the app's network rules, so Strict Offline stops it.
class SupabaseClient {
  SupabaseClient({
    required this.connection,
    NetworkGateway? network,
    this.session,
    this.onSession,
  }) : _network = network ?? NetworkGateway();

  final CloudConnection connection;
  final NetworkGateway _network;

  CloudSession? session;

  /// Called with each renewed login. The old refresh token stops working, so
  /// the new one must be saved before it is used.
  final Future<void> Function(CloudSession session)? onSession;

  static const _timeout = Duration(seconds: 40);
  static const _fileTimeout = Duration(minutes: 4);
  static const bucket = 'blorple';
  static const maxFileBytes = 50 * 1024 * 1024;
  static const schemaVersion = 1;

  Future<CloudSession>? _refreshing;

  Uri _uri(String path, [Map<String, String>? query]) =>
      connection.url.replace(path: path, queryParameters: query);

  Future<http.Response> _raw(
    String method,
    Uri uri, {
    Map<String, String> headers = const {},
    List<int>? body,
    Duration timeout = _timeout,
    String trigger = 'cloud_backup',
    String infoSent = 'Your backup data, to your own Supabase project',
  }) async {
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers.addAll(headers);
    if (body != null) request.bodyBytes = body;
    try {
      return await _network
          .send(
            request,
            purpose: ConnectionPurpose.cloudBackup,
            trigger: trigger,
            infoSent: infoSent,
          )
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on NetworkPolicyError catch (error) {
      throw CloudError(CloudErrorKind.blocked, error.message);
    } on TimeoutException {
      throw const CloudError(CloudErrorKind.unreachable, 'Timed out');
    } on SocketException catch (error) {
      throw CloudError(CloudErrorKind.unreachable, error.osError?.message);
    } on HandshakeException {
      throw const CloudError(CloudErrorKind.unreachable, 'TLS failed');
    } on http.ClientException catch (error) {
      throw CloudError(CloudErrorKind.unreachable, error.message);
    }
  }

  static Map<String, dynamic> _errorBody(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic>) return body;
    } catch (_) {
      // Not JSON, for example a proxy page.
    }
    return const {};
  }

  /// Turns an HTTP failure into a [CloudError].
  static CloudError errorFor(http.Response response) {
    final body = _errorBody(response);
    final code = '${body['error_code'] ?? body['code'] ?? ''}';
    final text = '${body['msg'] ?? body['message'] ?? body['error'] ?? ''}';
    // Storage answers 400 and puts the real status in the body.
    final status = int.tryParse('${body['statusCode']}') ?? response.statusCode;
    final lower = text.toLowerCase();
    final detail = 'HTTP $status${code.isEmpty ? '' : ' $code'}'
        '${text.isEmpty ? '' : ' $text'}';
    final kind = switch (code) {
      'invalid_credentials' => CloudErrorKind.wrongPassword,
      'email_not_confirmed' => CloudErrorKind.emailNotConfirmed,
      'user_already_exists' || 'email_exists' => CloudErrorKind.emailTaken,
      'email_address_invalid' ||
      'email_address_not_authorized' ||
      'validation_failed' =>
        CloudErrorKind.emailInvalid,
      'weak_password' => CloudErrorKind.weakPassword,
      'signup_disabled' ||
      'email_provider_disabled' =>
        CloudErrorKind.signupsOff,
      'refresh_token_not_found' ||
      'refresh_token_already_used' ||
      'session_not_found' ||
      'session_expired' ||
      'user_not_found' ||
      'bad_jwt' ||
      'PGRST301' ||
      'PGRST303' =>
        CloudErrorKind.sessionExpired,
      'PGRST202' ||
      'PGRST204' ||
      'PGRST205' ||
      '42P01' ||
      '42883' ||
      '42501' =>
        CloudErrorKind.setupMissing,
      '25006' || '53100' => CloudErrorKind.storageFull,
      _ => null,
    };
    if (kind != null) return CloudError(kind, detail);
    if (lower.contains('invalid api key') || lower.contains('no api key')) {
      return CloudError(CloudErrorKind.invalidKey, detail);
    }
    if (lower.contains('"exp" claim') || lower.contains('jwt expired')) {
      return CloudError(CloudErrorKind.sessionExpired, detail);
    }
    if (lower.contains('bucket not found')) {
      return CloudError(CloudErrorKind.setupMissing, detail);
    }
    return CloudError(
      switch (status) {
        429 => CloudErrorKind.rateLimited,
        540 => CloudErrorKind.paused,
        413 => CloudErrorKind.tooLarge,
        402 || 507 => CloudErrorKind.storageFull,
        401 => CloudErrorKind.sessionExpired,
        _ => CloudErrorKind.server,
      },
      detail,
    );
  }

  static bool _ok(http.Response response) =>
      response.statusCode >= 200 && response.statusCode < 300;

  static Object? _json(http.Response response) => response.bodyBytes.isEmpty
      ? null
      : jsonDecode(utf8.decode(response.bodyBytes));

  Map<String, String> get _publicHeaders {
    // New-style keys are not tokens and are refused as a Bearer value.
    return {
      'apikey': connection.key,
      'Content-Type': 'application/json',
      if (!connection.key.startsWith('sb_'))
        'Authorization': 'Bearer ${connection.key}',
    };
  }

  // ── Setup checks ──────────────────────────────────────────────────────────

  /// Whether new accounts can log in without confirming their email. Also
  /// proves that the address and the key belong together.
  Future<bool> checkProject() async {
    final response = await _raw(
      'GET',
      _uri('/auth/v1/settings'),
      headers: _publicHeaders,
      infoSent: 'Your Supabase project key',
    );
    if (!_ok(response)) {
      final error = errorFor(response);
      throw error.kind == CloudErrorKind.sessionExpired
          ? CloudError(CloudErrorKind.invalidKey, error.detail)
          : error;
    }
    try {
      return (_json(response) as Map)['mailer_autoconfirm'] == true;
    } catch (_) {
      throw const CloudError(
          CloudErrorKind.invalidUrl, 'Not a Supabase address');
    }
  }

  /// Checks that the tables exist and fit this version of the app.
  Future<void> checkSchema() async {
    final response = await _raw(
      'POST',
      _uri('/rest/v1/rpc/blorple_schema_version'),
      headers: _publicHeaders,
      body: utf8.encode('{}'),
      infoSent: 'Your Supabase project key',
    );
    if (!_ok(response)) {
      final error = errorFor(response);
      throw response.statusCode == 404
          ? CloudError(CloudErrorKind.setupMissing, error.detail)
          : error;
    }
    final version = _json(response);
    if (version is! int || version < schemaVersion) {
      throw const CloudError(CloudErrorKind.setupMissing);
    }
    if (version > schemaVersion) {
      throw const CloudError(CloudErrorKind.updateNeeded);
    }
  }

  // ── Login ─────────────────────────────────────────────────────────────────

  Future<CloudSession> _auth(
    String path,
    Map<String, dynamic> body, [
    Map<String, String>? query,
  ]) async {
    final response = await _raw(
      'POST',
      _uri('/auth/v1/$path', query),
      headers: _publicHeaders,
      body: utf8.encode(jsonEncode(body)),
      infoSent: 'Your backup account login',
    );
    if (!_ok(response)) throw errorFor(response);
    final json = _json(response) as Map<String, dynamic>;
    if (json['access_token'] is! String) {
      throw const CloudError(CloudErrorKind.emailNotConfirmed);
    }
    final next = CloudSession.fromAuth(json);
    await onSession?.call(next);
    return session = next;
  }

  Future<CloudSession> signIn(String email, String password) => _auth(
        'token',
        {'email': email, 'password': password},
        {'grant_type': 'password'},
      );

  /// Throws [CloudErrorKind.emailNotConfirmed] when the project still asks for
  /// a confirmation email.
  Future<CloudSession> signUp(String email, String password) =>
      _auth('signup', {'email': email, 'password': password});

  Future<CloudSession> _refresh() => _refreshing ??= _auth(
        'token',
        {'refresh_token': session!.refreshToken},
        {'grant_type': 'refresh_token'},
      ).whenComplete(() => _refreshing = null);

  /// Ends this phone's login on the server. Best effort.
  Future<void> signOut() async {
    final current = session;
    session = null;
    if (current == null) return;
    try {
      await _raw(
        'POST',
        _uri('/auth/v1/logout', {'scope': 'local'}),
        headers: {
          ..._publicHeaders,
          'Authorization': 'Bearer ${current.accessToken}',
        },
        timeout: const Duration(seconds: 8),
      );
    } on CloudError {
      // Offline: the login is removed from this phone either way.
    }
  }

  Future<http.Response> _signed(
    String method,
    Uri uri, {
    Map<String, String> headers = const {},
    List<int>? body,
    Duration timeout = _timeout,
  }) async {
    if (session == null) throw const CloudError(CloudErrorKind.sessionExpired);
    if (session!.isStale) await _refresh();
    for (var attempt = 0;; attempt++) {
      final current = session;
      if (current == null) {
        throw const CloudError(CloudErrorKind.sessionExpired);
      }
      final response = await _raw(
        method,
        uri,
        headers: {
          'apikey': connection.key,
          'Authorization': 'Bearer ${current.accessToken}',
          'Content-Type': 'application/json',
          ...headers,
        },
        body: body,
        timeout: timeout,
      );
      if (_ok(response)) return response;
      final error = errorFor(response);
      if (error.kind != CloudErrorKind.sessionExpired || attempt > 0) {
        throw error;
      }
      if (identical(session, current)) await _refresh();
    }
  }

  // ── Tables ────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> select(
    String table,
    Map<String, String> query,
  ) async {
    final response = await _signed('GET', _uri('/rest/v1/$table', query));
    return (_json(response) as List).cast<Map<String, dynamic>>();
  }

  /// Writes rows and returns the `id` and `rev` of those that were accepted.
  /// A row missing from the answer was changed by another phone.
  Future<Map<String, int>> upsert(
    String table,
    List<Map<String, dynamic>> rows,
  ) async {
    final response = await _signed(
      'POST',
      _uri('/rest/v1/$table', {
        'on_conflict': 'user_id,id',
        'select': 'id,rev',
      }),
      headers: {
        'Prefer': 'resolution=merge-duplicates,return=representation',
      },
      body: utf8.encode(jsonEncode(rows)),
    );
    return {
      for (final row in (_json(response) as List).cast<Map<String, dynamic>>())
        row['id'] as String: (row['rev'] as num).toInt(),
    };
  }

  /// Adds the parts of an item that is not in the backup yet.
  Future<void> upsertParts(
    String table,
    String parentColumn,
    List<Map<String, dynamic>> rows,
  ) =>
      _signed(
        'POST',
        _uri('/rest/v1/$table', {
          'on_conflict': 'user_id,$parentColumn,position',
        }),
        headers: {
          'Prefer': 'resolution=merge-duplicates,return=minimal',
        },
        body: utf8.encode(jsonEncode(rows)),
      );

  Future<Object?> rpc(String name, Map<String, dynamic> args) async => _json(
        await _signed(
          'POST',
          _uri('/rest/v1/rpc/$name'),
          body: utf8.encode(jsonEncode(args)),
        ),
      );

  // ── Files ─────────────────────────────────────────────────────────────────

  String filePath(String sha) => '${session!.userId}/$sha';

  Future<void> uploadFile(String sha, Uint8List bytes, String mime) => _signed(
        'POST',
        _uri('/storage/v1/object/$bucket/${filePath(sha)}'),
        headers: {'Content-Type': mime, 'x-upsert': 'true'},
        body: bytes,
        timeout: _fileTimeout,
      );

  /// The file, or null when it is no longer in the bucket.
  Future<Uint8List?> downloadFile(String sha) async {
    try {
      final response = await _signed(
        'GET',
        _uri('/storage/v1/object/authenticated/$bucket/${filePath(sha)}'),
        timeout: _fileTimeout,
      );
      return response.bodyBytes;
    } on CloudError catch (error) {
      final detail = '${error.detail}'.toLowerCase();
      if (detail.contains('object not found') ||
          detail.contains('nosuchkey') ||
          detail.contains('http 404')) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> deleteFiles(List<String> shas) => _signed(
        'DELETE',
        _uri('/storage/v1/object/$bucket'),
        body: utf8.encode(jsonEncode({
          'prefixes': [for (final sha in shas) filePath(sha)],
        })),
      );

  void close() => _network.close();
}

/// Prepares a hosted project with a Supabase access token. The token is only
/// held for these calls and is never saved.
class SupabaseSetup {
  SupabaseSetup({NetworkGateway? network, Uri? api})
      : _network = network ?? NetworkGateway(),
        _api = api ?? Uri.parse('https://api.supabase.com');

  final NetworkGateway _network;
  final Uri _api;

  Future<Object?> _call(
    String method,
    String path,
    String token, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final client = SupabaseClient(
      connection: CloudConnection(url: _api, key: ''),
      network: _network,
    );
    final response = await client._raw(
      method,
      client._uri(path, query),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: body == null ? null : utf8.encode(jsonEncode(body)),
      timeout: const Duration(seconds: 90),
      trigger: 'cloud_backup_setup',
      infoSent: 'Your Supabase access token and the table setup',
    );
    if (SupabaseClient._ok(response)) return SupabaseClient._json(response);
    final error = SupabaseClient.errorFor(response);
    if (const {401, 403, 404}.contains(response.statusCode)) {
      throw CloudError(CloudErrorKind.setupToken, error.detail);
    }
    throw error;
  }

  /// Creates the tables, optionally turns off email confirmation, and returns
  /// the connection with the project's public key.
  Future<CloudConnection> run({
    required Uri url,
    required String accessToken,
    required String sql,
    required bool skipEmailConfirmation,
  }) async {
    final ref = CloudConnection.refOf(url);
    if (ref == null) throw const CloudError(CloudErrorKind.invalidUrl);
    final token = accessToken.trim();
    if (!RegExp(r'^sbp_[A-Za-z0-9_]{20,}$').hasMatch(token)) {
      throw const CloudError(CloudErrorKind.setupToken);
    }
    final keys = await _call(
      'GET',
      '/v1/projects/$ref/api-keys',
      token,
      query: {'reveal': 'true'},
    ) as List;
    String? pick(bool Function(Map<dynamic, dynamic> key) test) {
      for (final key in keys.whereType<Map>()) {
        if (test(key) && key['api_key'] is String) {
          return key['api_key'] as String;
        }
      }
      return null;
    }

    final key = pick((k) => k['type'] == 'publishable') ??
        pick((k) => k['name'] == 'anon');
    if (key == null) throw const CloudError(CloudErrorKind.invalidKey);
    await _call(
      'POST',
      '/v1/projects/$ref/database/query',
      token,
      body: {'query': sql},
    );
    if (skipEmailConfirmation) {
      await _call(
        'PATCH',
        '/v1/projects/$ref/config/auth',
        token,
        body: {'mailer_autoconfirm': true},
      );
    }
    return CloudConnection(url: url, key: CloudConnection.parseKey(key));
  }
}
