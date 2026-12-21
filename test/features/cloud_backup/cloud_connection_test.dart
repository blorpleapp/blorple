import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/features/cloud_backup/data/cloud_connection.dart';
import 'package:pocketllm_lite/features/cloud_backup/data/cloud_error.dart';
import 'package:pocketllm_lite/features/cloud_backup/data/cloud_item.dart';
import 'package:pocketllm_lite/features/cloud_backup/data/cloud_vault.dart';
import 'package:pocketllm_lite/features/cloud_backup/data/supabase_client.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/reply_run_log.dart';

const _ref = 'abcdefghijklmnopqrst';

String _jwt(String role) => [
      '{"alg":"HS256"}',
      '{"role":"$role"}',
      'signature',
    ].map((part) => base64Url.encode(utf8.encode(part))).join('.');

Matcher _fails(CloudErrorKind kind) =>
    throwsA(isA<CloudError>().having((e) => e.kind, 'kind', kind));

void main() {
  group('project address', () {
    test('takes whatever the user copied', () {
      for (final input in [
        _ref,
        ' $_ref.supabase.co ',
        'https://$_ref.supabase.co/',
        'https://$_ref.supabase.co/rest/v1/',
        'https://supabase.com/dashboard/project/$_ref/settings/api-keys',
      ]) {
        expect(
            '${CloudConnection.parseUrl(input)}', 'https://$_ref.supabase.co',
            reason: input);
      }
      expect('${CloudConnection.parseUrl('http://192.168.1.5:8000/x')}',
          'http://192.168.1.5:8000');
    });

    test('refuses what is not one', () {
      for (final input in [
        '',
        'hello',
        'https://supabase.com/dashboard',
        'https://user:pass@$_ref.supabase.co',
        'ftp://$_ref.supabase.co',
      ]) {
        expect(() => CloudConnection.parseUrl(input),
            _fails(CloudErrorKind.invalidUrl),
            reason: input);
      }
    });
  });

  test('only public keys are accepted', () {
    expect(CloudConnection.parseKey(' sb_publishable_abc12345 '),
        'sb_publishable_abc12345');
    expect(CloudConnection.parseKey(_jwt('anon')), _jwt('anon'));
    for (final key in ['sb_secret_abc12345', _jwt('service_role')]) {
      expect(() => CloudConnection.parseKey(key),
          _fails(CloudErrorKind.secretKey));
    }
    for (final key in ['', 'sbp_1234', 'a.b.c']) {
      expect(() => CloudConnection.parseKey(key),
          _fails(CloudErrorKind.invalidKey));
    }
  });

  test('server answers become plain reasons', () {
    CloudErrorKind kind(int status, Object body) =>
        SupabaseClient.errorFor(http.Response(jsonEncode(body), status)).kind;
    expect(kind(400, {'error_code': 'invalid_credentials'}),
        CloudErrorKind.wrongPassword);
    expect(kind(422, {'error_code': 'user_already_exists'}),
        CloudErrorKind.emailTaken);
    expect(kind(401, {'code': 'PGRST303'}), CloudErrorKind.sessionExpired);
    expect(kind(404, {'code': 'PGRST205'}), CloudErrorKind.setupMissing);
    expect(
        kind(401, {'message': 'Invalid API key'}), CloudErrorKind.invalidKey);
    expect(kind(400, {'message': '"exp" claim timestamp check failed'}),
        CloudErrorKind.sessionExpired);
    expect(kind(540, {}), CloudErrorKind.paused);
    expect(kind(429, {}), CloudErrorKind.rateLimited);
    expect(SupabaseClient.errorFor(http.Response('<html>', 502)).kind,
        CloudErrorKind.server);
  });

  test('automatic setup uses the token once and returns the public key',
      () async {
    final calls = <String>[];
    final network = NetworkGateway(
      client: MockClient((request) async {
        expect(request.url.host, 'api.supabase.com');
        expect(request.headers['Authorization'], 'Bearer sbp_${'a' * 40}');
        calls.add('${request.method} ${request.url.path} ${request.body}');
        return request.method == 'GET'
            ? http.Response(
                jsonEncode([
                  {'type': 'secret', 'name': 'x', 'api_key': 'sb_secret_x1234'},
                  {'type': 'legacy', 'name': 'anon', 'api_key': _jwt('anon')},
                  {
                    'type': 'publishable',
                    'name': 'default',
                    'api_key': 'sb_publishable_abc12345',
                  },
                ]),
                200)
            : http.Response('[]', 201);
      }),
    );
    final connection = await SupabaseSetup(network: network).run(
      url: CloudConnection.parseUrl(_ref),
      accessToken: 'sbp_${'a' * 40}',
      sql: 'select 1',
      skipEmailConfirmation: true,
    );
    expect(connection.key, 'sb_publishable_abc12345');
    expect(calls, [
      'GET /v1/projects/$_ref/api-keys ',
      'POST /v1/projects/$_ref/database/query {"query":"select 1"}',
      'PATCH /v1/projects/$_ref/config/auth {"mailer_autoconfirm":true}',
    ]);
  });

  test('a key opens only with its password, name and owner', () async {
    final vault = CloudVault.create('user-1');
    final wrapped = await vault.wrap('pass', iterations: 10);
    final opened = await CloudVault.unwrap(wrapped, 'pass', 'user-1');
    expect(opened.dataKey, vault.dataKey);
    await expectLater(CloudVault.unwrap(wrapped, 'Pass', 'user-1'),
        _fails(CloudErrorKind.vaultLocked));
    await expectLater(CloudVault.unwrap(wrapped, 'pass', 'user-2'),
        _fails(CloudErrorKind.vaultLocked));
    final sealed = await vault.encrypt('a', 'hemlig 🔑');
    expect(await opened.decrypt('a', sealed), 'hemlig 🔑');
    await expectLater(
        opened.decrypt('b', sealed), _fails(CloudErrorKind.vaultLocked));
  });

  test('text and numbers are made safe for Postgres', () {
    expect(cleanText('a\u0000b\ud800c 😀'), 'a\uFFFDb\uFFFDc 😀');
    expect(cloudJson({1: double.nan, 'd': DateTime.utc(2026)}),
        {'1': null, 'd': '2026-01-01T00:00:00.000Z'});
    expect(hashJson({'a': 1, 'b': 2}), hashJson({'b': 2, 'a': 1}));
  });

  test('errors lose their keys', () {
    for (final secret in [
      'sk-proj-abcdef123456',
      'Bearer abc.def',
      'sbp_0123456789abcdef',
      'hf_abcdefghijklmnop',
      _jwt('anon'),
    ]) {
      expect(redactSecrets('failed with $secret at host'),
          allOf(contains('host'), isNot(contains(secret))));
    }
  });
}
