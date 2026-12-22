import 'agent_models.dart';

/// One quota window of a coding agent's plan.
class AgentUsageLimit {
  const AgentUsageLimit({
    required this.id,
    required this.usedPercent,
    this.windowMinutes = 0,
    this.resetsAt,
  });

  final String id;
  final double usedPercent;
  final int windowMinutes;
  final DateTime? resetsAt;

  double get leftPercent => (100 - usedPercent).clamp(0, 100).toDouble();

  /// The window ended after this was read, so the number is out of date.
  bool hasReset(DateTime now) => resetsAt != null && !now.isBefore(resetsAt!);

  factory AgentUsageLimit.fromJson(Map<String, dynamic> json) =>
      AgentUsageLimit(
        id: json['id'] as String? ?? '',
        usedPercent: (json['usedPercent'] as num?)?.toDouble() ?? 0,
        windowMinutes: (json['windowMinutes'] as num?)?.toInt() ?? 0,
        resetsAt: DateTime.tryParse(json['resetsAt'] as String? ?? ''),
      );
}

/// Windows shared by the same models. [name] is empty for the whole plan.
class AgentUsageGroup {
  const AgentUsageGroup({
    this.name = '',
    this.models = const [],
    this.limits = const [],
  });

  final String name;
  final List<String> models;
  final List<AgentUsageLimit> limits;

  factory AgentUsageGroup.fromJson(Map<String, dynamic> json) =>
      AgentUsageGroup(
        name: json['name'] as String? ?? '',
        models: (json['models'] as List? ?? const [])
            .whereType<String>()
            .toList(growable: false),
        limits: _maps(json['limits']).map(AgentUsageLimit.fromJson).toList(),
      );
}

enum AgentLimitsState {
  ok,

  /// Signed in without a plan, for example with an API key.
  noPlan,

  /// The agent has no way to ask.
  notReported,
  signInRequired,
  error;

  static AgentLimitsState fromWire(String? raw) => switch (raw) {
        'ok' => ok,
        'no_plan' => noPlan,
        'sign_in_required' => signInRequired,
        'error' => error,
        _ => notReported,
      };
}

class AgentLimits {
  const AgentLimits({
    required this.engine,
    required this.name,
    required this.state,
    this.plan = '',
    this.groups = const [],
    this.error = '',
  });

  final CodeEngineKind engine;
  final String name;
  final AgentLimitsState state;
  final String plan;
  final List<AgentUsageGroup> groups;
  final String error;

  factory AgentLimits.fromJson(Map<String, dynamic> json) => AgentLimits(
        engine: CodeEngineKind.fromWire(json['id'] as String?),
        name: json['name'] as String? ?? '',
        state: AgentLimitsState.fromWire(json['state'] as String?),
        plan: json['plan'] as String? ?? '',
        groups: _maps(json['groups']).map(AgentUsageGroup.fromJson).toList(),
        error: json['error'] as String? ?? '',
      );
}

/// Tokens split the same way for every agent: [input] leaves out cached
/// tokens, [output] includes reasoning.
class TokenCounts {
  const TokenCounts({
    this.input = 0,
    this.output = 0,
    this.cached = 0,
  });

  final int input;
  final int output;
  final int cached;

  int get total => input + output + cached;

  TokenCounts operator +(TokenCounts other) => TokenCounts(
        input: input + other.input,
        output: output + other.output,
        cached: cached + other.cached,
      );
}

class ModelUsageDay {
  const ModelUsageDay({
    required this.engine,
    required this.model,
    required this.day,
    required this.tokens,
  });

  final CodeEngineKind engine;
  final String model;

  /// `yyyy-MM-dd` on the phone's calendar.
  final String day;
  final TokenCounts tokens;

  factory ModelUsageDay.fromJson(Map<String, dynamic> json) {
    int count(String key) => (json[key] as num?)?.toInt() ?? 0;
    return ModelUsageDay(
      engine: CodeEngineKind.fromWire(json['agent'] as String?),
      model: json['model'] as String? ?? '',
      day: json['day'] as String? ?? '',
      tokens: TokenCounts(
        // Writing to the cache is new input, so it counts as input.
        input: count('input') + count('cacheWrite'),
        output: count('output'),
        cached: count('cacheRead'),
      ),
    );
  }
}

class ModelUsage {
  const ModelUsage(this.model, this.tokens);
  final String model;
  final TokenCounts tokens;
}

class AgentTokenUsage {
  const AgentTokenUsage(this.engine, this.models);
  final CodeEngineKind engine;

  /// Most used first.
  final List<ModelUsage> models;

  TokenCounts get tokens =>
      models.fold(const TokenCounts(), (sum, m) => sum + m.tokens);
}

/// Everything the Usage page shows for one device, as last read from it.
class CodeUsageSnapshot {
  const CodeUsageSnapshot({
    this.agents = const [],
    this.limitsCheckedAt,
    this.days = const [],
    this.today = '',
    this.tokensCheckedAt,
    this.tokenErrors = const {},
  });

  final List<AgentLimits> agents;
  final DateTime? limitsCheckedAt;
  final List<ModelUsageDay> days;
  final String today;
  final DateTime? tokensCheckedAt;
  final Map<CodeEngineKind, String> tokenErrors;

  /// Builds a snapshot from the bridge's two replies, either of which can be
  /// missing.
  factory CodeUsageSnapshot.fromReplies({
    Map<String, dynamic>? limits,
    Map<String, dynamic>? tokens,
  }) =>
      CodeUsageSnapshot(
        agents: _maps(limits?['agents'])
            .map(AgentLimits.fromJson)
            .where((a) => a.engine.isCloudAgent)
            .toList(),
        limitsCheckedAt:
            DateTime.tryParse(limits?['checkedAt'] as String? ?? ''),
        days: _maps(tokens?['days']).map(ModelUsageDay.fromJson).toList(),
        today: tokens?['today'] as String? ?? '',
        tokensCheckedAt:
            DateTime.tryParse(tokens?['checkedAt'] as String? ?? ''),
        tokenErrors: {
          for (final e in (tokens?['errors'] as Map? ?? const {}).entries)
            CodeEngineKind.fromWire('${e.key}'): '${e.value}',
        },
      );

  /// The last [count] calendar days, oldest first, ending on [today].
  List<String> lastDays(int count) {
    final end = DateTime.tryParse('${today}T00:00:00Z');
    if (end == null) return const [];
    return [
      for (var i = count - 1; i >= 0; i--)
        end.subtract(Duration(days: i)).toIso8601String().substring(0, 10),
    ];
  }

  Map<String, TokenCounts> totalsByDay(int count) {
    final out = {for (final d in lastDays(count)) d: const TokenCounts()};
    for (final d in days) {
      final sum = out[d.day];
      if (sum != null) out[d.day] = sum + d.tokens;
    }
    return out;
  }

  /// Agents and their models over the last [count] days, most used first.
  List<AgentTokenUsage> byAgent(int count) {
    final wanted = lastDays(count).toSet();
    final sums = <CodeEngineKind, Map<String, TokenCounts>>{};
    for (final d in days) {
      if (!wanted.contains(d.day)) continue;
      final models = sums.putIfAbsent(d.engine, () => {});
      models[d.model] = (models[d.model] ?? const TokenCounts()) + d.tokens;
    }
    final out = [
      for (final agent in sums.entries)
        AgentTokenUsage(
          agent.key,
          [for (final m in agent.value.entries) ModelUsage(m.key, m.value)]
            ..sort((a, b) => b.tokens.total.compareTo(a.tokens.total)),
        ),
    ];
    return out..sort((a, b) => b.tokens.total.compareTo(a.tokens.total));
  }
}

Iterable<Map<String, dynamic>> _maps(Object? raw) =>
    (raw is List ? raw : const [])
        .whereType<Map>()
        .map(Map<String, dynamic>.from);
