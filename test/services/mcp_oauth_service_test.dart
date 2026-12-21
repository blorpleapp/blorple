import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pocketllm_lite/services/mcp_oauth_service.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';

/// An MCP server that also signs people in.
class _Server {
  late final HttpServer http;
  final requests = <String>[];
  final forms = <Map<String, String>>[];
  String? challenge;
  bool registration = true;
  bool pkce = true;
  bool wrongIssuer = false;
  bool wrongResource = false;
  bool refuseRefresh = false;
  int issued = 0;

  String get origin => 'http://127.0.0.1:${http.port}';
  String get url => '$origin/mcp';

  Future<void> start() async {
    http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    http.listen(_handle);
  }

  Future<void> _handle(HttpRequest request) async {
    final body = await utf8.decodeStream(request);
    requests.add('${request.method} ${request.uri.path}');
    void reply(Object data, [int status = 200]) {
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(data));
    }

    switch (request.uri.path) {
      case '/mcp':
        request.response.headers.set(
          'www-authenticate',
          'Bearer resource_metadata="$origin/about", scope="read write"',
        );
        reply({'error': 'invalid_token'}, 401);
      case '/about':
        reply({
          'resource': wrongResource ? 'https://elsewhere.test/mcp' : url,
          'authorization_servers': ['$origin/auth'],
        });
      case '/.well-known/oauth-authorization-server/auth':
        reply({
          'issuer': wrongIssuer ? 'https://elsewhere.test' : '$origin/auth',
          'authorization_endpoint': '$origin/authorize?tenant=1',
          'token_endpoint': '$origin/token',
          if (registration) 'registration_endpoint': '$origin/register',
          'revocation_endpoint': '$origin/revoke',
          'code_challenge_methods_supported': pkce ? ['S256'] : ['plain'],
        });
      case '/register':
        reply({'client_id': 'app-1'}, 201);
      case '/token':
        final form = Uri.splitQueryString(body);
        forms.add(form);
        if (form['grant_type'] == 'refresh_token' && refuseRefresh) {
          reply({'error': 'invalid_grant'}, 400);
        } else if (form['grant_type'] == 'authorization_code' &&
            base64UrlEncode(
                  sha256.convert(ascii.encode(form['code_verifier']!)).bytes,
                ).replaceAll('=', '') !=
                challenge) {
          reply({'error': 'invalid_grant'}, 400);
        } else {
          issued++;
          reply({
            'access_token': 'access-$issued',
            'refresh_token': 'refresh-$issued',
            'expires_in': 3600,
          });
        }
      case '/revoke':
        forms.add(Uri.splitQueryString(body));
        reply({});
      default:
        reply({}, 404);
    }
    await request.response.close();
  }
}

void main() {
  late _Server server;
  late DateTime now;
  late McpOAuthService service;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    server = _Server();
    await server.start();
    now = DateTime.utc(2026, 12, 21);
    service = McpOAuthService(gateway: NetworkGateway(), now: () => now);
  });
  tearDown(() => server.http.close(force: true));

  /// Plays the browser: approves and follows the redirect.
  Future<void> approve(Uri page) async {
    final query = page.queryParameters;
    server.challenge = query['code_challenge'];
    expect(query['tenant'], '1');
    expect(query['scope'], 'read write');
    expect(query['resource'], server.url);
    final back = Uri.parse(query['redirect_uri']!);
    // A forged answer without our state is ignored.
    final forged = await http
        .get(back.replace(queryParameters: {'code': 'x', 'state': 'wrong'}));
    expect(forged.statusCode, 404);
    await http.get(
      back.replace(
        queryParameters: {'code': 'good', 'state': query['state']!},
      ),
    );
  }

  Matcher fails(String text) => throwsA(
        isA<McpOAuthException>()
            .having((e) => e.message, 'message', contains(text)),
      );

  test('signs in, renews once for calls at the same time, signs out', () async {
    final grant = await service.signIn(server.url, openBrowser: approve);
    await service.save('s', grant);
    expect(await service.accessToken('s', server.url), 'access-1');

    // Another address never gets the token.
    expect(await service.accessToken('s', '${server.origin}/other'), isNull);

    now = now.add(const Duration(hours: 1));
    final tokens = await Future.wait([
      service.accessToken('s', server.url),
      service.accessToken('s', server.url),
    ]);
    expect(tokens, ['access-2', 'access-2']);
    expect(server.forms.last['refresh_token'], 'refresh-1');
    expect(server.issued, 2);

    await service.signOut('s');
    expect(server.forms.last['token'], 'refresh-2');
    expect(await service.accessToken('s', server.url), isNull);
  });

  test('a refused renewal asks for a new sign-in', () async {
    await service.save(
        's', await service.signIn(server.url, openBrowser: approve));
    now = now.add(const Duration(hours: 2));
    server.refuseRefresh = true;
    expect(await service.accessToken('s', server.url), isNull);
    expect(await service.accessToken('s', server.url), isNull);
    expect(server.forms.length, 2);
  });

  test('refuses unsafe or impossible sign-ins', () async {
    Future<Object> run() => service.signIn(
          server.url,
          openBrowser: (_) async => fail('must not open a page'),
        );
    server.wrongResource = true;
    await expectLater(run(), fails('another server'));
    server
      ..wrongResource = false
      ..wrongIssuer = true;
    await expectLater(run(), fails('another server'));
    server
      ..wrongIssuer = false
      ..pkce = false;
    await expectLater(run(), fails('secure'));
    server
      ..pkce = true
      ..registration = false;
    await expectLater(run(), fails('access token'));
  });

  test('the user can say no or stop waiting', () async {
    await expectLater(
      service.signIn(
        server.url,
        openBrowser: (page) async {
          final back = Uri.parse(page.queryParameters['redirect_uri']!);
          await http.get(back.replace(queryParameters: {
            'error': 'access_denied',
            'state': page.queryParameters['state']!,
          }));
        },
      ),
      fails('cancelled'),
    );
    final stop = Completer<void>();
    final waiting = service.signIn(
      server.url,
      openBrowser: (_) async => stop.complete(),
      cancel: stop.future,
    );
    await expectLater(waiting, fails('cancelled'));
  });
}
