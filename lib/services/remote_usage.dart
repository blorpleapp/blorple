import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import '../core/constants/app_constants.dart';
import 'remote_provider_registry.dart';
import 'storage_service.dart';

/// Token counts and optional reported US-dollar cost returned by an
/// OpenAI-compatible remote provider.
///
/// Never holds character-estimated counts: fields are non-null only when the
/// server explicitly reported them.
class RemoteUsage {
  final int? promptTokens;
  final int? completionTokens;
  final int? cachedTokens;
  final int? reasoningTokens;
  final double? reportedCostUsd;

  const RemoteUsage({
    this.promptTokens,
    this.completionTokens,
    this.cachedTokens,
    this.reasoningTokens,
    this.reportedCostUsd,
  });

  bool get hasTokenCounts => promptTokens != null || completionTokens != null;
  bool get hasReportedCost => reportedCostUsd != null;

  /// Parses an OpenAI-compatible `usage` JSON object (streamed or
  /// non-streamed). Returns `null` if no recognized numeric fields are
  /// present.
  static RemoteUsage? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final prompt = _nonNegInt(raw['prompt_tokens']);
    final completion = _nonNegInt(raw['completion_tokens']);
    final promptDetails = raw['prompt_tokens_details'];
    final cached = promptDetails is Map
        ? _nonNegInt(promptDetails['cached_tokens'])
        : null;
    final completionDetails = raw['completion_tokens_details'];
    final reasoning = completionDetails is Map
        ? _nonNegInt(completionDetails['reasoning_tokens'])
        : null;
    final cost = _nonNegDouble(raw['cost']);

    if (prompt == null &&
        completion == null &&
        cached == null &&
        reasoning == null &&
        cost == null) {
      return null;
    }
    return RemoteUsage(
      promptTokens: prompt,
      completionTokens: completion,
      cachedTokens: cached,
      reasoningTokens: reasoning,
      reportedCostUsd: cost,
    );
  }

  /// Merges a later usage chunk over an earlier one from the same response.
  RemoteUsage mergeChunk(RemoteUsage newer) => RemoteUsage(
        promptTokens: newer.promptTokens ?? promptTokens,
        completionTokens: newer.completionTokens ?? completionTokens,
        cachedTokens: newer.cachedTokens ?? cachedTokens,
        reasoningTokens: newer.reasoningTokens ?? reasoningTokens,
        reportedCostUsd: newer.reportedCostUsd ?? reportedCostUsd,
      );

  /// Sums two separate requests' usage (for example multi-round tool turns).
  static RemoteUsage? combine(RemoteUsage? a, RemoteUsage? b) {
    if (a == null) return b;
    if (b == null) return a;
    return RemoteUsage(
      promptTokens: _sumNullableInt(a.promptTokens, b.promptTokens),
      completionTokens: _sumNullableInt(a.completionTokens, b.completionTokens),
      cachedTokens: _sumNullableInt(a.cachedTokens, b.cachedTokens),
      reasoningTokens: _sumNullableInt(a.reasoningTokens, b.reasoningTokens),
      reportedCostUsd:
          _sumNullableDouble(a.reportedCostUsd, b.reportedCostUsd),
    );
  }

  Map<String, dynamic> toJson() => {
        if (promptTokens != null) 'promptTokens': promptTokens,
        if (completionTokens != null) 'completionTokens': completionTokens,
        if (cachedTokens != null) 'cachedTokens': cachedTokens,
        if (reasoningTokens != null) 'reasoningTokens': reasoningTokens,
        if (reportedCostUsd != null) 'cost': reportedCostUsd,
      };

  String encode() => jsonEncode(toJson());

  static RemoteUsage? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final prompt = _nonNegInt(raw['promptTokens']);
    final completion = _nonNegInt(raw['completionTokens']);
    final cached = _nonNegInt(raw['cachedTokens']);
    final reasoning = _nonNegInt(raw['reasoningTokens']);
    final cost = _nonNegDouble(raw['cost']);
    if (prompt == null &&
        completion == null &&
        cached == null &&
        reasoning == null &&
        cost == null) {
      return null;
    }
    return RemoteUsage(
      promptTokens: prompt,
      completionTokens: completion,
      cachedTokens: cached,
      reasoningTokens: reasoning,
      reportedCostUsd: cost,
    );
  }

  static RemoteUsage? tryDecode(String? source) {
    if (source == null || source.trim().isEmpty) return null;
    try {
      return fromJson(jsonDecode(source));
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RemoteUsage &&
          other.promptTokens == promptTokens &&
          other.completionTokens == completionTokens &&
          other.cachedTokens == cachedTokens &&
          other.reasoningTokens == reasoningTokens &&
          other.reportedCostUsd == reportedCostUsd;

  @override
  int get hashCode => Object.hash(
        promptTokens,
        completionTokens,
        cachedTokens,
        reasoningTokens,
        reportedCostUsd,
      );
}

/// One completed, cancelled, or failed remote inference call handed to a
/// [RemoteUsageRecorder].
class RemoteUsageRecord {
  final String providerId;
  final String modelId;
  final DateTime timestamp;

  /// Null when the server did not report usage or the stream ended before
  /// usage arrived.
  final RemoteUsage? usage;

  const RemoteUsageRecord({
    required this.providerId,
    required this.modelId,
    required this.timestamp,
    this.usage,
  });
}

typedef RemoteUsageRecorder = FutureOr<void> Function(
  RemoteUsageRecord record,
);

/// One `(providerId, modelId)` cell inside a calendar month.
class RemoteUsageBucket {
  final String providerId;
  final String modelId;
  final int requests;
  final int requestsWithoutUsage;
  final int requestsWithCost;
  final int promptTokens;
  final int cachedTokens;
  final int completionTokens;
  final int reasoningTokens;
  final double reportedCostUsd;

  const RemoteUsageBucket({
    required this.providerId,
    required this.modelId,
    this.requests = 0,
    this.requestsWithoutUsage = 0,
    this.requestsWithCost = 0,
    this.promptTokens = 0,
    this.cachedTokens = 0,
    this.completionTokens = 0,
    this.reasoningTokens = 0,
    this.reportedCostUsd = 0.0,
  });

  bool get hasReportedCost => requestsWithCost > 0 || reportedCostUsd > 0;

  Map<String, dynamic> toJson() => {
        'providerId': providerId,
        'modelId': modelId,
        'requests': requests,
        'requestsWithoutUsage': requestsWithoutUsage,
        'requestsWithCost': requestsWithCost,
        'promptTokens': promptTokens,
        'cachedTokens': cachedTokens,
        'completionTokens': completionTokens,
        'reasoningTokens': reasoningTokens,
        'reportedCostUsd': reportedCostUsd,
      };

  static RemoteUsageBucket? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final providerId = raw['providerId'];
    final modelId = raw['modelId'];
    if (providerId is! String ||
        providerId.isEmpty ||
        modelId is! String ||
        modelId.isEmpty) {
      return null;
    }
    final reportedCost = _nonNegDouble(raw['reportedCostUsd']) ?? 0.0;
    final requestsWithCost = _nonNegInt(raw['requestsWithCost']) ??
        (reportedCost > 0 ? 1 : 0);
    return RemoteUsageBucket(
      providerId: providerId,
      modelId: modelId,
      requests: _nonNegInt(raw['requests']) ?? 0,
      requestsWithoutUsage: _nonNegInt(raw['requestsWithoutUsage']) ?? 0,
      requestsWithCost: requestsWithCost,
      promptTokens: _nonNegInt(raw['promptTokens']) ?? 0,
      cachedTokens: _nonNegInt(raw['cachedTokens']) ?? 0,
      completionTokens: _nonNegInt(raw['completionTokens']) ?? 0,
      reasoningTokens: _nonNegInt(raw['reasoningTokens']) ?? 0,
      reportedCostUsd: reportedCost,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RemoteUsageBucket &&
          other.providerId == providerId &&
          other.modelId == modelId &&
          other.requests == requests &&
          other.requestsWithoutUsage == requestsWithoutUsage &&
          other.requestsWithCost == requestsWithCost &&
          other.promptTokens == promptTokens &&
          other.cachedTokens == cachedTokens &&
          other.completionTokens == completionTokens &&
          other.reasoningTokens == reasoningTokens &&
          other.reportedCostUsd == reportedCostUsd;

  @override
  int get hashCode => Object.hash(
        providerId,
        modelId,
        requests,
        requestsWithoutUsage,
        requestsWithCost,
        promptTokens,
        cachedTokens,
        completionTokens,
        reasoningTokens,
        reportedCostUsd,
      );
}

/// On-device monthly ledger of remote provider usage.
class RemoteUsageLedger {
  static const int maxMonths = 24;

  /// Map of `'YYYY-MM'` -> list of per-(provider, model) buckets.
  final Map<String, List<RemoteUsageBucket>> months;

  const RemoteUsageLedger({this.months = const {}});

  static const RemoteUsageLedger empty = RemoteUsageLedger();

  bool get isEmpty =>
      months.isEmpty || months.values.every((list) => list.isEmpty);

  /// Available months sorted newest first.
  List<String> get sortedMonths => months.entries
      .where((e) => e.value.isNotEmpty)
      .map((e) => e.key)
      .toList()
    ..sort((a, b) => b.compareTo(a));

  Map<String, dynamic> toJson() => {
        'version': 1,
        'months': {
          for (final entry in months.entries)
            if (entry.value.isNotEmpty)
              entry.key: [for (final b in entry.value) b.toJson()],
        },
      };

  static RemoteUsageLedger fromJson(Object? raw) {
    if (raw is! Map) return RemoteUsageLedger.empty;
    final rawMonths = raw['months'];
    if (rawMonths is! Map) return RemoteUsageLedger.empty;
    final parsed = <String, List<RemoteUsageBucket>>{};
    for (final entry in rawMonths.entries) {
      final month = entry.key.toString();
      if (!RemoteUsageCalculator.isValidMonthKey(month)) continue;
      final list = entry.value;
      if (list is! List) continue;
      final buckets = <RemoteUsageBucket>[
        for (final item in list)
          if (RemoteUsageBucket.fromJson(item) case final b?) b,
      ];
      if (buckets.isNotEmpty) {
        parsed[month] = List<RemoteUsageBucket>.unmodifiable(buckets);
      }
    }
    return RemoteUsageLedger(
      months: Map<String, List<RemoteUsageBucket>>.unmodifiable(parsed),
    );
  }
}

enum RemoteCostKind { none, reported, estimated }

/// Aggregated monthly usage for a single remote provider across its models.
class RemoteProviderMonthSummary {
  final String providerId;
  final String displayName;
  final int requests;
  final int requestsWithoutUsage;
  final int promptTokens;
  final int cachedTokens;
  final int completionTokens;
  final int reasoningTokens;
  final RemoteCostKind costKind;
  final double? costUsd;

  const RemoteProviderMonthSummary({
    required this.providerId,
    required this.displayName,
    required this.requests,
    required this.requestsWithoutUsage,
    required this.promptTokens,
    required this.cachedTokens,
    required this.completionTokens,
    required this.reasoningTokens,
    required this.costKind,
    this.costUsd,
  });
}

/// Parses an optional non-negative USD price per million tokens.
///
/// Accepts both decimal dot (`.`) and decimal comma (`,`). Blank input returns
/// `null`. Negative or malformed input throws [FormatException].
double? parseTokenPricePerMillion(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final normalized = trimmed.replaceAll(',', '.');
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite) {
    throw const FormatException('Enter a valid non-negative number.');
  }
  if (value < 0) {
    throw const FormatException('Price cannot be negative.');
  }
  return value;
}

/// Pure ledger reducer, merger, cost estimator, and formatter.
class RemoteUsageCalculator {
  const RemoteUsageCalculator._();

  static final RegExp _monthPattern = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

  static bool isValidMonthKey(String key) => _monthPattern.hasMatch(key);

  static String monthKey(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  /// Adds one call [record] into [ledger] and prunes to [maxMonths].
  static RemoteUsageLedger recordCall(
    RemoteUsageLedger ledger,
    RemoteUsageRecord record, {
    int maxMonths = RemoteUsageLedger.maxMonths,
  }) {
    final month = monthKey(record.timestamp);
    final updatedMonths = <String, List<RemoteUsageBucket>>{
      for (final entry in ledger.months.entries)
        entry.key: List<RemoteUsageBucket>.of(entry.value),
    };
    final list = updatedMonths.putIfAbsent(month, () => <RemoteUsageBucket>[]);
    final idx = list.indexWhere(
      (b) => b.providerId == record.providerId && b.modelId == record.modelId,
    );
    final prev = idx >= 0
        ? list[idx]
        : RemoteUsageBucket(
            providerId: record.providerId,
            modelId: record.modelId,
          );

    final usage = record.usage;
    final hasCounts = usage != null && usage.hasTokenCounts;
    final hasCost = usage?.reportedCostUsd != null;
    final next = RemoteUsageBucket(
      providerId: prev.providerId,
      modelId: prev.modelId,
      requests: prev.requests + 1,
      requestsWithoutUsage: prev.requestsWithoutUsage + (hasCounts ? 0 : 1),
      requestsWithCost: prev.requestsWithCost + (hasCost ? 1 : 0),
      promptTokens: prev.promptTokens + (usage?.promptTokens ?? 0),
      cachedTokens: prev.cachedTokens + (usage?.cachedTokens ?? 0),
      completionTokens: prev.completionTokens + (usage?.completionTokens ?? 0),
      reasoningTokens: prev.reasoningTokens + (usage?.reasoningTokens ?? 0),
      reportedCostUsd: prev.reportedCostUsd + (usage?.reportedCostUsd ?? 0.0),
    );
    if (idx >= 0) {
      list[idx] = next;
    } else {
      list.add(next);
    }

    return pruneMonths(RemoteUsageLedger(months: updatedMonths),
        maxMonths: maxMonths);
  }

  /// Keeps only the newest [maxMonths] months (default 24).
  static RemoteUsageLedger pruneMonths(
    RemoteUsageLedger ledger, {
    int maxMonths = RemoteUsageLedger.maxMonths,
  }) {
    final keys = ledger.sortedMonths;
    final keep = keys.take(maxMonths).toSet();
    final pruned = <String, List<RemoteUsageBucket>>{
      for (final key in keep)
        if (ledger.months[key] case final list? when list.isNotEmpty)
          key: List<RemoteUsageBucket>.unmodifiable(list),
    };
    return RemoteUsageLedger(
      months: Map<String, List<RemoteUsageBucket>>.unmodifiable(pruned),
    );
  }

  /// Merges [incoming] into [local] by taking the larger number per cell.
  ///
  /// Idempotent: restoring the same backup twice never doubles any counter or
  /// cost.
  static RemoteUsageLedger mergeLedgers(
    RemoteUsageLedger local,
    RemoteUsageLedger incoming, {
    int maxMonths = RemoteUsageLedger.maxMonths,
  }) {
    final allMonths = <String>{...local.months.keys, ...incoming.months.keys};
    final mergedMonths = <String, List<RemoteUsageBucket>>{};

    for (final month in allMonths) {
      if (!isValidMonthKey(month)) continue;
      final byCell = <String, RemoteUsageBucket>{};
      void fold(List<RemoteUsageBucket>? list) {
        if (list == null) return;
        for (final b in list) {
          final key = '${b.providerId}\u0000${b.modelId}';
          final existing = byCell[key];
          if (existing == null) {
            byCell[key] = b;
          } else {
            byCell[key] = RemoteUsageBucket(
              providerId: existing.providerId,
              modelId: existing.modelId,
              requests: math.max(existing.requests, b.requests),
              requestsWithoutUsage: math.max(
                existing.requestsWithoutUsage,
                b.requestsWithoutUsage,
              ),
              requestsWithCost:
                  math.max(existing.requestsWithCost, b.requestsWithCost),
              promptTokens: math.max(existing.promptTokens, b.promptTokens),
              cachedTokens: math.max(existing.cachedTokens, b.cachedTokens),
              completionTokens:
                  math.max(existing.completionTokens, b.completionTokens),
              reasoningTokens:
                  math.max(existing.reasoningTokens, b.reasoningTokens),
              reportedCostUsd:
                  math.max(existing.reportedCostUsd, b.reportedCostUsd),
            );
          }
        }
      }

      fold(local.months[month]);
      fold(incoming.months[month]);
      if (byCell.isNotEmpty) {
        mergedMonths[month] = List<RemoteUsageBucket>.unmodifiable(
          byCell.values.toList()
            ..sort((a, b) {
              final p = a.providerId.compareTo(b.providerId);
              return p != 0 ? p : a.modelId.compareTo(b.modelId);
            }),
        );
      }
    }

    return pruneMonths(RemoteUsageLedger(months: mergedMonths),
        maxMonths: maxMonths);
  }

  /// Estimates cost in USD from token counts and per-million-token prices.
  ///
  /// Cached tokens are priced at the input price (since `promptTokens` already
  /// includes cached tokens in OpenAI-compatible usage responses). Returns
  /// `null` when prices are missing for any non-zero token side or both prices
  /// are unset.
  static double? estimateCostUsd({
    required int promptTokens,
    required int completionTokens,
    double? inputPricePerMillion,
    double? outputPricePerMillion,
  }) {
    if (inputPricePerMillion == null && outputPricePerMillion == null) {
      return null;
    }
    if (promptTokens > 0 && inputPricePerMillion == null) return null;
    if (completionTokens > 0 && outputPricePerMillion == null) return null;
    final inCost = (promptTokens / 1000000.0) * (inputPricePerMillion ?? 0.0);
    final outCost =
        (completionTokens / 1000000.0) * (outputPricePerMillion ?? 0.0);
    return inCost + outCost;
  }

  /// Summarizes one [month] of [ledger] grouped by provider, resolving display
  /// names and optional prices from [providers].
  static List<RemoteProviderMonthSummary> summarizeMonth(
    RemoteUsageLedger ledger,
    String month, {
    Iterable<RemoteProviderConfig> providers = const [],
  }) {
    final buckets = ledger.months[month];
    if (buckets == null || buckets.isEmpty) return const [];

    final configById = <String, RemoteProviderConfig>{
      for (final config in providers) config.id: config,
    };

    final grouped = <String, List<RemoteUsageBucket>>{};
    for (final bucket in buckets) {
      (grouped[bucket.providerId] ??= <RemoteUsageBucket>[]).add(bucket);
    }

    final summaries = <RemoteProviderMonthSummary>[];
    for (final entry in grouped.entries) {
      final providerId = entry.key;
      final config = configById[providerId];
      var requests = 0;
      var withoutUsage = 0;
      var prompt = 0;
      var cached = 0;
      var completion = 0;
      var reasoning = 0;
      var reportedCost = 0.0;
      var hasReportedCost = false;
      var hasUncostedCountedBucket = false;
      var uncostedPrompt = 0;
      var uncostedCompletion = 0;

      for (final b in entry.value) {
        requests += b.requests;
        withoutUsage += b.requestsWithoutUsage;
        prompt += b.promptTokens;
        cached += b.cachedTokens;
        completion += b.completionTokens;
        reasoning += b.reasoningTokens;
        if (b.hasReportedCost) {
          hasReportedCost = true;
          reportedCost += b.reportedCostUsd;
        } else if (b.promptTokens > 0 || b.completionTokens > 0) {
          hasUncostedCountedBucket = true;
          uncostedPrompt += b.promptTokens;
          uncostedCompletion += b.completionTokens;
        }
      }

      RemoteCostKind costKind = RemoteCostKind.none;
      double? costUsd;

      if (hasReportedCost && !hasUncostedCountedBucket) {
        costKind = RemoteCostKind.reported;
        costUsd = reportedCost;
      } else if (hasReportedCost && hasUncostedCountedBucket) {
        final extraEstimate = estimateCostUsd(
          promptTokens: uncostedPrompt,
          completionTokens: uncostedCompletion,
          inputPricePerMillion: config?.inputPricePerMillion,
          outputPricePerMillion: config?.outputPricePerMillion,
        );
        if (extraEstimate != null) {
          costKind = RemoteCostKind.estimated;
          costUsd = reportedCost + extraEstimate;
        } else {
          costKind = RemoteCostKind.reported;
          costUsd = reportedCost;
        }
      } else if (prompt > 0 || completion > 0) {
        final estimated = estimateCostUsd(
          promptTokens: prompt,
          completionTokens: completion,
          inputPricePerMillion: config?.inputPricePerMillion,
          outputPricePerMillion: config?.outputPricePerMillion,
        );
        if (estimated != null) {
          costKind = RemoteCostKind.estimated;
          costUsd = estimated;
        }
      }

      summaries.add(
        RemoteProviderMonthSummary(
          providerId: providerId,
          displayName: config?.name ?? providerId,
          requests: requests,
          requestsWithoutUsage: withoutUsage,
          promptTokens: prompt,
          cachedTokens: cached,
          completionTokens: completion,
          reasoningTokens: reasoning,
          costKind: costKind,
          costUsd: costUsd,
        ),
      );
    }

    summaries.sort((a, b) {
      final totalA = a.promptTokens + a.completionTokens;
      final totalB = b.promptTokens + b.completionTokens;
      final tokCmp = totalB.compareTo(totalA);
      if (tokCmp != 0) return tokCmp;
      return a.displayName.compareTo(b.displayName);
    });
    return summaries;
  }

  /// Formats a USD amount cleanly (`$0.00`, `$0.0042`, `$1.25`).
  static String formatUsd(double amount) {
    if (amount <= 0) return r'$0.00';
    if (amount < 0.0001) return r'<$0.0001';
    if (amount < 0.01) return '\$${amount.toStringAsFixed(4)}';
    return '\$${amount.toStringAsFixed(2)}';
  }

  /// Formats a token count compactly (`420`, `1.2k`, `45k`, `1.25M`).
  static String formatTokens(int count) {
    if (count < 1000) return '$count';
    if (count < 10000) return '${(count / 1000).toStringAsFixed(1)}k';
    if (count < 1000000) return '${(count / 1000).round()}k';
    return '${(count / 1000000).toStringAsFixed(2)}M';
  }
}

/// Serialized on-device persistence for [RemoteUsageLedger].
class RemoteUsageLedgerStore {
  RemoteUsageLedgerStore(this._storage);

  final StorageService _storage;
  Future<void> _writeChain = Future<void>.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeChain = _writeChain.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  RemoteUsageLedger load() {
    final raw = _storage.getSetting(AppConstants.remoteUsageLedgerKey);
    return RemoteUsageLedger.fromJson(raw);
  }

  Future<RemoteUsageLedger> record(RemoteUsageRecord record) {
    return _serialized(() async {
      final current = load();
      final next = RemoteUsageCalculator.recordCall(current, record);
      await _storage.saveSetting(
        AppConstants.remoteUsageLedgerKey,
        next.toJson(),
      );
      return next;
    });
  }

  Future<RemoteUsageLedger> mergeFromBackup(RemoteUsageLedger incoming) {
    return _serialized(() async {
      final current = load();
      final merged = RemoteUsageCalculator.mergeLedgers(current, incoming);
      await _storage.saveSetting(
        AppConstants.remoteUsageLedgerKey,
        merged.toJson(),
      );
      return merged;
    });
  }

  Future<void> clear() {
    return _serialized(() async {
      await _storage.deleteSetting(AppConstants.remoteUsageLedgerKey);
    });
  }
}

int? _nonNegInt(Object? raw) {
  if (raw is int) return raw >= 0 ? raw : null;
  if (raw is num && raw.isFinite && raw >= 0) return raw.toInt();
  return null;
}

double? _nonNegDouble(Object? raw) {
  if (raw is num && raw.isFinite && raw >= 0) return raw.toDouble();
  return null;
}

int? _sumNullableInt(int? a, int? b) {
  if (a == null && b == null) return null;
  return (a ?? 0) + (b ?? 0);
}

double? _sumNullableDouble(double? a, double? b) {
  if (a == null && b == null) return null;
  return (a ?? 0.0) + (b ?? 0.0);
}
