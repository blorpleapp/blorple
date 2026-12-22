import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/network_gateway.dart';
import 'package:pocketllm_lite/services/openai_compatible_inference_service.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:pocketllm_lite/services/remote_usage.dart';

class _StreamingMockClient extends http.BaseClient {
  _StreamingMockClient(this._handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
      _handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _handler(request);
}

void main() {
  const streamedConfig = RemoteProviderConfig(
    id: 'openrouter',
    name: 'OpenRouter',
    baseUrl: 'http://127.0.0.1:1234',
    apiKey: 'test-key',
    modelId: 'model-a',
    streaming: true,
  );

  const nonStreamedConfig = RemoteProviderConfig(
    id: 'openrouter',
    name: 'OpenRouter',
    baseUrl: 'http://127.0.0.1:1234',
    apiKey: 'test-key',
    modelId: 'model-a',
    streaming: false,
  );

  test('records full streamed usage including cached, reasoning, and cost',
      () async {
    final recorded = <RemoteUsageRecord>[];
    final client = MockClient((request) async {
      return http.Response(
        'data: ${jsonEncode({
              'choices': [
                {
                  'delta': {'content': 'Hello'}
                }
              ]
            })}\n\n'
        'data: ${jsonEncode({
              'choices': const [],
              'usage': {
                'prompt_tokens': 120,
                'completion_tokens': 45,
                'prompt_tokens_details': {'cached_tokens': 30},
                'completion_tokens_details': {'reasoning_tokens': 15},
                'cost': 0.0025,
              }
            })}\n\n'
        'data: [DONE]\n\n',
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    });

    final service = OpenAiCompatibleInferenceService(
      streamedConfig,
      network: NetworkGateway(client: client),
      onUsageRecorded: recorded.add,
      clock: () => DateTime(2026, 12, 22),
    );

    final text = await service
        .chatStream(
          const ChatRequest(
            modelId: 'remote::openrouter::model-a',
            messages: [ChatRequestMessage(role: 'user', content: 'hi')],
          ),
        )
        .map((t) => t.text)
        .join();

    expect(text, 'Hello');
    expect(recorded, hasLength(1));
    expect(recorded.single.providerId, 'openrouter');
    expect(recorded.single.modelId, 'model-a');
    expect(recorded.single.usage?.promptTokens, 120);
    expect(recorded.single.usage?.completionTokens, 45);
    expect(recorded.single.usage?.cachedTokens, 30);
    expect(recorded.single.usage?.reasoningTokens, 15);
    expect(recorded.single.usage?.reportedCostUsd, closeTo(0.0025, 1e-9));
    expect((await service.getMetrics()).remoteUsage, recorded.single.usage);
  });

  test('records non-streamed usage accurately', () async {
    final recorded = <RemoteUsageRecord>[];
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': 'Non-streamed reply'}
            }
          ],
          'usage': {
            'prompt_tokens': 80,
            'completion_tokens': 20,
            'cost': 0.001,
          },
        }),
        200,
      );
    });

    final service = OpenAiCompatibleInferenceService(
      nonStreamedConfig,
      network: NetworkGateway(client: client),
      onUsageRecorded: recorded.add,
    );

    final text = await service
        .chatStream(
          const ChatRequest(
            modelId: 'remote::openrouter::model-a',
            messages: [ChatRequestMessage(role: 'user', content: 'hi')],
          ),
        )
        .map((t) => t.text)
        .join();

    expect(text, 'Non-streamed reply');
    expect(recorded, hasLength(1));
    expect(recorded.single.usage?.promptTokens, 80);
    expect(recorded.single.usage?.completionTokens, 20);
    expect(recorded.single.usage?.reportedCostUsd, closeTo(0.001, 1e-9));
  });

  test(
      'missing usage never puts character-estimated tokens into recorded totals',
      () async {
    final recorded = <RemoteUsageRecord>[];
    final client = MockClient((request) async {
      return http.Response(
        'data: ${jsonEncode({
              'choices': [
                {
                  'delta': {
                    'content': 'This is a long reply without a usage payload.'
                  }
                }
              ]
            })}\n\n'
        'data: [DONE]\n\n',
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    });

    final service = OpenAiCompatibleInferenceService(
      streamedConfig,
      network: NetworkGateway(client: client),
      onUsageRecorded: recorded.add,
    );

    await service
        .chatStream(
          const ChatRequest(
            modelId: 'remote::openrouter::model-a',
            messages: [ChatRequestMessage(role: 'user', content: 'hi')],
          ),
        )
        .drain<void>();

    expect(recorded, hasLength(1));
    expect(recorded.single.usage, isNull);
    final metrics = await service.getMetrics();
    expect(metrics.tokenCountsEstimated, isTrue);
    expect(metrics.remoteUsage, isNull);
  });

  test('cancelled stream without usage records as not reported', () async {
    final recorded = <RemoteUsageRecord>[];
    final controller = StreamController<List<int>>();
    final client = _StreamingMockClient((request) async {
      controller.add(
        utf8.encode(
          'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {'content': 'partial'}
                  }
                ]
              })}\n\n',
        ),
      );
      return http.StreamedResponse(controller.stream, 200);
    });

    final service = OpenAiCompatibleInferenceService(
      streamedConfig,
      network: NetworkGateway(client: client),
      onUsageRecorded: recorded.add,
    );

    final firstChunk = Completer<String>();
    final sub = service
        .chatStream(
      const ChatRequest(
        modelId: 'remote::openrouter::model-a',
        messages: [ChatRequestMessage(role: 'user', content: 'hi')],
      ),
    )
        .listen((token) {
      if (!firstChunk.isCompleted) firstChunk.complete(token.text);
    });

    expect(await firstChunk.future, 'partial');
    await sub.cancel();
    await controller.close();

    expect(recorded, hasLength(1));
    expect(recorded.single.usage, isNull);
  });

  test('failed stream without usage records as not reported', () async {
    final recorded = <RemoteUsageRecord>[];
    final client = _StreamingMockClient((request) async {
      final stream = Stream<List<int>>.fromIterable([
        utf8.encode(
          'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {'content': 'partial'}
                  }
                ]
              })}\n\n',
        ),
      ]).asyncExpand((chunk) async* {
        yield chunk;
        throw Exception('socket dropped');
      });
      return http.StreamedResponse(stream, 200);
    });

    final service = OpenAiCompatibleInferenceService(
      streamedConfig,
      network: NetworkGateway(client: client),
      onUsageRecorded: recorded.add,
    );

    await expectLater(
      service
          .chatStream(
            const ChatRequest(
              modelId: 'remote::openrouter::model-a',
              messages: [ChatRequestMessage(role: 'user', content: 'hi')],
            ),
          )
          .drain<void>(),
      throwsException,
    );

    expect(recorded, hasLength(1));
    expect(recorded.single.usage, isNull);
  });

  test('a refused request is not counted', () async {
    final recorded = <RemoteUsageRecord>[];
    for (final config in [streamedConfig, nonStreamedConfig]) {
      final service = OpenAiCompatibleInferenceService(
        config,
        network: NetworkGateway(
          client: MockClient((_) async => http.Response('no credit', 402)),
        ),
        onUsageRecorded: recorded.add,
      );
      await expectLater(
        service
            .chatStream(
              const ChatRequest(
                modelId: 'remote::openrouter::model-a',
                messages: [ChatRequestMessage(role: 'user', content: 'hi')],
              ),
            )
            .drain<void>(),
        throwsA(isA<RemoteProviderError>()),
      );
    }
    expect(recorded, isEmpty);
  });
}
