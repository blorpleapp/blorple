import '../../../services/token_counter.dart';
import '../domain/lorebook.dart';

/// Result of running [LorebookTriggerEngine.evaluate] on a conversation turn.
class LorebookTriggerResult {
  /// Chosen entries in prompt insertion order (ascending `order`, so higher
  /// insertion order appears later in the prompt and wins).
  final List<LorebookEntry> entries;

  /// Total tokens used by [entries].
  final int totalTokens;

  /// Effective token budget applied for this evaluation.
  final int tokenBudget;

  const LorebookTriggerResult({
    this.entries = const [],
    this.totalTokens = 0,
    this.tokenBudget = 0,
  });

  static const LorebookTriggerResult empty = LorebookTriggerResult();

  bool get isEmpty => entries.isEmpty;
  bool get isNotEmpty => entries.isNotEmpty;

  /// Prompt text composed from [entries] only — entry titles/comments are
  /// never included.
  String get formattedContext => entries
      .map((entry) => entry.content.trim())
      .where((text) => text.isNotEmpty)
      .join('\n\n');
}

class _CandidateEntry {
  final LorebookEntry entry;
  final int effectiveScanDepth;
  final bool bookRecursive;
  final int stableIndex;

  const _CandidateEntry({
    required this.entry,
    required this.effectiveScanDepth,
    required this.bookRecursive,
    required this.stableIndex,
  });
}

class _GroupFrame {
  bool hasQuantifier = false;
  bool hasAlternation = false;
}

/// Pure-Dart SillyTavern-compatible lorebook trigger engine.
///
/// Rules:
/// - Keys are comma-separated and case-insensitive by default; `/pattern/flags`
///   is compiled as a regular expression.
/// - Untrusted regexes are bounded: pattern length <= 200, nested quantifiers
///   such as `(a+)+` rejected, invalid regexes skipped, and scanned text capped
///   to the most recent 4,000 characters.
/// - Optional secondary keys combine via AND ANY, AND ALL, NOT ANY, NOT ALL.
/// - `constant` entries always trigger.
/// - Higher `order` has higher budget priority and is inserted later in the
///   prompt so it wins.
/// - Token budget defaults to 25% of context: constant entries budgeted first,
///   then triggered entries by order.
/// - Recursion is off by default and capped at 2 steps when enabled.
/// - Entry titles (`comment`) are never sent to the model or scanned.
class LorebookTriggerEngine {
  static const int maxRegexPatternLength = 200;
  static const int maxRegexScanChars = 4000;
  static const int maxRecursionSteps = 2;

  static final RegExp _startsWord = RegExp(r'^[A-Za-z0-9_]');
  static final RegExp _endsWord = RegExp(r'[A-Za-z0-9_]$');
  static final RegExp _validFlags = RegExp(r'^[imsugx]*$');

  const LorebookTriggerEngine();

  /// Splits comma-separated keys while preserving commas inside `/pattern/flags`
  /// regex quantifiers such as `/foo{1,3}/i`.
  static List<String> splitKeys(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const [];
    if (isRegexKey(trimmed) && !_containsCommaOutsideRegex(trimmed)) {
      return [trimmed];
    }
    final out = <String>[];
    final current = StringBuffer();
    var inRegex = false;
    var inCharClass = false;
    var escaped = false;

    for (var i = 0; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (inRegex) {
        current.write(ch);
        if (escaped) {
          escaped = false;
          continue;
        }
        if (ch == r'\') {
          escaped = true;
          continue;
        }
        if (ch == '[' && !inCharClass) {
          inCharClass = true;
          continue;
        }
        if (ch == ']' && inCharClass) {
          inCharClass = false;
          continue;
        }
        if (ch == '/' && !inCharClass) {
          inRegex = false;
        }
        continue;
      }

      if (ch == ',') {
        final token = current.toString().trim();
        if (token.isNotEmpty) out.add(token);
        current.clear();
        continue;
      }

      if (ch == '/' && current.toString().trim().isEmpty) {
        inRegex = true;
      }
      current.write(ch);
    }

    final tail = current.toString().trim();
    if (tail.isNotEmpty) out.add(tail);
    return out;
  }

  static bool _containsCommaOutsideRegex(String key) {
    final parsed = _extractRegexParts(key);
    return parsed == null;
  }

  /// Returns `(pattern, flags)` if [key] is a single `/pattern/flags` regex
  /// literal (scanning forward so comma-separated regex lists like
  /// `/foo/i, /bar/i` are not misread as one regex).
  static ({String pattern, String flags})? _extractRegexParts(String key) {
    final trimmed = key.trim();
    if (trimmed.length < 3 || !trimmed.startsWith('/')) return null;
    var closing = -1;
    var inCharClass = false;
    var escaped = false;
    for (var i = 1; i < trimmed.length; i++) {
      final ch = trimmed[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\') {
        escaped = true;
        continue;
      }
      if (ch == '[' && !inCharClass) {
        inCharClass = true;
        continue;
      }
      if (ch == ']' && inCharClass) {
        inCharClass = false;
        continue;
      }
      if (ch == '/' && !inCharClass) {
        closing = i;
        break;
      }
    }
    if (closing <= 1) return null;
    final flags = trimmed.substring(closing + 1);
    if (!_validFlags.hasMatch(flags)) return null;
    return (pattern: trimmed.substring(1, closing), flags: flags);
  }

  /// True when [key] uses `/pattern/flags` regex notation.
  static bool isRegexKey(String key) => _extractRegexParts(key) != null;

  /// Static safety check for untrusted regular expressions from imported files.
  ///
  /// Rejects patterns longer than [maxRegexPatternLength], backreferences,
  /// adjacent stacked quantifiers, and nested quantifiers such as `(a+)+` or
  /// `(a|aa)+` that can trigger catastrophic backtracking.
  static bool isSafeRegexPattern(String pattern) {
    if (pattern.isEmpty || pattern.length > maxRegexPatternLength) {
      return false;
    }

    final stack = <_GroupFrame>[];
    var inCharClass = false;
    var prevWasQuantifier = false;
    var justClosedGroupWithInnerQuantifier = false;
    var justClosedGroupWithAlternation = false;

    // Helper: parses `{m}` or `{m,n}` starting at index `i`.
    // Returns `(endIndex, isRepeating)` or null if not a valid quantifier brace.
    ({int end, bool repeating})? parseBraceQuantifier(int start) {
      if (start >= pattern.length || pattern[start] != '{') return null;
      var j = start + 1;
      final minBuf = StringBuffer();
      while (j < pattern.length && _isDigit(pattern[j])) {
        minBuf.write(pattern[j]);
        j++;
      }
      if (minBuf.isEmpty) return null;
      final minVal = int.tryParse(minBuf.toString()) ?? 0;
      if (j < pattern.length && pattern[j] == '}') {
        return (end: j, repeating: minVal > 1);
      }
      if (j < pattern.length && pattern[j] == ',') {
        j++;
        final maxBuf = StringBuffer();
        while (j < pattern.length && _isDigit(pattern[j])) {
          maxBuf.write(pattern[j]);
          j++;
        }
        if (j < pattern.length && pattern[j] == '}') {
          if (maxBuf.isEmpty) {
            return (end: j, repeating: true); // `{m,}` unbounded
          }
          final maxVal = int.tryParse(maxBuf.toString()) ?? 0;
          return (end: j, repeating: maxVal > 1);
        }
      }
      return null;
    }

    for (var i = 0; i < pattern.length; i++) {
      final ch = pattern[i];
      if (ch == r'\') {
        if (i + 1 >= pattern.length) return false;
        final next = pattern[i + 1];
        // Reject numeric and named backreferences outside character classes.
        if (!inCharClass && (_isDigit(next) && next != '0' || next == 'k')) {
          return false;
        }
        i++;
        prevWasQuantifier = false;
        justClosedGroupWithInnerQuantifier = false;
        justClosedGroupWithAlternation = false;
        continue;
      }

      if (inCharClass) {
        if (ch == ']') {
          inCharClass = false;
          prevWasQuantifier = false;
        }
        continue;
      }

      if (ch == '[') {
        inCharClass = true;
        prevWasQuantifier = false;
        justClosedGroupWithInnerQuantifier = false;
        justClosedGroupWithAlternation = false;
        continue;
      }

      if (ch == '(') {
        stack.add(_GroupFrame());
        prevWasQuantifier = false;
        justClosedGroupWithInnerQuantifier = false;
        justClosedGroupWithAlternation = false;
        continue;
      }

      if (ch == ')') {
        if (stack.isEmpty) return false;
        final closed = stack.removeLast();
        justClosedGroupWithInnerQuantifier = closed.hasQuantifier;
        justClosedGroupWithAlternation = closed.hasAlternation;
        if (stack.isNotEmpty) {
          if (closed.hasQuantifier) stack.last.hasQuantifier = true;
        }
        prevWasQuantifier = false;
        continue;
      }

      if (ch == '|') {
        if (stack.isNotEmpty) {
          stack.last.hasAlternation = true;
        }
        prevWasQuantifier = false;
        justClosedGroupWithInnerQuantifier = false;
        justClosedGroupWithAlternation = false;
        continue;
      }

      // Lazy modifier `?` immediately after a quantifier is safe.
      if (ch == '?' && prevWasQuantifier) {
        prevWasQuantifier = false;
        justClosedGroupWithInnerQuantifier = false;
        justClosedGroupWithAlternation = false;
        continue;
      }

      var isRepeating = false;
      var isQuantifier = false;
      if (ch == '+' || ch == '*') {
        isQuantifier = true;
        isRepeating = true;
      } else if (ch == '?') {
        isQuantifier = true;
        isRepeating = false;
      } else if (ch == '{') {
        final brace = parseBraceQuantifier(i);
        if (brace != null) {
          isQuantifier = true;
          isRepeating = brace.repeating;
          i = brace.end;
        }
      }

      if (isQuantifier) {
        // Adjacent quantifiers like `a++`, `a+*`, `a{1,3}+`.
        if (prevWasQuantifier) return false;
        // Quantifying a group that already contains a quantifier or alternation
        // (e.g. `(a+)+`, `([a-z]*)+`, `(a|aa)+`).
        if (isRepeating &&
            (justClosedGroupWithInnerQuantifier ||
                justClosedGroupWithAlternation)) {
          return false;
        }
        if (isRepeating && stack.isNotEmpty) {
          stack.last.hasQuantifier = true;
        }
        prevWasQuantifier = true;
        justClosedGroupWithInnerQuantifier = false;
        justClosedGroupWithAlternation = false;
        continue;
      }

      prevWasQuantifier = false;
      justClosedGroupWithInnerQuantifier = false;
      justClosedGroupWithAlternation = false;
    }

    return !inCharClass && stack.isEmpty;
  }

  static bool _isDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 0x30 && code <= 0x39;
  }

  /// Compiles a `/pattern/flags` key if it passes safety checks and is valid
  /// Dart [RegExp] syntax; otherwise returns `null`.
  static RegExp? tryCompileSafeRegex(String key) {
    final parts = _extractRegexParts(key);
    if (parts == null) return null;
    if (!isSafeRegexPattern(parts.pattern)) return null;
    try {
      return RegExp(
        parts.pattern,
        caseSensitive: !parts.flags.contains('i'),
        multiLine: parts.flags.contains('m'),
        dotAll: parts.flags.contains('s'),
        unicode: parts.flags.contains('u'),
      );
    } on FormatException {
      return null;
    }
  }

  /// Evaluates a single key against [text].
  static bool matchesKey(
    String key,
    String text, {
    required bool caseSensitive,
    required bool matchWholeWords,
  }) {
    final trimmed = key.trim();
    if (trimmed.isEmpty || text.isEmpty) return false;

    if (isRegexKey(trimmed)) {
      final regex = tryCompileSafeRegex(trimmed);
      if (regex == null) return false;
      final capped = text.length > maxRegexScanChars
          ? text.substring(text.length - maxRegexScanChars)
          : text;
      return regex.hasMatch(capped);
    }

    if (!matchWholeWords) {
      return caseSensitive
          ? text.contains(trimmed)
          : text.toLowerCase().contains(trimmed.toLowerCase());
    }

    final startsWord = _startsWord.hasMatch(trimmed);
    final endsWord = _endsWord.hasMatch(trimmed);
    final pattern = '${startsWord ? r'(?<![A-Za-z0-9_])' : ''}'
        '${RegExp.escape(trimmed)}'
        '${endsWord ? r'(?![A-Za-z0-9_])' : ''}';
    return RegExp(pattern, caseSensitive: caseSensitive).hasMatch(text);
  }

  static bool _entryMatchesText(LorebookEntry entry, String text) {
    final primaryKeys = _expandedKeys(entry.keys);
    if (primaryKeys.isEmpty) return false;

    final primaryHit = primaryKeys.any(
      (k) => matchesKey(
        k,
        text,
        caseSensitive: entry.caseSensitive,
        matchWholeWords: entry.matchWholeWords,
      ),
    );
    if (!primaryHit) return false;

    final secondaryKeys = _expandedKeys(entry.secondaryKeys);
    if (secondaryKeys.isEmpty) return true;

    bool matches(String k) => matchesKey(
          k,
          text,
          caseSensitive: entry.caseSensitive,
          matchWholeWords: entry.matchWholeWords,
        );

    return switch (entry.selectiveLogic) {
      LorebookSelectiveLogic.andAny => secondaryKeys.any(matches),
      LorebookSelectiveLogic.andAll => secondaryKeys.every(matches),
      LorebookSelectiveLogic.notAny => !secondaryKeys.any(matches),
      LorebookSelectiveLogic.notAll => !secondaryKeys.every(matches),
    };
  }

  static List<String> _expandedKeys(List<String> keys) {
    final out = <String>[];
    for (final raw in keys) {
      out.addAll(splitKeys(raw));
    }
    return out;
  }

  /// Evaluates [books] against [recentMessages] under [contextWindowTokens].
  LorebookTriggerResult evaluate({
    required List<Lorebook> books,
    required List<String> recentMessages,
    required int contextWindowTokens,
    int Function(String text)? tokenCounter,
    int? tokenBudgetOverride,
  }) {
    final activeBooks = [
      for (final book in books)
        if (book.enabled) book,
    ];
    if (activeBooks.isEmpty) return LorebookTriggerResult.empty;

    final countTokens =
        tokenCounter ?? (String text) => TokenCounter.estimateText(text);

    var maxBudgetPercent = Lorebook.defaultBudgetPercent;
    var hasBookBudget = false;
    final candidates = <_CandidateEntry>[];
    var stableIndex = 0;

    for (final book in activeBooks) {
      if (!hasBookBudget || book.budgetPercent > maxBudgetPercent) {
        maxBudgetPercent = book.budgetPercent;
        hasBookBudget = true;
      }
      for (final entry in book.entries) {
        if (!entry.enabled) continue;
        if (entry.content.trim().isEmpty) continue;
        candidates.add(
          _CandidateEntry(
            entry: entry,
            effectiveScanDepth: entry.scanDepth ?? book.scanDepth,
            bookRecursive: book.recursive,
            stableIndex: stableIndex++,
          ),
        );
      }
    }

    if (candidates.isEmpty) return LorebookTriggerResult.empty;

    final budget = tokenBudgetOverride ??
        (contextWindowTokens * (maxBudgetPercent.clamp(1, 100) / 100.0))
            .floor();
    if (budget <= 0) {
      return LorebookTriggerResult(tokenBudget: budget < 0 ? 0 : budget);
    }

    // Cache recent message haystacks by scan depth.
    final haystacks = <int, String>{};
    String haystackFor(int depth) {
      return haystacks.putIfAbsent(depth, () {
        if (depth <= 0 || recentMessages.isEmpty) return '';
        final start =
            recentMessages.length > depth ? recentMessages.length - depth : 0;
        return recentMessages.sublist(start).join('\n');
      });
    }

    // Step 0: constant entries + initial message scan.
    final triggered = <int, _CandidateEntry>{};
    final newlyTriggered = <_CandidateEntry>[];

    for (final candidate in candidates) {
      if (candidate.entry.constant) {
        triggered[candidate.stableIndex] = candidate;
        newlyTriggered.add(candidate);
        continue;
      }
      final text = haystackFor(candidate.effectiveScanDepth);
      if (text.isNotEmpty && _entryMatchesText(candidate.entry, text)) {
        triggered[candidate.stableIndex] = candidate;
        newlyTriggered.add(candidate);
      }
    }

    // Optional recursion (max 2 steps), scanning only matched entry contents
    // (never titles/comments).
    var frontier = newlyTriggered;
    for (var step = 0;
        step < maxRecursionSteps && frontier.isNotEmpty;
        step++) {
      final recursionText = frontier
          .map((c) => c.entry.content.trim())
          .where((s) => s.isNotEmpty)
          .join('\n');
      if (recursionText.isEmpty) break;
      final nextFrontier = <_CandidateEntry>[];
      for (final candidate in candidates) {
        if (!candidate.bookRecursive) continue;
        if (triggered.containsKey(candidate.stableIndex)) continue;
        if (_entryMatchesText(candidate.entry, recursionText)) {
          triggered[candidate.stableIndex] = candidate;
          nextFrontier.add(candidate);
        }
      }
      frontier = nextFrontier;
    }

    if (triggered.isEmpty) {
      return LorebookTriggerResult(tokenBudget: budget);
    }

    // Budget priority: constant entries first, then by higher order.
    final constants = [
      for (final c in triggered.values)
        if (c.entry.constant) c,
    ]..sort((a, b) {
        final cmp = b.entry.order.compareTo(a.entry.order);
        return cmp != 0 ? cmp : a.stableIndex.compareTo(b.stableIndex);
      });

    final nonConstants = [
      for (final c in triggered.values)
        if (!c.entry.constant) c,
    ]..sort((a, b) {
        final cmp = b.entry.order.compareTo(a.entry.order);
        return cmp != 0 ? cmp : a.stableIndex.compareTo(b.stableIndex);
      });

    final chosen = <_CandidateEntry>[];
    var usedTokens = 0;
    for (final candidate in [...constants, ...nonConstants]) {
      final cost = countTokens(candidate.entry.content.trim());
      if (usedTokens + cost <= budget) {
        chosen.add(candidate);
        usedTokens += cost;
      }
    }

    // Prompt insertion order: ascending `order` so higher order goes later in
    // the prompt and wins.
    chosen.sort((a, b) {
      final cmp = a.entry.order.compareTo(b.entry.order);
      return cmp != 0 ? cmp : a.stableIndex.compareTo(b.stableIndex);
    });

    return LorebookTriggerResult(
      entries: List.unmodifiable([for (final c in chosen) c.entry]),
      totalTokens: usedTokens,
      tokenBudget: budget,
    );
  }
}
