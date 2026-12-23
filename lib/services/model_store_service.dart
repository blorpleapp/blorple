import 'dart:convert';

import '../features/model_browser/domain/model_store_model.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';

class ModelStoreService {
  ModelStoreService({NetworkGateway? network})
      : _network = network ?? NetworkGateway();

  final NetworkGateway _network;
  Object? lastOnDeviceCatalogError;

  static const _catalogRoot = 'https://vlqqczxwyaodtcdmdmlw.supabase.co';
  static const _catalogKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
      'eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZscXFjenh3eWFvZHRjZG1kbWx3Iiw'
      'icm9sZSI6ImFub24iLCJpYXQiOjE3NTE1MTg2MzIsImV4cCI6MjA2NzA5NDYzMn0.'
      'nBzqGuK9j6RZ6mOPWU2boAC_5H9XDs-fPpo5P3WZYbI';

  Map<String, String> get _headers => const {
        'apikey': _catalogKey,
        'Authorization': 'Bearer $_catalogKey',
      };

  Future<List<ModelStoreModel>> fetchCatalog() async {
    Object? modelCatalogError;
    final models = <ModelStoreModel>[];
    lastOnDeviceCatalogError = null;
    try {
      final response = await _network.get(
        Uri.parse(
          '$_catalogRoot/functions/v1/get-models?sdk_name=flutter&sdk_version=1.3.0',
        ),
        purpose: ConnectionPurpose.modelSearch,
        trigger: 'cactus_model_store_catalog',
        infoSent: 'SDK name and pinned runtime version; no user content',
        headers: _headers,
      );
      if (response.statusCode != 200) {
        throw StateError(
          'On-device model catalog returned HTTP ${response.statusCode}.',
        );
      }
      models.addAll(
        (jsonDecode(response.body) as List)
            .map((raw) => _model(Map<String, dynamic>.from(raw as Map))),
      );
    } catch (error) {
      modelCatalogError = error;
      lastOnDeviceCatalogError = error;
    }
    if (models.isEmpty) {
      throw StateError('Model catalog is unavailable: $modelCatalogError');
    }
    return models..sort((left, right) => left.sizeMb.compareTo(right.sizeMb));
  }

  ModelStoreModel _model(Map<String, dynamic> json) {
    final id = json['slug'] as String;
    final capabilities = <String>{'Text'};
    if (json['supports_tool_calling'] == true) capabilities.add('Tools');
    if (json['supports_vision'] == true) capabilities.add('Vision');
    if (id == 'qwen3-0.6-embed' || id == 'nomic2-embed-300m') {
      capabilities
        ..remove('Text')
        ..add('Embeddings');
    }
    final url = json['download_url'] as String;
    final legal = _upstreamLegal(id);
    return ModelStoreModel(
      id: id,
      name: json['name'] as String? ?? id,
      runtime: ModelStoreRuntime.onDevice,
      sizeMb: (json['size_mb'] as num).toInt(),
      downloadUrl: url,
      archiveFilename: Uri.parse(url).pathSegments.last,
      quantizationBits: (json['quantization'] as num?)?.toInt() ?? 8,
      capabilities: capabilities,
      source: 'Cactus Flutter 1.3 catalog',
      license: legal.$1,
      licenseUrl: legal.$2,
    );
  }

  (String?, String?) _upstreamLegal(String id) => switch (id) {
        'qwen3-0.6-embed' => (
            'Apache-2.0 (upstream weights)',
            'https://huggingface.co/Qwen/Qwen3-Embedding-0.6B',
          ),
        'nomic2-embed-300m' => (
            'Apache-2.0 (upstream weights)',
            'https://huggingface.co/nomic-ai/nomic-embed-text-v2-moe',
          ),
        _ => (null, null),
      };
}
