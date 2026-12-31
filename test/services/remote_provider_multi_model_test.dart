import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/services/inference_service.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';

void main() {
  const config = RemoteProviderConfig(
    id: 'gateway',
    name: 'Gateway',
    baseUrl: 'https://example.com/v1',
    modelId: 'model-a',
    supportsVision: true,
  );

  test('lists every model reported by one OpenAI-compatible provider', () {
    final models = remoteModelsForConfig(
      config,
      [
        LLMModel(
          id: RemoteProviderConfig.encodeSelection('gateway', 'model-a'),
          name: 'Gateway · model-a',
          backend: InferenceBackend.remote,
        ),
        LLMModel(
          id: RemoteProviderConfig.encodeSelection('gateway', 'model-b'),
          name: 'Gateway · model-b',
          backend: InferenceBackend.remote,
        ),
      ],
      leavesDevice: true,
    );

    expect(models.map((model) => model.id), [
      RemoteProviderConfig.encodeSelection('gateway', 'model-a'),
      RemoteProviderConfig.encodeSelection('gateway', 'model-b'),
    ]);
    expect(models.every((model) => model.providerLabel == 'Gateway'), isTrue);
    expect(models.every((model) => model.supportsVision), isTrue);
  });

  test('a saved selection limits the picker to chosen models plus default', () {
    const selectedConfig = RemoteProviderConfig(
      id: 'gateway',
      name: 'Gateway',
      baseUrl: 'https://example.com/v1',
      modelId: 'model-a',
      selectedModelIds: ['model-b'],
    );
    final report = [
      for (final id in ['model-a', 'model-b', 'model-c'])
        LLMModel(
          id: RemoteProviderConfig.encodeSelection('gateway', id),
          name: 'Gateway · $id',
          backend: InferenceBackend.remote,
        ),
    ];
    final models = remoteModelsForConfig(
      selectedConfig,
      report,
      leavesDevice: true,
    );
    expect(models.map((model) => model.id), [
      RemoteProviderConfig.encodeSelection('gateway', 'model-a'),
      RemoteProviderConfig.encodeSelection('gateway', 'model-b'),
    ]);
    expect(
      selectedConfig.includesReportedModel(
        RemoteProviderConfig.encodeSelection('gateway', 'model-c'),
      ),
      isFalse,
    );
  });

  test('selected model ids survive a storage round trip', () {
    const original = RemoteProviderConfig(
      id: 'gateway',
      name: 'Gateway',
      baseUrl: 'https://example.com/v1',
      modelId: 'model-a',
      selectedModelIds: ['model-a', 'model-b', 'model-b', '  '],
    );
    final restored = RemoteProviderConfig.fromJson(original.toJson());
    expect(restored.selectedModelIds, ['model-a', 'model-b']);
  });

  test('provider ids avoid colliding for duplicate or non-Latin names', () {
    expect(RemoteProviderRegistry.idFromName('My API'), 'my-api');
    expect(RemoteProviderRegistry.idFromName('内网'), 'provider');
    expect(
      RemoteProviderRegistry.uniqueId('my-api', ['my-api', 'my-api-2']),
      'my-api-3',
    );
    expect(RemoteProviderRegistry.uniqueId('my-api', ['other']), 'my-api');
  });
}
