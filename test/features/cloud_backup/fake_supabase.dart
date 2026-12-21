import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The parts of a Supabase project that the app uses, in memory. It follows
/// `assets/blorple_supabase.sql`: rising revisions, refused stale writes, and
/// rows that only their owner can reach.
class FakeSupabase {
  static final url = Uri.parse('https://abcdefghijklmnopqrst.supabase.co');
  static const key = 'sb_publishable_localtest_00000000';

  static const _partTables = {
    'blorple_push_chat': ('blorple_chats', 'blorple_messages', 'chat_id'),
    'blorple_push_code_session': (
      'blorple_code_sessions',
      'blorple_code_messages',
      'session_id'
    ),
    'blorple_push_document': (
      'blorple_documents',
      'blorple_document_chunks',
      'document_id'
    ),
  };

  final users = <String, ({String id, String password, bool confirmed})>{};
  final _access = <String, ({String email, DateTime expires})>{};
  final _refresh = <String, String>{};

  /// table → user/id → row
  final tables = <String, Map<String, Map<String, dynamic>>>{};
  final files = <String, Uint8List>{};
  final requests = <({String method, String path, String body})>[];

  bool autoconfirm = true;
  bool hasSchema = true;

  /// Return a response to break a request on purpose.
  http.Response? Function(http.Request request)? fault;

  int _rev = 0;
  int _token = 0;

  http.Client client() => MockClient(_handle);

  void expireAccess() => _access.updateAll(
        (_, value) => (email: value.email, expires: DateTime(2000)),
      );
  void revokeRefresh() => _refresh.clear();

  List<Map<String, dynamic>> rows(String table) =>
      tables[table]?.values.toList() ?? [];

  static http.Response _json(Object? body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  static http.Response _authError(int status, String code) =>
      _json({'code': status, 'error_code': code, 'msg': code}, status);

  http.Response _login(String email) {
    final access = 'access-${++_token}';
    final refresh = 'refresh-$_token';
    _access[access] = (
      email: email,
      expires: DateTime.now().add(const Duration(hours: 1)),
    );
    _refresh[refresh] = email;
    return _json({
      'access_token': access,
      'refresh_token': refresh,
      'expires_in': 3600,
      'user': {'id': users[email]!.id, 'email': email},
    });
  }

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path;
    final isFile = path.startsWith('/storage/v1/object/') &&
        request.method == 'POST' &&
        request.headers['content-type'] != 'application/json';
    final body = isFile ? '' : utf8.decode(request.bodyBytes);
    requests.add((method: request.method, path: path, body: body));
    if (fault?.call(request) case final broken?) return broken;
    if (request.headers['apikey'] != key) {
      return _json({'message': 'Invalid API key'}, 401);
    }
    if (path.startsWith('/auth/v1/')) {
      return _auth(path.substring(9), request, body);
    }
    // Postgres refuses these in text and JSON values.
    if (body.contains(r'\u0000') || body.contains(RegExp(r'\\ud[89a-f]'))) {
      return _json({'code': '22P05', 'message': 'unsupported Unicode'}, 400);
    }
    final bearer =
        (request.headers['Authorization'] ?? '').replaceFirst('Bearer ', '');
    final login = _access[bearer];
    if (path == '/rest/v1/rpc/blorple_schema_version') {
      return hasSchema
          ? _json(1)
          : _json({'code': 'PGRST202', 'message': 'no function'}, 404);
    }
    if (login == null || login.expires.isBefore(DateTime.now())) {
      return _json({'code': 'PGRST303', 'message': 'JWT expired'}, 401);
    }
    final user = users[login.email]!.id;
    if (path.startsWith('/rest/v1/rpc/')) {
      return _push(path.substring(13), jsonDecode(body) as Map, user);
    }
    if (path.startsWith('/rest/v1/')) {
      return _rest(path.substring(9), request, body, user);
    }
    return _storage(path.substring(19), request, body, user);
  }

  http.Response _auth(String path, http.Request request, String body) {
    if (path == 'settings') return _json({'mailer_autoconfirm': autoconfirm});
    if (path == 'logout') return http.Response('', 204);
    final data = jsonDecode(body) as Map<String, dynamic>;
    if (request.url.queryParameters['grant_type'] == 'refresh_token') {
      final email = _refresh.remove(data['refresh_token']);
      return email == null
          ? _authError(400, 'refresh_token_not_found')
          : _login(email);
    }
    final email = data['email'] as String;
    final password = data['password'] as String;
    if (path == 'signup') {
      if (password.length < 6) return _authError(422, 'weak_password');
      if (users.containsKey(email)) {
        return _authError(422, 'user_already_exists');
      }
      final id = '00000000-0000-4000-8000-00000000000${users.length}';
      users[email] = (id: id, password: password, confirmed: autoconfirm);
      return autoconfirm ? _login(email) : _json({'id': id});
    }
    final user = users[email];
    if (user == null || user.password != password) {
      return _authError(400, 'invalid_credentials');
    }
    return user.confirmed
        ? _login(email)
        : _authError(400, 'email_not_confirmed');
  }

  /// What the `blorple_stamp` trigger does. Null when the write is refused.
  int? _stamp(String table, Map<String, dynamic> row, String user) {
    final all = tables.putIfAbsent(table, () => {});
    final id = '$user/${row['id']}';
    final old = all[id];
    final base = row['base_rev'] as int;
    if (old != null && base != -1 && base != old['rev']) return null;
    all[id] = {
      ...jsonDecode(jsonEncode(row)) as Map<String, dynamic>,
      'user_id': user,
      'rev': ++_rev,
    };
    return _rev;
  }

  http.Response _push(String name, Map<dynamic, dynamic> args, String user) {
    final (table, child, parent) = _partTables[name]!;
    final row = Map<String, dynamic>.from(args['p_row'] as Map);
    final rev = _stamp(table, row, user);
    if (rev == null) return _json(null);
    final all = tables.putIfAbsent(child, () => {});
    for (final part in (args['p_parts'] as List).cast<Map>()) {
      all['$user/${row['id']}/${part['position']}'] = {
        ...part.cast<String, dynamic>(),
        'user_id': user,
        parent: row['id'],
      };
    }
    all.removeWhere(
      (_, part) =>
          part['user_id'] == user &&
          part[parent] == row['id'] &&
          (part['position'] as int) >= (args['p_count'] as int),
    );
    return _json(rev);
  }

  http.Response _rest(
    String table,
    http.Request request,
    String body,
    String user,
  ) {
    final query = request.url.queryParameters;
    final columns = (query['select'] ?? '').split(',');
    Map<String, dynamic> pick(Map<String, dynamic> row) =>
        {for (final column in columns) column: row[column]};
    if (request.method == 'POST') {
      final conflict = query['on_conflict']!.split(',').skip(1).toList();
      final out = <Map<String, dynamic>>[];
      for (final row
          in (jsonDecode(body) as List).cast<Map<String, dynamic>>()) {
        if (conflict.contains('position')) {
          tables.putIfAbsent(table,
              () => {})['$user/${conflict.map((c) => row[c]).join('/')}'] = {
            ...row,
            'user_id': user,
          };
        } else {
          final rev = _stamp(table, row, user);
          if (rev != null) out.add({'id': row['id'], 'rev': rev});
        }
      }
      return _json(out, 201);
    }
    bool matches(Map<String, dynamic> row) {
      for (final MapEntry(key: column, value: filter) in query.entries) {
        if (const {'select', 'order', 'limit', 'offset'}.contains(column)) {
          continue;
        }
        final dot = filter.indexOf('.');
        final value = filter.substring(dot + 1);
        final ok = switch (filter.substring(0, dot)) {
          'eq' => '${row[column]}' == value,
          'gt' => (row[column] as int) > int.parse(value),
          'is' => row[column] == (value == 'true'),
          'in' => value.contains(jsonEncode(row[column])),
          _ => throw StateError('Unknown filter $filter'),
        };
        if (!ok) return false;
      }
      return true;
    }

    final found = [
      for (final row in rows(table))
        if (row['user_id'] == user && matches(row)) row,
    ];
    if (query['order'] case final order?) {
      final column = order.split('.').first;
      found.sort(
        (a, b) => (a[column] as Comparable).compareTo(b[column] as Comparable),
      );
    }
    return _json([
      for (final row in found
          .skip(int.parse(query['offset'] ?? '0'))
          .take(int.parse(query['limit'] ?? '1000')))
        pick(row),
    ]);
  }

  http.Response _storage(
    String path,
    http.Request request,
    String body,
    String user,
  ) {
    if (request.method == 'DELETE') {
      for (final name in (jsonDecode(body) as Map)['prefixes'] as List) {
        files.remove(name);
      }
      return _json(const <Object>[]);
    }
    final name =
        path.replaceFirst('authenticated/', '').replaceFirst('blorple/', '');
    if (!name.startsWith('$user/')) {
      return _json({'message': 'new row violates row-level security'}, 403);
    }
    if (request.method == 'POST') {
      files[name] = request.bodyBytes;
      return _json({'Key': name});
    }
    final bytes = files[name];
    return bytes == null
        ? _json({'statusCode': '404', 'message': 'Object not found'}, 400)
        : http.Response.bytes(bytes, 200);
  }
}
