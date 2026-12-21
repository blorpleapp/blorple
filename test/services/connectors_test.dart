import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/services/app_secret_service.dart';
import 'package:pocketllm_lite/services/connector_presets.dart';
import 'package:pocketllm_lite/services/mcp_client_service.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';
import 'package:pocketllm_lite/services/tool_permission_store.dart';

class _Storage extends StorageService {
  final settings = <String, dynamic>{};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      settings[key] ?? defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async =>
      settings[key] = value;
}

const _server = McpToolServerConfig(
  id: 'notes',
  name: 'Notes',
  url: 'https://mcp.example.test/mcp',
);

void main() {
  final sent = <String>[];

  /// Answers every JSON-RPC call with [reply]; GET is the legacy transport.
  McpToolClient client(http.Response? Function(String method, Map body) reply) {
    sent.clear();
    return McpToolClient(
      config: _server,
      httpClient: MockClient((request) async {
        if (request.method == 'GET') {
          sent.add('GET');
          return http.Response('', 404);
        }
        final body = jsonDecode(request.body) as Map;
        final method = body['method'] as String;
        sent.add(method);
        return reply(method, body) ??
            http.Response(
              jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': {}}),
              200,
              headers: {'content-type': 'application/json'},
            );
      }),
    );
  }

  http.Response result(Map body, Object value) => http.Response(
        jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': value}),
        200,
        headers: {'content-type': 'application/json'},
      );

  test('a failed action is never repeated over the other transport', () async {
    final mcp = client((method, body) =>
        method == 'tools/call' ? http.Response('busy', 503) : null);
    await expectLater(
      mcp.callTool('create_issue', const {}),
      throwsA(isA<McpClientException>()),
    );
    expect(sent.where((m) => m == 'tools/call'), hasLength(1));
    expect(sent, isNot(contains('GET')));
  });

  test('a server that wants a sign-in says so at once', () async {
    final mcp = client((_, __) => http.Response('', 401));
    await expectLater(
      mcp.listTools(),
      throwsA(isA<McpClientException>()
          .having((e) => e.needsSignIn, 'needsSignIn', isTrue)),
    );
    expect(sent, ['initialize']);
  });

  test('reads every page of tools and which ones only read', () async {
    final mcp = client((method, body) {
      if (method != 'tools/list') return null;
      final second = (body['params'] as Map)['cursor'] == 'p2';
      return result(body, {
        'tools': [
          if (second)
            {'name': 'create'}
          else
            {
              'name': 'search',
              'annotations': {'readOnlyHint': true},
            },
        ],
        if (!second) 'nextCursor': 'p2',
      });
    });
    final tools = await mcp.listTools();
    expect(tools.map((t) => (t.toolName, t.readOnly)), [
      ('search', true),
      ('create', false),
    ]);
  });

  test('only reads skip the question, and only where the user said so',
      () async {
    final storage = _Storage();
    final registry =
        McpToolRegistry(storage: storage, secrets: AppSecretService());
    final tools = ToolCallingService();
    final store = ToolPermissionStore(storage);
    McpToolDescriptor tool(String name, {bool readOnly = false}) =>
        McpToolDescriptor(
          serverId: 'notes',
          serverName: 'Notes',
          toolName: name,
          description: '',
          inputSchema: const {'type': 'object', 'properties': {}},
          readOnly: readOnly,
        );
    ToolExecutionPolicy policy(String name) =>
        store.policyForTool(tools.getTool('mcp__notes__$name')!);

    final server = _server.copyWith(
      cachedTools: [tool('search', readOnly: true), tool('create')],
    );
    await registry.upsertServer(server, toolService: tools);
    expect(policy('search'), ToolExecutionPolicy.askBeforeRunning);

    await registry.upsertServer(
      server.copyWith(readsWithoutAsking: true),
      toolService: tools,
    );
    expect(registry.listServers().single.readsWithoutAsking, isTrue);
    expect(policy('search'), ToolExecutionPolicy.autoRun);
    expect(policy('create'), ToolExecutionPolicy.askBeforeRunning);

    // A choice made for one tool wins.
    await store.setPolicyFor(
      'mcp__notes__search',
      ToolExecutionPolicy.askBeforeRunning,
    );
    expect(policy('search'), ToolExecutionPolicy.askBeforeRunning);

    expect(registry.enabledToolIds(), hasLength(2));
    expect(registry.enabledToolIds(except: {'notes'}), isEmpty);
  });

  test('services are recognised by what is asked, not by a stray word', () {
    String? named(String text) => ConnectorPreset.namedIn(text)?.id;
    expect(named('What are my open Linear issues?'), 'linear');
    expect(named('Add this to Notion'), 'notion');
    expect(named('list the jira tickets in this sprint'), 'atlassian');
    expect(named('Check my GitHub.'), 'github');
    expect(named('Explain linear regression'), isNull);
    expect(named('It goes from linear to exponential growth'), isNull);
    expect(named('I had no notion of that'), isNull);
    expect(
      ConnectorPreset.all.map((p) => p.id).toSet().length,
      ConnectorPreset.all.length,
    );
    for (final preset in ConnectorPreset.all) {
      expect(McpToolServerConfig.validateUrl(preset.url), isNull);
      expect(preset.tokenPage != null, preset.auth == ConnectorAuth.token);
    }
  });

  test('an old saved window of 8192 was a guess, a typed one is kept', () {
    RemoteProviderConfig load(Map<String, dynamic> extra) =>
        RemoteProviderConfig.fromJson({
          'id': 'p',
          'name': 'P',
          'baseUrl': 'https://p.test',
          'modelId': 'm',
          ...extra,
        });
    expect(load({'contextLength': 8192}).contextLength, isNull);
    expect(load({}).contextLength, isNull);
    expect(load({'contextLength': 32000}).contextLength, 32000);
    final typed = load({'contextLength': 8192, 'contextLengthKnown': true});
    expect(load(typed.toJson()).contextLength, 8192);
    final unknown = load({});
    expect(load(unknown.toJson()).contextLength, isNull);
  });
}
