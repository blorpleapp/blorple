import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:pocketllm_lite/services/remote_usage.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _DelayedInMemoryStorage extends StorageService {
  final Map<String, dynamic> settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) {
    return settings.containsKey(key) ? settings[key] : defaultValue;
  }

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    settings[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    settings.remove(key);
  }
}

void main() {
  group('RemoteUsage.tryParse', () {
    test('parses prompt, completion, cached, reasoning tokens and cost', () {
      final usage = RemoteUsage.tryParse({
        'prompt_tokens': 1200,
        'completion_tokens': 350,
        'prompt_tokens_details': {'cached_tokens': 400},
        'completion_tokens_details': {'reasoning_tokens': 120},
        'cost': 0.0042,
      });

      expect(usage, isNotNull);
      expect(usage!.promptTokens, 1200);
      expect(usage.completionTokens, 350);
      expect(usage.cachedTokens, 400);
      expect(usage.reasoningTokens, 120);
      expect(usage.reportedCostUsd, closeTo(0.0042, 1e-9));
      expect(RemoteUsage.tryDecode(usage.encode()), usage);
    });

    test('returns null when usage object is empty or missing', () {
      expect(RemoteUsage.tryParse(null), isNull);
      expect(RemoteUsage.tryParse(const <String, dynamic>{}), isNull);
      expect(RemoteUsage.tryParse({'prompt_tokens': -5}), isNull);
    });
  });

  group('parseTokenPricePerMillion', () {
    test('accepts decimal dot, decimal comma, zero, and blank', () {
      expect(parseTokenPricePerMillion(''), isNull);
      expect(parseTokenPricePerMillion('   '), isNull);
      expect(parseTokenPricePerMillion('0'), 0.0);
      expect(parseTokenPricePerMillion('2.5'), closeTo(2.5, 1e-9));
      expect(parseTokenPricePerMillion('0,15'), closeTo(0.15, 1e-9));
      expect(parseTokenPricePerMillion(' 12,75 '), closeTo(12.75, 1e-9));
    });

    test('refuses negative and malformed numbers', () {
      expect(
        () => parseTokenPricePerMillion('-1'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => parseTokenPricePerMillion('-0,01'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => parseTokenPricePerMillion('abc'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('RemoteUsageCalculator', () {
    const pricedProvider = RemoteProviderConfig(
      id: 'openai',
      name: 'OpenAI',
      baseUrl: 'https://api.openai.com',
      modelId: 'gpt-4o-mini',
      inputPricePerMillion: 2.0,
      outputPricePerMillion: 8.0,
    );
    const unpricedProvider = RemoteProviderConfig(
      id: 'groq',
      name: 'Groq',
      baseUrl: 'https://api.groq.com/openai',
      modelId: 'llama',
    );

    test('shows reported cost as is over typed prices', () {
      var ledger = RemoteUsageLedger.empty;
      ledger = RemoteUsageCalculator.recordCall(
        ledger,
        RemoteUsageRecord(
          providerId: 'openai',
          modelId: 'gpt-4o-mini',
          timestamp: DateTime(2026, 12, 10),
          usage: const RemoteUsage(
            promptTokens: 1000000,
            completionTokens: 500000,
            reportedCostUsd: 1.23,
          ),
        ),
      );

      final summaries = RemoteUsageCalculator.summarizeMonth(
        ledger,
        '2026-12',
        providers: const [pricedProvider],
      );
      expect(summaries, hasLength(1));
      expect(summaries.single.costKind, RemoteCostKind.reported);
      expect(summaries.single.costUsd, closeTo(1.23, 1e-9));
    });

    test(
        'computes estimated cost when reported cost is absent, charging cached tokens at input price',
        () {
      var ledger = RemoteUsageLedger.empty;
      ledger = RemoteUsageCalculator.recordCall(
        ledger,
        RemoteUsageRecord(
          providerId: 'openai',
          modelId: 'gpt-4o-mini',
          timestamp: DateTime(2026, 12, 10),
          usage: const RemoteUsage(
            promptTokens: 500000, // includes 200k cached tokens
            cachedTokens: 200000,
            completionTokens: 250000,
          ),
        ),
      );

      final summaries = RemoteUsageCalculator.summarizeMonth(
        ledger,
        '2026-12',
        providers: const [pricedProvider],
      );
      // 0.5M * $2 + 0.25M * $8 = $1.00 + $2.00 = $3.00 (no cached discount)
      expect(summaries.single.costKind, RemoteCostKind.estimated);
      expect(summaries.single.costUsd, closeTo(3.0, 1e-9));
    });

    test('shows no amount without reported cost or typed prices', () {
      var ledger = RemoteUsageLedger.empty;
      ledger = RemoteUsageCalculator.recordCall(
        ledger,
        RemoteUsageRecord(
          providerId: 'groq',
          modelId: 'llama',
          timestamp: DateTime(2026, 12, 10),
          usage: const RemoteUsage(
            promptTokens: 5000,
            completionTokens: 1000,
          ),
        ),
      );

      final summaries = RemoteUsageCalculator.summarizeMonth(
        ledger,
        '2026-12',
        providers: const [unpricedProvider],
      );
      expect(summaries.single.costKind, RemoteCostKind.none);
      expect(summaries.single.costUsd, isNull);
    });

    test(
        'tracks requests without usage and omits estimate when all lack counts',
        () {
      var ledger = RemoteUsageLedger.empty;
      for (var i = 0; i < 3; i++) {
        ledger = RemoteUsageCalculator.recordCall(
          ledger,
          RemoteUsageRecord(
            providerId: 'openai',
            modelId: 'gpt-4o-mini',
            timestamp: DateTime(2026, 12, 10),
            usage: null,
          ),
        );
      }

      final summaries = RemoteUsageCalculator.summarizeMonth(
        ledger,
        '2026-12',
        providers: const [pricedProvider],
      );
      expect(summaries.single.requests, 3);
      expect(summaries.single.requestsWithoutUsage, 3);
      expect(summaries.single.promptTokens, 0);
      expect(summaries.single.completionTokens, 0);
      expect(summaries.single.costKind, RemoteCostKind.none);
    });

    test('keeps at most 24 months', () {
      var ledger = RemoteUsageLedger.empty;
      for (var i = 0; i < 27; i++) {
        final year = 2024 + (i ~/ 12);
        final month = (i % 12) + 1;
        ledger = RemoteUsageCalculator.recordCall(
          ledger,
          RemoteUsageRecord(
            providerId: 'openai',
            modelId: 'gpt-4o-mini',
            timestamp: DateTime(year, month, 15),
            usage: const RemoteUsage(promptTokens: 10, completionTokens: 5),
          ),
        );
      }
      expect(ledger.sortedMonths, hasLength(24));
      expect(ledger.sortedMonths.first, '2026-03');
      expect(ledger.sortedMonths.last, '2024-04');
    });

    test('mergeLedgers takes larger number per cell and is idempotent', () {
      final local = RemoteUsageCalculator.recordCall(
        RemoteUsageLedger.empty,
        RemoteUsageRecord(
          providerId: 'openai',
          modelId: 'gpt-4o-mini',
          timestamp: DateTime(2026, 12, 1),
          usage: const RemoteUsage(
            promptTokens: 500,
            completionTokens: 100,
            reportedCostUsd: 0.05,
          ),
        ),
      );
      var backup = RemoteUsageCalculator.recordCall(
        RemoteUsageLedger.empty,
        RemoteUsageRecord(
          providerId: 'openai',
          modelId: 'gpt-4o-mini',
          timestamp: DateTime(2026, 12, 1),
          usage: const RemoteUsage(
            promptTokens: 300,
            completionTokens: 250,
            reportedCostUsd: 0.09,
          ),
        ),
      );
      backup = RemoteUsageCalculator.recordCall(
        backup,
        RemoteUsageRecord(
          providerId: 'openai',
          modelId: 'gpt-4o-mini',
          timestamp: DateTime(2026, 12, 2),
          usage: null,
        ),
      );

      final mergedOnce = RemoteUsageCalculator.mergeLedgers(local, backup);
      final mergedTwice =
          RemoteUsageCalculator.mergeLedgers(mergedOnce, backup);

      final bucket = mergedOnce.months['2026-12']!.single;
      expect(bucket.requests, 2);
      expect(bucket.requestsWithoutUsage, 1);
      expect(bucket.promptTokens, 500);
      expect(bucket.completionTokens, 250);
      expect(bucket.reportedCostUsd, closeTo(0.09, 1e-9));
      expect(mergedTwice.toJson(), mergedOnce.toJson());
    });
  });

  group('RemoteUsageLedgerStore serialized writes', () {
    test('concurrent record calls never lose a count', () async {
      final storage = _DelayedInMemoryStorage();
      final store = RemoteUsageLedgerStore(storage);

      await Future.wait([
        for (var i = 0; i < 10; i++)
          store.record(
            RemoteUsageRecord(
              providerId: 'openrouter',
              modelId: 'claude',
              timestamp: DateTime(2026, 12, 22),
              usage: const RemoteUsage(
                promptTokens: 100,
                completionTokens: 50,
                reportedCostUsd: 0.01,
              ),
            ),
          ),
      ]);

      final loaded = store.load();
      final bucket = loaded.months['2026-12']!.single;
      expect(bucket.requests, 10);
      expect(bucket.promptTokens, 1000);
      expect(bucket.completionTokens, 500);
      expect(bucket.reportedCostUsd, closeTo(0.10, 1e-9));

      await store.clear();
      expect(store.load().isEmpty, isTrue);
    });
  });
}
