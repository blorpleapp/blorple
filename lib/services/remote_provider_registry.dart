import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class RemoteProviderConfig {
  final String id;
  final String name;
  final String baseUrl;
  final String apiKey;
  final String modelId;

  /// Models shown for this provider. Empty means every model the endpoint
  /// reports. When non-empty, [modelId] is still always available as the
  /// default model.
  final List<String> selectedModelIds;

  final Map<String, String> customHeaders;

  /// How many tokens the model reads at once. Null when neither the user nor
  /// the server said, so the app never shows a guess as a fact.
  final int? contextLength;
  final bool supportsVision;
  final bool supportsTools;
  final bool streaming;

  /// Optional user-entered USD price per million input tokens.
  final double? inputPricePerMillion;

  /// Optional user-entered USD price per million output tokens.
  final double? outputPricePerMillion;

  /// A computer the user paired. It offers all its models, not just
  /// [modelId], and a chat may fall back when it does not answer.
  final bool paired;

  /// SHA-256 of the only certificate this computer may show, as 64 hex digits.
  final String? certificateSha256;

  /// The on-device model that answers when the computer does not.
  final String? fallbackModelId;

  /// What the computer offered last, to list while it is off.
  final List<String> pairedModels;

  const RemoteProviderConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    this.apiKey = '',
    required this.modelId,
    this.selectedModelIds = const [],
    this.customHeaders = const {},
    this.contextLength,
    this.supportsVision = false,
    this.supportsTools = false,
    this.streaming = true,
    this.inputPricePerMillion,
    this.outputPricePerMillion,
    this.paired = false,
    this.certificateSha256,
    this.fallbackModelId,
    this.pairedModels = const [],
  });

  RemoteProviderConfig copyWith({
    String? name,
    String? baseUrl,
    bool? supportsVision,
    bool? supportsTools,
    String? Function()? fallbackModelId,
    List<String>? pairedModels,
    List<String>? selectedModelIds,
  }) =>
      RemoteProviderConfig(
        id: id,
        name: name ?? this.name,
        baseUrl: baseUrl ?? this.baseUrl,
        apiKey: apiKey,
        modelId: modelId,
        selectedModelIds: selectedModelIds ?? this.selectedModelIds,
        customHeaders: customHeaders,
        contextLength: contextLength,
        supportsVision: supportsVision ?? this.supportsVision,
        supportsTools: supportsTools ?? this.supportsTools,
        streaming: streaming,
        inputPricePerMillion: inputPricePerMillion,
        outputPricePerMillion: outputPricePerMillion,
        paired: paired,
        certificateSha256: certificateSha256,
        fallbackModelId:
            fallbackModelId == null ? this.fallbackModelId : fallbackModelId(),
        pairedModels: pairedModels ?? this.pairedModels,
      );

  /// Whether a chat can use [modelId] through this provider.
  bool offers(String modelId) => paired || modelId == this.modelId;

  /// Whether the endpoint's reported [selectionId] is visible in model pickers.
  bool includesReportedModel(String selectionId) {
    final decoded = decodeSelection(selectionId);
    if (decoded == null || decoded.providerId != id) return false;
    if (paired || selectedModelIds.isEmpty) return true;
    return decoded.modelId == modelId ||
        selectedModelIds.contains(decoded.modelId);
  }

  /// How much history to send when the real window is unknown. Kept small
  /// because a prompt that is too long fails.
  static const int unknownWindowBudget = 8192;

  String get selectionId => encodeSelection(id, modelId);

  static String encodeSelection(String providerId, String modelId) =>
      'remote::${Uri.encodeComponent(providerId)}::${Uri.encodeComponent(modelId)}';

  static ({String providerId, String modelId})? decodeSelection(String value) {
    final parts = value.split('::');
    if (parts.length != 3 || parts.first != 'remote') return null;
    return (
      providerId: Uri.decodeComponent(parts[1]),
      modelId: Uri.decodeComponent(parts[2]),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'baseUrl': baseUrl,
        'apiKey': apiKey,
        'modelId': modelId,
        if (selectedModelIds.isNotEmpty) 'selectedModelIds': selectedModelIds,
        'customHeaders': customHeaders,
        'contextLength': contextLength,
        'contextLengthKnown': contextLength != null,
        'supportsVision': supportsVision,
        'supportsTools': supportsTools,
        'streaming': streaming,
        if (inputPricePerMillion != null)
          'inputPricePerMillion': inputPricePerMillion,
        if (outputPricePerMillion != null)
          'outputPricePerMillion': outputPricePerMillion,
        if (paired) 'paired': true,
        if (certificateSha256 != null) 'certificateSha256': certificateSha256,
        if (fallbackModelId != null) 'fallbackModelId': fallbackModelId,
        if (pairedModels.isNotEmpty) 'pairedModels': pairedModels,
      };

  static double? _parseOptionalPrice(Object? raw) {
    if (raw is num && raw.isFinite && raw >= 0) return raw.toDouble();
    return null;
  }

  static List<String> _parseModelIds(Object? raw) {
    if (raw is! List) return const [];
    final seen = <String>{};
    return [
      for (final item in raw)
        if (item is String && item.trim().isNotEmpty && seen.add(item.trim()))
          item.trim(),
    ];
  }

  factory RemoteProviderConfig.fromJson(Map<String, dynamic> json) {
    return RemoteProviderConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      baseUrl: json['baseUrl'] as String,
      apiKey: json['apiKey'] as String? ?? '',
      modelId: json['modelId'] as String,
      selectedModelIds: _parseModelIds(json['selectedModelIds']),
      customHeaders: Map<String, String>.from(
        json['customHeaders'] as Map? ?? const {},
      ),
      // Before 1.0.69 every provider was saved with 8192, known or not.
      contextLength: json['contextLengthKnown'] == null &&
              json['contextLength'] == unknownWindowBudget
          ? null
          : json['contextLength'] as int?,
      supportsVision: json['supportsVision'] as bool? ?? false,
      supportsTools: json['supportsTools'] as bool? ?? false,
      streaming: json['streaming'] as bool? ?? true,
      inputPricePerMillion: _parseOptionalPrice(json['inputPricePerMillion']),
      outputPricePerMillion: _parseOptionalPrice(json['outputPricePerMillion']),
      paired: json['paired'] == true,
      certificateSha256: json['certificateSha256'] as String?,
      fallbackModelId: json['fallbackModelId'] as String?,
      pairedModels: [
        ...?(json['pairedModels'] as List?)?.whereType<String>(),
      ],
    );
  }
}

class RemoteProviderRegistry {
  static const _storageKey = 'remote_provider_configs_v1';

  /// Turns a display name into a stable storage id. Non-Latin names fall back
  /// to a generic prefix so they never collapse to the same empty slug.
  static String idFromName(String name) {
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'provider' : slug;
  }

  /// Returns [baseId], or a numbered variant when it is already taken. This
  /// keeps adding another provider from silently overwriting an existing one.
  static String uniqueId(String baseId, Iterable<String> takenIds) {
    final taken = takenIds.toSet();
    if (!taken.contains(baseId)) return baseId;
    for (var suffix = 2;; suffix++) {
      final candidate = '$baseId-$suffix';
      if (!taken.contains(candidate)) return candidate;
    }
  }

  final FlutterSecureStorage _storage;

  const RemoteProviderRegistry({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  Future<List<RemoteProviderConfig>> load() async {
    final raw = await _storage.read(key: _storageKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map(
          (item) => RemoteProviderConfig.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<void> save(RemoteProviderConfig config) async {
    final configs = [...await load()];
    final index = configs.indexWhere((item) => item.id == config.id);
    if (index >= 0) {
      configs[index] = config;
    } else {
      configs.add(config);
    }
    await _storage.write(
      key: _storageKey,
      value: jsonEncode(configs.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> delete(String id) async {
    final configs = [...await load()]..removeWhere((item) => item.id == id);
    await _storage.write(
      key: _storageKey,
      value: jsonEncode(configs.map((item) => item.toJson()).toList()),
    );
  }

  Future<RemoteProviderConfig?> find(String id) async {
    final matches = (await load()).where((item) => item.id == id);
    return matches.isEmpty ? null : matches.first;
  }
}
