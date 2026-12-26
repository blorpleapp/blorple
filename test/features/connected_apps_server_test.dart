import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/openai_server_service.dart';

class _Unused implements InferenceService {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// What the server does for an app the user connected.
void main() {
  late OpenAiServerService server;
  late ChatRequest received;

  setUp(() async {
    server = OpenAiServerService(
      pipeline: GenerationPipeline(
        resolveInference: (_) async => _Unused(),
      ),
      listModels: () async => const [
        ServedModel(
          id: 'm',
          name: 'My model',
          backend: InferenceBackend.remote,
          supportsVision: true,
          provider: 'Ollama',
          engine: 'remote',
          leavesDevice: true,
          selected: true,
        ),
      ],
      embed: (_, __) => throw const FormatException('Not available.'),
      isStrictOffline: () => false,
      reply: (request, cancel) async* {
        received = request;
        if (request.messages.single.content == 'fail') {
          throw http.ClientException('Connection closed');
        }
        yield const ChatToken(text: 'a thought', isThinking: true);
        yield const ChatToken(text: 'the answer');
      },
    );
    await server.startServer(
      OpenAiServerConfig(
        enabled: true,
        port: 0,
        apiKey: OpenAiServerService.generateApiKey(),
      ),
    );
  });

  tearDown(() => server.stopServer());

  Uri url(String path) =>
      Uri.parse('http://127.0.0.1:${server.boundPort}/v1/$path');

  Future<http.Response> chat(
    String key,
    Object content, {
    bool stream = true,
  }) =>
      http.post(
        url('chat/completions'),
        headers: {
          'Authorization': 'Bearer $key',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'm',
          'stream': stream,
          'reasoning_effort': 'none',
          'response_format': {'type': 'json_schema', 'json_schema': {}},
          'messages': [
            {'role': 'user', 'content': content},
          ],
        }),
      );

  test('each app has its own key, and only the newest one works', () async {
    Future<int> status(String key) async => (await http.get(
          url('models'),
          headers: {'Authorization': 'Bearer $key'},
        ))
            .statusCode;

    final one = server.issueAppKey('one');
    final two = server.issueAppKey('two');
    expect(await status(one), 200);
    expect(await status(two), 200);

    final newer = server.issueAppKey('one');
    expect(await status(one), 401);
    expect(await status(newer), 200);

    server.revokeAppKey('one');
    expect(await status(newer), 401);
    expect(await status(two), 200);
  });

  test('describes each model', () async {
    final response = await http.get(
      url('models'),
      headers: {'Authorization': 'Bearer ${server.issueAppKey('app')}'},
    );
    expect((jsonDecode(response.body)['data'] as List).single, {
      'id': 'm',
      'object': 'model',
      'owned_by': 'remote',
      'name': 'My model',
      'provider': 'Ollama',
      'engine': 'remote',
      'vision': true,
      'leaves_device': true,
      'selected': true,
    });
  });

  test('passes pictures and the format on, and answers without thoughts',
      () async {
    final response = await chat(server.issueAppKey('app'), [
      {'type': 'text', 'text': 'What is this?'},
      {
        'type': 'image_url',
        'image_url': {'url': 'data:image/jpeg;base64,QUJD'},
      },
    ]);
    expect(response.body, contains('the answer'));
    expect(response.body, isNot(contains('a thought')));
    expect(received.messages.single.content, 'What is this?');
    expect(received.messages.single.images, ['QUJD']);
    expect(received.responseFormat?['type'], 'json_schema');
    expect(received.enableThinking, isFalse);
  });

  test('never fetches a picture from an address', () async {
    final response = await chat(server.issueAppKey('app'), [
      {
        'type': 'image_url',
        'image_url': {'url': 'http://192.168.0.1/a.png'},
      },
    ]);
    expect(response.statusCode, 400);
  });

  test('says in plain words why the model did not answer', () async {
    final response = await chat(server.issueAppKey('app'), 'fail');
    expect(response.body, contains('Could not reach the model server'));
    expect(response.body, isNot(contains('ClientException')));
  });

  test('answers streamed requests only', () async {
    final response = await chat(server.issueAppKey('app'), 'hi', stream: false);
    expect(response.statusCode, 400);
  });
}
