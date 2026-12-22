import '../core/constants/app_constants.dart';
import 'chat_template_presets.dart';
import 'chatgpt_responses_inference_service.dart';
import 'device_spec_service.dart';
import 'remote_provider_registry.dart';
import 'storage_service.dart';

enum ChatDiagnosticOutcome {
  completed,
  cancelled,
  thermalStop,
  budgetStop,
  error;

  String get label => switch (this) {
        ChatDiagnosticOutcome.completed => 'Completed',
        ChatDiagnosticOutcome.cancelled => 'Cancelled',
        ChatDiagnosticOutcome.thermalStop => 'Thermal stop',
        ChatDiagnosticOutcome.budgetStop => 'Reply limit',
        ChatDiagnosticOutcome.error => 'Error',
      };

  static ChatDiagnosticOutcome? tryParse(Object? raw) {
    if (raw is! String) return null;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return null;
  }
}

/// Allow-listed performance and runtime facts for a single chat reply attempt.
///
/// Privacy contract: never stores prompts, replies, chat titles, document text,
/// tool arguments/results, error messages, file paths, URLs, server addresses,
/// API keys, or device names.
class ChatDiagnosticEntry {
  static const int schemaVersion = 1;

  static const Set<String> _allowedBackends = {
    'llama.cpp',
    'litertlm',
    'cactus',
    'local',
    'ollama',
    'remote',
    'chatgpt_plan',
    'agent',
  };

  static const Set<String> _allowedCompactionModes = {
    'compacted',
    'truncated',
    'failed',
  };

  static const Set<String> _allowedThermalStates = {
    'none',
    'light',
    'moderate',
    'severe',
    'critical',
    'emergency',
    'shutdown',
    'cool',
    'warm',
    'hot',
  };

  static final RegExp _quantPattern = RegExp(
    r'(?:^|[^A-Za-z0-9])((?:I?Q[1-8](?:_[0-9A-Z]+)*)|(?:B?F16|F32|INT[48]|FP16|FP8))(?:$|[^A-Za-z0-9])',
    caseSensitive: false,
  );
  static final RegExp _appVersionPattern =
      RegExp(r'^[0-9]+(?:\.[0-9]+){1,3}(?:\+[0-9]+)?$');
  static final RegExp _typeNamePattern =
      RegExp(r'^_?[A-Za-z][A-Za-z0-9_]{0,63}');
  static final RegExp _agentBackendPattern =
      RegExp(r'^agent:[a-z0-9_-]{1,24}$');
  static final RegExp _secretTokenPattern = RegExp(
    r'(?:sk-[A-Za-z0-9_-]{6,}|Bearer\s+\S+|AIza[A-Za-z0-9_-]{10,}|ghp_[A-Za-z0-9]{10,}|api[_-]?key\s*[:=]\s*\S+)',
    caseSensitive: false,
  );
  static final RegExp _hostPortPattern = RegExp(
    r'(?:\b\d{1,3}(?:\.\d{1,3}){3}(?::\d+)?\b|\blocalhost(?::\d+)?\b)',
    caseSensitive: false,
  );

  final DateTime timestampUtc;
  final String appVersion;
  final String modelName;
  final String? quantization;
  final String backend;
  final int? contextWindowTokens;
  final int promptTokens;
  final int completionTokens;
  final bool tokenCountsEstimated;
  final int? timeToFirstTokenMs;
  final double? tokensPerSecond;
  final int totalTimeMs;
  final ChatDiagnosticOutcome outcome;
  final String? errorType;
  final int historyMessageCount;
  final int turnsCompactedOrDropped;
  final String? compactionMode;
  final int? compactionDurationMs;
  final int toolCallsCount;

  /// One line per finished tool call, in order: `calculator ok 12 ms`.
  final List<String> toolSteps;
  final String? thermalState;

  /// Short preset id of the GGUF chat template (never raw Jinja text).
  final String? chatTemplate;

  const ChatDiagnosticEntry._({
    required this.timestampUtc,
    required this.appVersion,
    required this.modelName,
    required this.quantization,
    required this.backend,
    required this.contextWindowTokens,
    required this.promptTokens,
    required this.completionTokens,
    required this.tokenCountsEstimated,
    required this.timeToFirstTokenMs,
    required this.tokensPerSecond,
    required this.totalTimeMs,
    required this.outcome,
    required this.errorType,
    required this.historyMessageCount,
    required this.turnsCompactedOrDropped,
    required this.compactionMode,
    required this.compactionDurationMs,
    required this.toolCallsCount,
    required this.toolSteps,
    required this.thermalState,
    required this.chatTemplate,
  });

  factory ChatDiagnosticEntry({
    required DateTime timestampUtc,
    required String appVersion,
    required String modelName,
    String? quantization,
    String? quantizationFallbackSource,
    required String backend,
    int? contextWindowTokens,
    required int promptTokens,
    required int completionTokens,
    bool tokenCountsEstimated = true,
    int? timeToFirstTokenMs,
    double? tokensPerSecond,
    required int totalTimeMs,
    required ChatDiagnosticOutcome outcome,
    Object? error,
    String? errorType,
    required int historyMessageCount,
    int turnsCompactedOrDropped = 0,
    String? compactionMode,
    int? compactionDurationMs,
    int toolCallsCount = 0,
    Iterable<String> toolSteps = const [],
    String? thermalState,
    String? chatTemplate,
  }) {
    final cleanModel = sanitizeModelName(modelName);
    final cleanError = outcome == ChatDiagnosticOutcome.error
        ? sanitizeErrorType(error: error, typeName: errorType)
        : null;
    final cleanTps = tokensPerSecond != null &&
            tokensPerSecond.isFinite &&
            tokensPerSecond > 0
        ? tokensPerSecond
        : null;

    return ChatDiagnosticEntry._(
      timestampUtc: timestampUtc.toUtc(),
      appVersion: sanitizeAppVersion(appVersion),
      modelName: cleanModel,
      quantization: sanitizeQuantization(
        quantization,
        fallbackSource: quantizationFallbackSource ?? cleanModel,
      ),
      backend: sanitizeBackend(backend),
      contextWindowTokens:
          contextWindowTokens != null && contextWindowTokens > 0
              ? contextWindowTokens
              : null,
      promptTokens: promptTokens < 0 ? 0 : promptTokens,
      completionTokens: completionTokens < 0 ? 0 : completionTokens,
      tokenCountsEstimated: tokenCountsEstimated,
      timeToFirstTokenMs: timeToFirstTokenMs != null && timeToFirstTokenMs >= 0
          ? timeToFirstTokenMs
          : null,
      tokensPerSecond: cleanTps,
      totalTimeMs: totalTimeMs < 0 ? 0 : totalTimeMs,
      outcome: outcome,
      errorType: cleanError,
      historyMessageCount: historyMessageCount < 0 ? 0 : historyMessageCount,
      turnsCompactedOrDropped:
          turnsCompactedOrDropped < 0 ? 0 : turnsCompactedOrDropped,
      compactionMode: sanitizeCompactionMode(compactionMode),
      compactionDurationMs:
          compactionDurationMs != null && compactionDurationMs >= 0
              ? compactionDurationMs
              : null,
      toolCallsCount: toolCallsCount < 0 ? 0 : toolCallsCount,
      toolSteps: List.unmodifiable(
        toolSteps.where(_toolStepPattern.hasMatch).take(24),
      ),
      thermalState: sanitizeThermalState(thermalState),
      chatTemplate: sanitizeChatTemplate(chatTemplate),
    );
  }

  bool get toolsRan => toolCallsCount > 0;

  static final RegExp _toolStepPattern =
      RegExp(r'^[a-z0-9_]{1,48} (?:ok|failed|blocked)(?: \d{1,9} ms)?$');

  /// A connector tool is recorded as `connector`: its full name carries the
  /// name the person gave the server.
  static String toolStep(
    String tool, {
    required bool success,
    required bool blocked,
    int? durationMs,
  }) {
    final name = tool.startsWith('mcp__') ? 'connector' : tool.toLowerCase();
    final result = success ? 'ok' : (blocked ? 'blocked' : 'failed');
    return '$name $result${durationMs == null ? '' : ' $durationMs ms'}';
  }

  static String sanitizeAppVersion(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (_appVersionPattern.hasMatch(trimmed)) return trimmed;
    return 'unknown';
  }

  /// Strips provider wrappers, file paths, URLs, host addresses, and secrets.
  static String sanitizeModelName(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return 'unknown';

    final remote = RemoteProviderConfig.decodeSelection(value);
    if (remote != null) {
      value = remote.modelId;
    } else if (ChatGptResponsesInferenceService.isChatGptPlanModel(value)) {
      value = ChatGptResponsesInferenceService.decodeModelId(value);
    } else if (value.startsWith('agent:')) {
      final rest = value.substring('agent:'.length);
      final sep = rest.indexOf(':');
      if (sep >= 0 && sep + 1 < rest.length) {
        value = rest.substring(sep + 1);
      }
    }

    // Strip URL scheme/authority, query strings, and fragments.
    if (value.contains('://')) {
      final parsed = Uri.tryParse(value);
      if (parsed != null) {
        final segments =
            parsed.pathSegments.where((segment) => segment.isNotEmpty).toList();
        value = segments.isNotEmpty ? segments.last : '';
      } else {
        value = value.split('://').last;
      }
    }
    value = value.split('?').first.split('#').first;

    // Strip filesystem directory prefixes on both POSIX and Windows paths.
    if (value.contains('/') || value.contains(r'\')) {
      final segments =
          value.split(RegExp(r'[/\\]+')).where((s) => s.isNotEmpty).toList();
      value = segments.isNotEmpty ? segments.last : '';
    }

    // Strip any embedded credentials, API keys, or host:port addresses.
    if (value.contains('@')) {
      value = value.split('@').last;
    }
    value = value
        .replaceAll(_secretTokenPattern, '')
        .replaceAll(_hostPortPattern, '')
        .replaceAll(RegExp(r'[\r\n\t]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (value.isEmpty) return 'unknown';
    return value.length > 80 ? value.substring(0, 80).trim() : value;
  }

  static String? sanitizeQuantization(String? raw, {String? fallbackSource}) {
    final direct = raw?.trim() ?? '';
    if (direct.isNotEmpty) {
      final match = _quantPattern.firstMatch(direct);
      if (match != null) return match.group(1)!.toUpperCase();
      if (RegExp(r'^[A-Za-z0-9._-]{2,24}$').hasMatch(direct) &&
          !direct.contains('://')) {
        return direct;
      }
    }
    final fallback = fallbackSource?.trim() ?? '';
    if (fallback.isNotEmpty) {
      final match = _quantPattern.firstMatch(fallback);
      if (match != null) return match.group(1)!.toUpperCase();
    }
    return null;
  }

  static String sanitizeBackend(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    if (_allowedBackends.contains(normalized)) return normalized;
    if (_agentBackendPattern.hasMatch(normalized)) return normalized;
    return 'unknown';
  }

  /// Records only the Dart exception class name, never the exception message.
  static String? sanitizeErrorType({Object? error, String? typeName}) {
    final candidate = (typeName ?? error?.runtimeType.toString() ?? '').trim();
    if (candidate.isEmpty) return null;
    final match = _typeNamePattern.firstMatch(candidate);
    if (match == null) return 'Exception';
    return match.group(0);
  }

  static String? sanitizeCompactionMode(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized != null && _allowedCompactionModes.contains(normalized)) {
      return normalized;
    }
    return null;
  }

  static String? sanitizeThermalState(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized != null && _allowedThermalStates.contains(normalized)) {
      return normalized;
    }
    return null;
  }

  /// Allow-lists short chat template preset ids only; never records Jinja text.
  static String? sanitizeChatTemplate(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    if (normalized != null &&
        ChatTemplatePreset.allowedDiagnosticIds.contains(normalized)) {
      return normalized;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
        'schemaVersion': schemaVersion,
        'timestampUtc': timestampUtc.toUtc().toIso8601String(),
        'appVersion': appVersion,
        'modelName': modelName,
        'quantization': quantization,
        'backend': backend,
        'contextWindowTokens': contextWindowTokens,
        'promptTokens': promptTokens,
        'completionTokens': completionTokens,
        'tokenCountsEstimated': tokenCountsEstimated,
        'timeToFirstTokenMs': timeToFirstTokenMs,
        'tokensPerSecond': tokensPerSecond,
        'totalTimeMs': totalTimeMs,
        'outcome': outcome.name,
        'errorType': errorType,
        'historyMessageCount': historyMessageCount,
        'turnsCompactedOrDropped': turnsCompactedOrDropped,
        'compactionMode': compactionMode,
        'compactionDurationMs': compactionDurationMs,
        'toolCallsCount': toolCallsCount,
        'toolSteps': toolSteps,
        'thermalState': thermalState,
        if (chatTemplate != null) 'chatTemplate': chatTemplate,
      };

  static ChatDiagnosticEntry? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    try {
      final rawTime = raw['timestampUtc'];
      if (rawTime is! String) return null;
      final timestamp = DateTime.tryParse(rawTime);
      if (timestamp == null) return null;

      final outcome = ChatDiagnosticOutcome.tryParse(raw['outcome']);
      if (outcome == null) return null;

      final modelName = raw['modelName'];
      if (modelName is! String || modelName.trim().isEmpty) return null;

      final totalTime = raw['totalTimeMs'];
      if (totalTime is! num) return null;

      return ChatDiagnosticEntry(
        timestampUtc: timestamp.toUtc(),
        appVersion: raw['appVersion'] is String
            ? raw['appVersion'] as String
            : 'unknown',
        modelName: modelName,
        quantization: raw['quantization'] is String
            ? raw['quantization'] as String
            : null,
        backend:
            raw['backend'] is String ? raw['backend'] as String : 'unknown',
        contextWindowTokens: (raw['contextWindowTokens'] as num?)?.toInt(),
        promptTokens: (raw['promptTokens'] as num?)?.toInt() ?? 0,
        completionTokens: (raw['completionTokens'] as num?)?.toInt() ?? 0,
        tokenCountsEstimated: raw['tokenCountsEstimated'] as bool? ?? true,
        timeToFirstTokenMs: (raw['timeToFirstTokenMs'] as num?)?.toInt(),
        tokensPerSecond: (raw['tokensPerSecond'] as num?)?.toDouble(),
        totalTimeMs: totalTime.toInt(),
        outcome: outcome,
        errorType:
            raw['errorType'] is String ? raw['errorType'] as String : null,
        historyMessageCount: (raw['historyMessageCount'] as num?)?.toInt() ?? 0,
        turnsCompactedOrDropped:
            (raw['turnsCompactedOrDropped'] as num?)?.toInt() ?? 0,
        compactionMode: raw['compactionMode'] is String
            ? raw['compactionMode'] as String
            : null,
        compactionDurationMs: (raw['compactionDurationMs'] as num?)?.toInt(),
        toolCallsCount: (raw['toolCallsCount'] as num?)?.toInt() ?? 0,
        toolSteps: raw['toolSteps'] is List
            ? (raw['toolSteps'] as List).whereType<String>()
            : const [],
        thermalState: raw['thermalState'] is String
            ? raw['thermalState'] as String
            : null,
        chatTemplate: raw['chatTemplate'] is String
            ? raw['chatTemplate'] as String
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Local ring-buffer persistence for the last [maxEntries] chat reply attempts.
class ChatDiagnosticsStore {
  static const int maxEntries = 20;

  final StorageService _storage;

  const ChatDiagnosticsStore(this._storage);

  /// Respects the user's chat-persistence toggle so diagnostics are skipped
  /// wherever chat activity is not persisted.
  bool get isRecordingAllowed {
    try {
      return _storage.getSetting(
            AppConstants.autoSaveChatsKey,
            defaultValue: true,
          ) !=
          false;
    } catch (_) {
      return false;
    }
  }

  List<ChatDiagnosticEntry> load() {
    try {
      final raw = _storage.getSetting(AppConstants.chatDiagnosticsKey);
      if (raw is! List) return const [];
      final entries = <ChatDiagnosticEntry>[];
      for (final item in raw) {
        final parsed = ChatDiagnosticEntry.tryFromJson(item);
        if (parsed != null) entries.add(parsed);
      }
      entries.sort((a, b) => b.timestampUtc.compareTo(a.timestampUtc));
      if (entries.length > maxEntries) {
        return List.unmodifiable(entries.sublist(0, maxEntries));
      }
      return List.unmodifiable(entries);
    } catch (_) {
      return const [];
    }
  }

  Future<void> record(ChatDiagnosticEntry entry) async {
    try {
      if (!isRecordingAllowed) return;
      final next = [entry, ...load()];
      next.sort((a, b) => b.timestampUtc.compareTo(a.timestampUtc));
      final trimmed =
          next.length > maxEntries ? next.sublist(0, maxEntries) : next;
      await _storage.saveSetting(
        AppConstants.chatDiagnosticsKey,
        [for (final item in trimmed) item.toJson()],
      );
    } catch (_) {
      // Never break or slow a chat reply when diagnostics storage fails.
    }
  }

  Future<void> clear() async {
    try {
      await _storage.deleteSetting(AppConstants.chatDiagnosticsKey);
    } catch (_) {
      // Ignore storage errors during cleanup.
    }
  }
}

/// Builds a privacy-safe markdown report suitable for pasting into a GitHub issue.
class ChatDiagnosticsReport {
  ChatDiagnosticsReport._();

  static String toMarkdown(
    List<ChatDiagnosticEntry> entries, {
    DeviceHardwareProfile? device,
    String? appVersion,
    DateTime? generatedAtUtc,
  }) {
    final ordered = [...entries]
      ..sort((a, b) => b.timestampUtc.compareTo(a.timestampUtc));
    final stamp = (generatedAtUtc ?? DateTime.now()).toUtc();
    final version = ChatDiagnosticEntry.sanitizeAppVersion(
      appVersion ?? (ordered.isNotEmpty ? ordered.first.appVersion : null),
    );

    String gib(double? value) =>
        value == null ? 'not measured' : '${value.toStringAsFixed(2)} GiB';

    final buffer = StringBuffer()
      ..writeln('### Blorple chat diagnostics')
      ..writeln()
      ..writeln('- **App version:** $version');

    if (device != null) {
      final thermal = ChatDiagnosticEntry.sanitizeThermalState(
        device.thermalState,
      );
      buffer
        ..writeln(
          '- **CPU:** ${device.cpuArchitecture}, ${device.cpuCores} cores',
        )
        ..writeln(
          '- **RAM:** ${gib(device.totalRamGB)} total, '
          '${gib(device.availableRamGB)} available',
        )
        ..writeln('- **Free storage:** ${gib(device.availableStorageGB)}')
        ..writeln('- **Thermal state:** ${thermal ?? 'not available'}');
    }

    buffer
      ..writeln('- **Turns recorded:** ${ordered.length}')
      ..writeln();

    if (ordered.isEmpty) {
      buffer.writeln('_No chat turns recorded._');
    } else {
      for (var i = 0; i < ordered.length; i++) {
        final entry = ordered[i];
        final modelLabel = entry.quantization == null
            ? entry.modelName
            : '${entry.modelName} (${entry.quantization})';
        final outcomeLabel = entry.outcome == ChatDiagnosticOutcome.error &&
                entry.errorType != null
            ? '${entry.outcome.label} (${entry.errorType})'
            : entry.outcome.label;
        final tokenTag =
            entry.tokenCountsEstimated ? 'estimated' : 'runtime-measured';
        final ttft = entry.timeToFirstTokenMs == null
            ? 'n/a'
            : '${entry.timeToFirstTokenMs} ms';
        final tps = entry.tokensPerSecond == null
            ? 'n/a'
            : '${entry.tokensPerSecond!.toStringAsFixed(1)} tokens/s';
        final totalSeconds = (entry.totalTimeMs / 1000.0).toStringAsFixed(2);
        final ctx = entry.contextWindowTokens == null
            ? 'not recorded'
            : '${entry.contextWindowTokens} tokens';
        final compaction = _formatCompaction(entry);
        final tools = entry.toolsRan
            ? '${entry.toolCallsCount} tool call${entry.toolCallsCount == 1 ? '' : 's'}'
            : 'none';

        buffer
          ..writeln(
            '#### Turn ${i + 1} · ${entry.timestampUtc.toIso8601String()}',
          )
          ..writeln('- **Model:** $modelLabel')
          ..writeln('- **Backend:** ${entry.backend}')
          ..writeln(
            entry.chatTemplate == null
                ? '- **Context window:** $ctx'
                : '- **Chat template:** ${entry.chatTemplate}\n- **Context window:** $ctx',
          )
          ..writeln('- **Outcome:** $outcomeLabel')
          ..writeln(
            '- **Tokens ($tokenTag):** '
            '${entry.promptTokens} prompt, ${entry.completionTokens} completion',
          )
          ..writeln(
            '- **Timing:** TTFT $ttft · $tps · $totalSeconds s total',
          )
          ..writeln(
            '- **History:** ${entry.historyMessageCount} messages · '
            'Compaction: $compaction',
          )
          ..writeln(
            '- **Tools:** $tools'
            '${entry.toolSteps.isEmpty ? '' : ' (${entry.toolSteps.join(', ')})'}',
          )
          ..writeln(
            '- **Thermal:** ${entry.thermalState ?? 'not available'}',
          )
          ..writeln();
      }
    }

    buffer.writeln(
      '_Generated on-device ${stamp.toIso8601String()}. Contains no prompts, '
      'replies, chat titles, document text, tool inputs/outputs, error '
      'messages, file paths, URLs, API keys, or device names._',
    );
    return buffer.toString();
  }

  static String _formatCompaction(ChatDiagnosticEntry entry) {
    if (entry.turnsCompactedOrDropped == 0 &&
        entry.compactionDurationMs == null &&
        entry.compactionMode == null) {
      return 'none';
    }
    final parts = <String>[];
    if (entry.turnsCompactedOrDropped > 0) {
      final mode =
          entry.compactionMode == 'truncated' ? 'dropped' : 'compacted/dropped';
      parts.add('${entry.turnsCompactedOrDropped} turns $mode');
    } else if (entry.compactionMode != null) {
      parts.add(entry.compactionMode!);
    }
    if (entry.compactionDurationMs != null) {
      parts.add('${entry.compactionDurationMs} ms');
    }
    return parts.join(' in ');
  }
}
