import 'dart:convert';

const double minTtsSpeed = 0.5;
const double maxTtsSpeed = 2.0;
const double defaultTtsSpeed = 1.0;

/// Clamps a user-facing speech speed multiplier to the supported 0.5x–2.0x
/// range.
double clampTtsSpeed(double speed) {
  if (!speed.isFinite) return defaultTtsSpeed;
  return speed.clamp(minTtsSpeed, maxTtsSpeed).toDouble();
}

/// Maps a user-facing speech speed multiplier (0.5x–2.0x, normal = 1.0x) to
/// Android `flutter_tts`'s speech rate where `0.5` is normal speed.
double androidFlutterTtsRate(double speedMultiplier) {
  final clamped = clampTtsSpeed(speedMultiplier);
  return (clamped * 0.5).clamp(0.25, 1.0).toDouble();
}

/// Picks a language code from the dominant non-Latin script in [text]:
/// Hangul -> `'ko'`, Kana -> `'ja'`, Han -> `'zh'`, Devanagari -> `'hi'`.
/// Returns `null` for Latin or other scripts so the TTS engine uses its own
/// default instead of forcing `en-US`.
String? detectLanguageFromScript(String text) {
  var hangul = 0;
  var kana = 0;
  var han = 0;
  var devanagari = 0;

  for (final rune in text.runes) {
    if ((rune >= 0xAC00 && rune <= 0xD7AF) ||
        (rune >= 0x1100 && rune <= 0x11FF) ||
        (rune >= 0x3130 && rune <= 0x318F) ||
        (rune >= 0xA960 && rune <= 0xA97F) ||
        (rune >= 0xD7B0 && rune <= 0xD7FF)) {
      hangul++;
    } else if ((rune >= 0x3040 && rune <= 0x309F) ||
        (rune >= 0x30A0 && rune <= 0x30FF) ||
        (rune >= 0x31F0 && rune <= 0x31FF) ||
        (rune >= 0xFF66 && rune <= 0xFF9D)) {
      kana++;
    } else if ((rune >= 0x0900 && rune <= 0x097F) ||
        (rune >= 0xA8E0 && rune <= 0xA8FF)) {
      devanagari++;
    } else if ((rune >= 0x4E00 && rune <= 0x9FFF) ||
        (rune >= 0x3400 && rune <= 0x4DBF) ||
        (rune >= 0xF900 && rune <= 0xFAFF)) {
      han++;
    }
  }

  if (hangul == 0 && kana == 0 && han == 0 && devanagari == 0) {
    return null;
  }

  // Japanese text mixes Kana with Kanji (Han); any Kana alongside Han means
  // Japanese rather than Chinese.
  if (kana > 0 && (kana + han) >= hangul && (kana + han) >= devanagari) {
    return 'ja';
  }
  if (hangul >= devanagari && hangul >= han && hangul > 0) {
    return 'ko';
  }
  if (devanagari >= han && devanagari > 0) {
    return 'hi';
  }
  if (han > 0) {
    return 'zh';
  }
  return null;
}

final RegExp _fencedBacktickBlock = RegExp(r'```[\s\S]*?```');
final RegExp _fencedTildeBlock = RegExp(r'~~~[\s\S]*?~~~');
final RegExp _unclosedFence = RegExp(r'(?:```|~~~)[\s\S]*$');
final RegExp _tableSeparatorLine = RegExp(
  r'^\s*\|?\s*:?-{3,}:?\s*(?:\|\s*:?-{3,}:?\s*)+\|?\s*$|^\s*\|\s*:?-{3,}:?\s*\|\s*$',
);
final RegExp _markdownImageInline = RegExp(r'!\[[^\]]*\]\([^\)]*\)');
final RegExp _markdownImageRef = RegExp(r'!\[[^\]]*\]\[[^\]]*\]');
final RegExp _markdownLinkInline = RegExp(r'\[([^\]]+)\]\([^\)]*\)');
final RegExp _markdownLinkRef = RegExp(r'\[([^\]]+)\]\[[^\]]*\]');
final RegExp _markdownLinkDefLine = RegExp(r'^\s*\[[^\]]+\]:\s*\S+.*$');
final RegExp _citationMarker = RegExp(
  r'\[\s*(?:source\s*)?\d+(?:\s*,\s*(?:source\s*)?\d+)*\s*\]|【\s*\d+(?:\s*,\s*\d+)*\s*】',
  caseSensitive: false,
);
final RegExp _rawUrl = RegExp(
  r'<\s*(?:https?://|www\.|mailto:)[^>]+>|\b(?:https?://|www\.)[^\s<>()]+',
  caseSensitive: false,
);
final RegExp _horizontalRule = RegExp(r'^\s*(?:[-*_]\s*){3,}$');
final RegExp _headingPrefix = RegExp(r'^\s*#{1,6}\s+');
final RegExp _headingTrailing = RegExp(r'\s+#+\s*$');
final RegExp _blockquotePrefix = RegExp(r'^(?:\s*>\s*)+');
final RegExp _unorderedListPrefix = RegExp(r'^\s*[-*+•]\s+');
final RegExp _orderedListPrefix = RegExp(r'^\s*\d+[.)]\s+');
final RegExp _taskListPrefix = RegExp(r'^\s*\[[ xX]\]\s+');
final RegExp _emphasisUnderscore =
    RegExp(r'(^|[\s(])_+([^_\s][^_]*?)_+($|[\s.,!?;:)])');
final RegExp _inlineCodeBackticks = RegExp(r'`+');
final RegExp _boldItalicStars = RegExp(r'\*{1,3}(?=\S)|(?<=\S)\*{1,3}|~~');
final RegExp _spaceBeforePunct = RegExp(r'\s+([.,!?;:])');
final RegExp _multiSpaces = RegExp(r'[ \t]{2,}');

/// Cleans Markdown reply text for speech synthesis.
///
/// Skips fenced code blocks, Markdown tables, images, raw URLs, and citation
/// markers. Preserves link text, list items, headings, and in-word hyphens
/// (for example "well-known").
String cleanTextForSpeech(String text) {
  if (text.trim().isEmpty) return '';

  // 1. Strip fenced code blocks before line-level parsing.
  var working = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  working = working.replaceAll(_fencedBacktickBlock, '\n');
  working = working.replaceAll(_fencedTildeBlock, '\n');
  working = working.replaceAll(_unclosedFence, '');

  // 2. Skip Markdown tables (header + separator + contiguous pipe rows) and
  //    reference link definitions / horizontal rules.
  final rawLines = working.split('\n');
  final skip = List<bool>.filled(rawLines.length, false);
  for (var i = 0; i < rawLines.length; i++) {
    if (_tableSeparatorLine.hasMatch(rawLines[i])) {
      skip[i] = true;
      if (i > 0 && rawLines[i - 1].contains('|')) {
        skip[i - 1] = true;
      }
      var j = i + 1;
      while (j < rawLines.length &&
          rawLines[j].trim().isNotEmpty &&
          rawLines[j].contains('|')) {
        skip[j] = true;
        j++;
      }
      i = j - 1;
    }
  }

  final cleanedLines = <String>[];
  for (var i = 0; i < rawLines.length; i++) {
    if (skip[i]) continue;
    var line = rawLines[i];
    if (_horizontalRule.hasMatch(line) || _markdownLinkDefLine.hasMatch(line)) {
      continue;
    }

    // 3. Remove images first so their `!` prefix never lingers as link text.
    line = line.replaceAll(_markdownImageInline, '');
    line = line.replaceAll(_markdownImageRef, '');

    // 4. Replace links with their readable label.
    line = line.replaceAllMapped(_markdownLinkInline, (m) => m.group(1) ?? '');
    line = line.replaceAllMapped(_markdownLinkRef, (m) => m.group(1) ?? '');

    // 5. Remove citation markers such as [1], [1, 2], [Source 1].
    line = line.replaceAll(_citationMarker, '');

    // 6. Remove raw URLs while keeping trailing sentence punctuation.
    line = line.replaceAllMapped(_rawUrl, (m) {
      final token = m.group(0) ?? '';
      if (token.startsWith('<') && token.endsWith('>')) return '';
      if (token.isNotEmpty) {
        final last = token[token.length - 1];
        if ('.!?,;:'.contains(last)) {
          return last;
        }
      }
      return '';
    });

    // 7. Strip block prefixes: blockquotes, headings, list markers, tasks.
    line = line.replaceFirst(_blockquotePrefix, '');
    if (_headingPrefix.hasMatch(line)) {
      line = line.replaceFirst(_headingPrefix, '');
      line = line.replaceFirst(_headingTrailing, '');
    }
    line = line.replaceFirst(_unorderedListPrefix, '');
    line = line.replaceFirst(_orderedListPrefix, '');
    line = line.replaceFirst(_taskListPrefix, '');

    // 8. Strip inline formatting without touching hyphens inside words.
    line = line.replaceAll(_inlineCodeBackticks, '');
    line = line.replaceAll(_boldItalicStars, '');
    // Run twice to catch nested `_italic_` / `__bold__`.
    for (var pass = 0; pass < 2; pass++) {
      line = line.replaceAllMapped(
        _emphasisUnderscore,
        (m) => '${m.group(1) ?? ''}${m.group(2) ?? ''}${m.group(3) ?? ''}',
      );
    }

    line = line.replaceAll(_multiSpaces, ' ');
    line = line.replaceAllMapped(_spaceBeforePunct, (m) => m.group(1)!);
    line = line.trim();
    if (line.isNotEmpty) {
      // Drop lines that collapsed to lone punctuation after URL/image removal.
      if (!RegExp(r'^[\p{P}\p{S}\s]+$', unicode: true).hasMatch(line)) {
        cleanedLines.add(line);
      }
    }
  }

  return cleanedLines.join('\n').trim();
}

/// Incremental sentence splitter for streaming text-to-speech.
///
/// Emits complete sentences as chunks arrive, keeping abbreviations, decimals,
/// ordered list markers (`1.`), and CJK full stops intact. Fenced code blocks
/// are skipped when [skipCodeBlocks] is true.
class SentenceSplitter {
  SentenceSplitter({this.skipCodeBlocks = true});

  final bool skipCodeBlocks;
  String _buffer = '';
  bool _inCodeBlock = false;
  String _codeFence = '';

  static const Set<String> _abbreviations = {
    'mr',
    'mrs',
    'ms',
    'dr',
    'prof',
    'sr',
    'jr',
    'st',
    'vs',
    'etc',
    'e.g',
    'i.e',
    'fig',
    'no',
    'inc',
    'ltd',
    'corp',
    'jan',
    'feb',
    'mar',
    'apr',
    'jun',
    'jul',
    'aug',
    'sep',
    'sept',
    'oct',
    'nov',
    'dec',
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
    'u.s',
    'u.k',
    'u.s.a',
    'a.m',
    'p.m',
    'mt',
    'ave',
    'blvd',
    'rd',
    'dept',
    'est',
    'approx',
  };

  /// Splits a complete string into sentences in one call.
  static List<String> splitAll(String text, {bool skipCodeBlocks = true}) {
    final splitter = SentenceSplitter(skipCodeBlocks: skipCodeBlocks);
    return [...splitter.addChunk(text), ...splitter.flush()];
  }

  /// Appends [chunk] and returns any newly completed sentences.
  List<String> addChunk(String chunk) {
    if (chunk.isEmpty) return const [];
    _buffer += chunk.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    return _drain(flush: false);
  }

  /// Emits any remaining buffered text at the end of a reply and resets state.
  List<String> flush() {
    final out = _drain(flush: true);
    reset();
    return out;
  }

  void reset() {
    _buffer = '';
    _inCodeBlock = false;
    _codeFence = '';
  }

  List<String> _drain({required bool flush}) {
    final emitted = <String>[];

    while (_buffer.isNotEmpty) {
      if (skipCodeBlocks) {
        if (_inCodeBlock) {
          final closeIdx = _findClosingFence(_buffer, _codeFence);
          if (closeIdx < 0) {
            // Keep at most the last line so a split closing fence is detected.
            final lastNl = _buffer.lastIndexOf('\n');
            if (lastNl >= 0) {
              _buffer = _buffer.substring(lastNl + 1);
            }
            if (flush) _buffer = '';
            break;
          }
          var after = closeIdx + _codeFence.length;
          while (after < _buffer.length && _buffer[after] != '\n') {
            after++;
          }
          if (after < _buffer.length && _buffer[after] == '\n') after++;
          _buffer = _buffer.substring(after);
          _inCodeBlock = false;
          _codeFence = '';
          continue;
        }

        final open = _findOpeningFence(_buffer);
        if (open != null) {
          final before = _buffer.substring(0, open.start);
          if (before.trim().isNotEmpty) {
            final nested = SentenceSplitter(skipCodeBlocks: false);
            emitted.addAll(nested.addChunk(before));
            emitted.addAll(nested.flush());
          }
          var after = open.end;
          while (after < _buffer.length && _buffer[after] != '\n') {
            after++;
          }
          if (after < _buffer.length && _buffer[after] == '\n') after++;
          _buffer = _buffer.substring(after);
          _inCodeBlock = true;
          _codeFence = open.fence;
          continue;
        }
      }

      final splitAt = _findNextBoundary(_buffer);
      if (splitAt == null) {
        if (flush) {
          final tail = _buffer.trim();
          if (tail.isNotEmpty) emitted.add(tail);
          _buffer = '';
        }
        break;
      }

      final sentence = _buffer.substring(0, splitAt).trim();
      _buffer = _buffer.substring(splitAt).trimLeft();
      if (sentence.isNotEmpty) {
        emitted.add(sentence);
      }
    }

    return emitted;
  }

  static ({int start, int end, String fence})? _findOpeningFence(String text) {
    final match = RegExp(r'(^|\n)[ \t]*(```|~~~)').firstMatch(text);
    if (match == null) return null;
    final fence = match.group(2)!;
    final fenceStart = match.start + (match.group(1)!.length);
    // Wait until a newline follows the opening fence line (or we have enough
    // characters) so we don't misclassify an incomplete chunk.
    return (start: fenceStart, end: match.end, fence: fence);
  }

  static int _findClosingFence(String text, String fence) {
    final match = RegExp('(^|\\n)[ \\t]*${RegExp.escape(fence)}').firstMatch(
      text,
    );
    if (match == null) return -1;
    return match.start + match.group(1)!.length;
  }

  static int? _findNextBoundary(String text) {
    final len = text.length;
    var inTableRow = text.trimLeft().startsWith('|');
    for (var i = 0; i < len; i++) {
      final ch = text[i];
      if (ch == '\n') inTableRow = text.substring(i).trimLeft().startsWith('|');

      // Paragraph break (\n\n) ends headings / blocks without punctuation.
      if (ch == '\n' && i + 1 < len && text[i + 1] == '\n') {
        if (text.substring(0, i).trim().isNotEmpty) {
          return i + 2;
        }
      }

      // A table is skipped as a whole, so it must not be cut into sentences.
      if (inTableRow) continue;

      // CJK full stops and Devanagari danda do not need trailing whitespace.
      if (ch == '。' || ch == '！' || ch == '？' || ch == '।' || ch == '॥') {
        var end = i + 1;
        while (end < len && _isClosingQuoteOrBracket(text[end])) {
          end++;
        }
        return end;
      }

      if (ch == '.' || ch == '!' || ch == '?') {
        // Consume runs such as `...`, `?!`, `!!`.
        var punctEnd = i;
        while (punctEnd + 1 < len &&
            (text[punctEnd + 1] == '.' ||
                text[punctEnd + 1] == '!' ||
                text[punctEnd + 1] == '?')) {
          punctEnd++;
        }
        final isSinglePeriod = ch == '.' && punctEnd == i;

        var closeEnd = punctEnd + 1;
        while (closeEnd < len && _isClosingQuoteOrBracket(text[closeEnd])) {
          closeEnd++;
        }

        // Wait for whitespace after Western punctuation so decimals (`3.14`),
        // URLs (`example.com`), and split chunks (`Hello.` + `..`) are safe.
        if (closeEnd >= len || !_isWhitespace(text[closeEnd])) {
          i = punctEnd;
          continue;
        }

        if (isSinglePeriod && _isNonBoundaryPeriod(text, i)) {
          i = punctEnd;
          continue;
        }

        return closeEnd;
      }
    }
    return null;
  }

  static bool _isClosingQuoteOrBracket(String ch) =>
      ch == '"' ||
      ch == "'" ||
      ch == ')' ||
      ch == ']' ||
      ch == '”' ||
      ch == '’' ||
      ch == '」' ||
      ch == '』' ||
      ch == '）';

  static bool _isWhitespace(String ch) =>
      ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r';

  static bool _isNonBoundaryPeriod(String text, int periodIndex) {
    final before = text.substring(0, periodIndex);

    // 1. Ordered list marker at start of buffer or start of line: `1. `, `12. `
    final lastNewline = before.lastIndexOf('\n');
    final linePrefix =
        (lastNewline < 0 ? before : before.substring(lastNewline + 1))
            .trimLeft();
    if (RegExp(r'^\d+$').hasMatch(linePrefix)) {
      return true;
    }

    // 2. Decimal or version number where a digit immediately precedes and
    //    follows (already guarded by whitespace check, kept for clarity).
    if (periodIndex + 1 < text.length &&
        _isAsciiDigit(text[periodIndex + 1]) &&
        before.isNotEmpty &&
        _isAsciiDigit(before[before.length - 1])) {
      return true;
    }

    // 3. Extract the word token immediately preceding the period.
    var wordStart = periodIndex - 1;
    while (wordStart >= 0 &&
        !_isWhitespace(text[wordStart]) &&
        !'(["\'“‘'.contains(text[wordStart])) {
      wordStart--;
    }
    final token = text.substring(wordStart + 1, periodIndex);
    if (token.isEmpty) return false;

    final lower = token.toLowerCase();
    if (_abbreviations.contains(lower)) return true;

    // Single ASCII letter initial (e.g. `J. K. Rowling`, `A. Smith`).
    if (token.length == 1 && RegExp(r'^[A-Za-z]$').hasMatch(token)) {
      return true;
    }

    // Multi-period abbreviations such as `e.g.`, `i.e.`, `U.S.A.`, `Ph.D.`.
    if (token.contains('.') &&
        RegExp(r'^[A-Za-z]+(?:\.[A-Za-z]+)+$').hasMatch(token)) {
      return true;
    }

    return false;
  }

  static bool _isAsciiDigit(String ch) {
    final unit = ch.codeUnitAt(0);
    return unit >= 0x30 && unit <= 0x39;
  }
}

/// One system TTS voice reported by `flutter_tts`.
class SystemTtsVoice {
  final String name;
  final String locale;
  final bool networkRequired;

  const SystemTtsVoice({
    required this.name,
    required this.locale,
    this.networkRequired = false,
  });

  /// Two-letter (or primary) language subtag in lowercase, e.g. `'en'` from
  /// `'en-US'` or `'zh'` from `'zh_CN'`.
  String get languageCode {
    final parts = locale.split(RegExp(r'[-_]'));
    return parts.first.toLowerCase();
  }

  /// Parses a single map returned by `FlutterTts.getVoices`.
  static SystemTtsVoice? fromPlatformMap(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name']?.toString().trim() ?? '';
    final locale = raw['locale']?.toString().trim() ?? '';
    if (name.isEmpty || locale.isEmpty) return null;
    final netRaw = raw['network_required'] ?? raw['networkRequired'];
    final networkRequired = _parseBoolFlag(netRaw);
    return SystemTtsVoice(
      name: name,
      locale: locale,
      networkRequired: networkRequired,
    );
  }

  static bool _parseBoolFlag(Object? raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      return lower == '1' || lower == 'true' || lower == 'yes';
    }
    return false;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemTtsVoice &&
          other.name == name &&
          other.locale == locale &&
          other.networkRequired == networkRequired;

  @override
  int get hashCode => Object.hash(name, locale, networkRequired);
}

/// A language group of system voices, sorted with offline voices first.
class SystemVoiceGroup {
  final String languageCode;
  final List<SystemTtsVoice> voices;

  const SystemVoiceGroup({
    required this.languageCode,
    required this.voices,
  });
}

/// Deduplicates and groups [voices] by language code, with offline voices
/// before network voices in each group. If [preferredLanguageCode] is given,
/// that language group appears first.
List<SystemVoiceGroup> groupAndSortSystemVoices(
  Iterable<SystemTtsVoice> voices, {
  String? preferredLanguageCode,
}) {
  final deduped = <String, SystemTtsVoice>{};
  for (final voice in voices) {
    final key = '${voice.locale.toLowerCase()}|${voice.name.toLowerCase()}';
    final existing = deduped[key];
    if (existing == null ||
        (existing.networkRequired && !voice.networkRequired)) {
      deduped[key] = voice;
    }
  }

  final byLang = <String, List<SystemTtsVoice>>{};
  for (final voice in deduped.values) {
    (byLang[voice.languageCode] ??= <SystemTtsVoice>[]).add(voice);
  }

  final preferred = preferredLanguageCode?.toLowerCase();
  final langKeys = byLang.keys.toList()
    ..sort((a, b) {
      if (preferred != null) {
        if (a == preferred && b != preferred) return -1;
        if (b == preferred && a != preferred) return 1;
      }
      return a.compareTo(b);
    });

  return [
    for (final lang in langKeys)
      SystemVoiceGroup(
        languageCode: lang,
        voices: List<SystemTtsVoice>.unmodifiable(
          byLang[lang]!
            ..sort((a, b) {
              if (a.networkRequired != b.networkRequired) {
                return a.networkRequired ? 1 : -1;
              }
              final locCmp = a.locale.compareTo(b.locale);
              if (locCmp != 0) return locCmp;
              return a.name.compareTo(b.name);
            }),
        ),
      ),
  ];
}

enum VoiceChoiceKind { automatic, system, neural }

/// Persisted user voice selection.
class VoiceChoice {
  final VoiceChoiceKind kind;
  final String? name;
  final String? locale;
  final String? neuralModelId;
  final bool networkRequired;

  const VoiceChoice._({
    required this.kind,
    this.name,
    this.locale,
    this.neuralModelId,
    this.networkRequired = false,
  });

  static const VoiceChoice automatic =
      VoiceChoice._(kind: VoiceChoiceKind.automatic);

  factory VoiceChoice.system({
    required String name,
    required String locale,
    bool networkRequired = false,
  }) =>
      VoiceChoice._(
        kind: VoiceChoiceKind.system,
        name: name,
        locale: locale,
        networkRequired: networkRequired,
      );

  factory VoiceChoice.neural(String modelId) => VoiceChoice._(
        kind: VoiceChoiceKind.neural,
        neuralModelId: modelId,
      );

  bool get isAutomatic => kind == VoiceChoiceKind.automatic;
  bool get isSystem => kind == VoiceChoiceKind.system;
  bool get isNeural => kind == VoiceChoiceKind.neural;

  String encode() {
    switch (kind) {
      case VoiceChoiceKind.automatic:
        return 'auto';
      case VoiceChoiceKind.system:
        return jsonEncode({
          'kind': 'system',
          'name': name,
          'locale': locale,
          'networkRequired': networkRequired,
        });
      case VoiceChoiceKind.neural:
        return jsonEncode({
          'kind': 'neural',
          'modelId': neuralModelId,
        });
    }
  }

  static VoiceChoice decode(Object? raw) {
    if (raw is! String) return VoiceChoice.automatic;
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == 'auto') return VoiceChoice.automatic;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) return VoiceChoice.automatic;
      final kind = decoded['kind'];
      if (kind == 'system') {
        final name = decoded['name'];
        final locale = decoded['locale'];
        if (name is String &&
            name.isNotEmpty &&
            locale is String &&
            locale.isNotEmpty) {
          return VoiceChoice.system(
            name: name,
            locale: locale,
            networkRequired: decoded['networkRequired'] == true,
          );
        }
      } else if (kind == 'neural') {
        final modelId = decoded['modelId'];
        if (modelId is String && modelId.isNotEmpty) {
          return VoiceChoice.neural(modelId);
        }
      }
    } catch (_) {
      return VoiceChoice.automatic;
    }
    return VoiceChoice.automatic;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VoiceChoice &&
          other.kind == kind &&
          other.name == name &&
          other.locale == locale &&
          other.neuralModelId == neuralModelId &&
          other.networkRequired == networkRequired;

  @override
  int get hashCode =>
      Object.hash(kind, name, locale, neuralModelId, networkRequired);
}

/// Resolves the voice that may actually be used right now. Under Strict
/// Offline, a saved system voice that requires internet falls back to
/// [VoiceChoice.automatic].
VoiceChoice resolveEffectiveVoice(
  VoiceChoice saved, {
  required bool strictOffline,
}) {
  if (strictOffline && saved.isSystem && saved.networkRequired) {
    return VoiceChoice.automatic;
  }
  return saved;
}
