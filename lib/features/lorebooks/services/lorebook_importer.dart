import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../domain/lorebook.dart';
import 'lorebook_trigger_engine.dart';

/// Raised when an imported lorebook file violates format or safety limits.
class LorebookImportException implements Exception {
  final String message;
  const LorebookImportException(this.message);

  @override
  String toString() => message;
}

/// Offline importer for SillyTavern World Info JSON and Character Card V2
/// `character_book` payloads.
///
/// Enforces strict size limits (2 MB file, 1000 entries, 8000 characters per
/// entry) and never performs network calls.
class LorebookImporter {
  static const int maxFileBytes = 2 * 1024 * 1024;
  static const int maxEntries = 1000;
  static const int maxEntryContentChars = 8000;
  static const int maxBookNameChars = 100;

  const LorebookImporter();

  /// Parses a SillyTavern World Info JSON file from raw [bytes].
  Lorebook parseWorldInfoBytes(Uint8List bytes, {String? fallbackName}) {
    if (bytes.isEmpty) {
      throw const LorebookImportException('The lorebook file is empty.');
    }
    if (bytes.length > maxFileBytes) {
      throw const LorebookImportException(
        'Lorebook file is too large. Maximum size is 2 MB.',
      );
    }
    final text = utf8.decode(bytes, allowMalformed: false);
    return parseWorldInfoJson(text, fallbackName: fallbackName);
  }

  /// Parses a SillyTavern World Info JSON string.
  Lorebook parseWorldInfoJson(String rawJson, {String? fallbackName}) {
    if (utf8.encode(rawJson).length > maxFileBytes) {
      throw const LorebookImportException(
        'Lorebook file is too large. Maximum size is 2 MB.',
      );
    }
    Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const LorebookImportException(
        'Could not parse lorebook JSON. Check that the file is valid JSON.',
      );
    }
    if (decoded is! Map) {
      throw const LorebookImportException(
        'Invalid lorebook format: expected a JSON object.',
      );
    }
    return parseWorldInfoMap(
      Map<String, dynamic>.from(decoded),
      fallbackName: fallbackName,
    );
  }

  /// Parses a Character Card V2 `character_book` object.
  Lorebook parseCharacterBook(
    Map<String, dynamic> bookMap, {
    String? fallbackName,
  }) {
    return parseWorldInfoMap(bookMap, fallbackName: fallbackName);
  }

  /// Parses a decoded SillyTavern World Info or V2 `character_book` map.
  Lorebook parseWorldInfoMap(
    Map<String, dynamic> map, {
    String? fallbackName,
  }) {
    final rawEntries = map['entries'];
    if (rawEntries == null) {
      throw const LorebookImportException(
        'Invalid lorebook format: missing "entries".',
      );
    }

    final entryMaps = <Map<String, dynamic>>[];
    if (rawEntries is List) {
      if (rawEntries.length > maxEntries) {
        throw const LorebookImportException(
          'Lorebook has too many entries. Maximum is 1000 entries.',
        );
      }
      for (final item in rawEntries) {
        if (item is Map) {
          entryMaps.add(Map<String, dynamic>.from(item));
        }
      }
    } else if (rawEntries is Map) {
      if (rawEntries.length > maxEntries) {
        throw const LorebookImportException(
          'Lorebook has too many entries. Maximum is 1000 entries.',
        );
      }
      final keys = rawEntries.keys.toList()
        ..sort((a, b) {
          final ai = int.tryParse('$a');
          final bi = int.tryParse('$b');
          if (ai != null && bi != null) return ai.compareTo(bi);
          return '$a'.compareTo('$b');
        });
      for (final key in keys) {
        final item = rawEntries[key];
        if (item is Map) {
          entryMaps.add(Map<String, dynamic>.from(item));
        }
      }
    } else {
      throw const LorebookImportException(
        'Invalid lorebook format: "entries" must be an object or array.',
      );
    }

    const uuid = Uuid();
    final entries = <LorebookEntry>[];
    for (var i = 0; i < entryMaps.length; i++) {
      final raw = entryMaps[i];
      final content = raw['content'] is String ? raw['content'] as String : '';
      if (content.length > maxEntryContentChars) {
        throw LorebookImportException(
          'Entry ${i + 1} exceeds the 8,000-character limit '
          '(${content.length} characters).',
        );
      }

      final primaryKeys = _parseKeys(raw['key'] ?? raw['keys']);
      final selectiveDisabled = raw['selective'] == false;
      final secondaryKeys = selectiveDisabled
          ? const <String>[]
          : _parseKeys(raw['keysecondary'] ?? raw['secondary_keys']);

      final logic = LorebookSelectiveLogic.fromRaw(raw['selectiveLogic']);
      final order = (raw['order'] as num?)?.toInt() ??
          (raw['insertion_order'] as num?)?.toInt() ??
          100;
      final constant = raw['constant'] == true;
      final bool enabled;
      if (raw.containsKey('disable') && raw['disable'] is bool) {
        enabled = !(raw['disable'] as bool);
      } else if (raw.containsKey('enabled') && raw['enabled'] is bool) {
        enabled = raw['enabled'] as bool;
      } else {
        enabled = true;
      }
      final rawComment = raw['comment'] ?? raw['name'];
      final comment = rawComment is String ? _cleanSingleLine(rawComment) : '';
      final caseSensitive =
          raw['caseSensitive'] == true || raw['case_sensitive'] == true;
      final matchWholeWords =
          raw['matchWholeWords'] == true || raw['match_whole_words'] == true;
      final entryScanDepth = (raw['scanDepth'] as num?)?.toInt() ??
          (raw['scan_depth'] as num?)?.toInt();
      // `probability` is intentionally ignored per specification.

      entries.add(
        LorebookEntry(
          id: uuid.v4(),
          keys: primaryKeys,
          secondaryKeys: secondaryKeys,
          selectiveLogic: logic,
          content: content,
          comment: comment,
          enabled: enabled,
          constant: constant,
          caseSensitive: caseSensitive,
          matchWholeWords: matchWholeWords,
          order: order,
          scanDepth: entryScanDepth != null && entryScanDepth >= 0
              ? entryScanDepth
              : null,
        ),
      );
    }

    final rawName = map['name'];
    var name = rawName is String ? _cleanSingleLine(rawName) : '';
    if (name.isEmpty && fallbackName != null) {
      name = _cleanSingleLine(fallbackName);
    }
    if (name.isEmpty) name = 'Imported Lorebook';
    if (name.length > maxBookNameChars) {
      name = name.substring(0, maxBookNameChars).trim();
    }

    final scanDepth = (map['scan_depth'] as num?)?.toInt() ??
        (map['scanDepth'] as num?)?.toInt() ??
        Lorebook.defaultScanDepth;
    final budgetPercent = (map['budgetPercent'] as num?)?.toInt() ??
        (map['budget_percent'] as num?)?.toInt() ??
        Lorebook.defaultBudgetPercent;
    final recursive =
        map['recursive_scanning'] == true || map['recursive'] == true;

    final now = DateTime.now().toUtc();
    return Lorebook(
      id: 'lb_${uuid.v4().substring(0, 8)}',
      name: name,
      enabled: true,
      entries: entries,
      scanDepth: scanDepth < 0 ? 0 : scanDepth,
      budgetPercent: budgetPercent.clamp(1, 100),
      recursive: recursive,
      createdAt: now,
      updatedAt: now,
    );
  }

  static List<String> _parseKeys(Object? raw) {
    if (raw == null) return const [];
    if (raw is String) {
      return LorebookTriggerEngine.splitKeys(raw);
    }
    if (raw is List) {
      final out = <String>[];
      for (final item in raw) {
        if (item is String) {
          out.addAll(LorebookTriggerEngine.splitKeys(item));
        }
      }
      return out;
    }
    return const [];
  }

  static String _cleanSingleLine(String raw) =>
      raw.replaceAll(RegExp(r'[\u0000-\u001F\u007F]+'), ' ').trim();
}
