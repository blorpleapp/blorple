import 'package:flutter/foundation.dart';

/// How secondary keys combine with primary keys when both are present.
///
/// Mirrors SillyTavern's `world_info_logic` codes:
/// `0 = AND_ANY`, `1 = NOT_ALL`, `2 = NOT_ANY`, `3 = AND_ALL`.
enum LorebookSelectiveLogic {
  andAny(0),
  notAll(1),
  notAny(2),
  andAll(3);

  const LorebookSelectiveLogic(this.sillyTavernCode);

  final int sillyTavernCode;

  static LorebookSelectiveLogic fromRaw(Object? raw) {
    if (raw is int) {
      for (final value in values) {
        if (value.sillyTavernCode == raw) return value;
      }
    } else if (raw is String) {
      final normalized =
          raw.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
      switch (normalized) {
        case 'andany':
        case '0':
          return LorebookSelectiveLogic.andAny;
        case 'notall':
        case '1':
          return LorebookSelectiveLogic.notAll;
        case 'notany':
        case '2':
          return LorebookSelectiveLogic.notAny;
        case 'andall':
        case '3':
          return LorebookSelectiveLogic.andAll;
      }
    }
    return LorebookSelectiveLogic.andAny;
  }
}

/// One conditional background-fact entry inside a [Lorebook].
///
/// The [comment] (also exposed as [title]) is for human organization only and
/// is never sent to the model.
@immutable
class LorebookEntry {
  final String id;
  final List<String> keys;
  final List<String> secondaryKeys;
  final LorebookSelectiveLogic selectiveLogic;
  final String content;
  final String comment;
  final bool enabled;
  final bool constant;
  final bool caseSensitive;
  final bool matchWholeWords;
  final int order;

  /// Optional per-entry scan depth override; `null` inherits the book's depth.
  final int? scanDepth;

  LorebookEntry({
    required this.id,
    List<String> keys = const [],
    List<String> secondaryKeys = const [],
    this.selectiveLogic = LorebookSelectiveLogic.andAny,
    this.content = '',
    this.comment = '',
    this.enabled = true,
    this.constant = false,
    this.caseSensitive = false,
    this.matchWholeWords = false,
    this.order = 100,
    this.scanDepth,
  })  : keys = List.unmodifiable(keys),
        secondaryKeys = List.unmodifiable(secondaryKeys);

  /// Display title alias for [comment]; never sent to the model.
  String get title => comment;

  LorebookEntry copyWith({
    String? id,
    List<String>? keys,
    List<String>? secondaryKeys,
    LorebookSelectiveLogic? selectiveLogic,
    String? content,
    String? comment,
    bool? enabled,
    bool? constant,
    bool? caseSensitive,
    bool? matchWholeWords,
    int? order,
    Object? scanDepth = _lorebookUnset,
  }) {
    return LorebookEntry(
      id: id ?? this.id,
      keys: keys ?? this.keys,
      secondaryKeys: secondaryKeys ?? this.secondaryKeys,
      selectiveLogic: selectiveLogic ?? this.selectiveLogic,
      content: content ?? this.content,
      comment: comment ?? this.comment,
      enabled: enabled ?? this.enabled,
      constant: constant ?? this.constant,
      caseSensitive: caseSensitive ?? this.caseSensitive,
      matchWholeWords: matchWholeWords ?? this.matchWholeWords,
      order: order ?? this.order,
      scanDepth: identical(scanDepth, _lorebookUnset)
          ? this.scanDepth
          : scanDepth as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'keys': keys,
        'secondaryKeys': secondaryKeys,
        'selectiveLogic': selectiveLogic.name,
        'content': content,
        'comment': comment,
        'enabled': enabled,
        'constant': constant,
        'caseSensitive': caseSensitive,
        'matchWholeWords': matchWholeWords,
        'order': order,
        if (scanDepth != null) 'scanDepth': scanDepth,
      };

  factory LorebookEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('LorebookEntry is missing id.');
    }
    return LorebookEntry(
      id: id,
      keys: _stringList(json['keys']),
      secondaryKeys: _stringList(json['secondaryKeys']),
      selectiveLogic: LorebookSelectiveLogic.fromRaw(json['selectiveLogic']),
      content: json['content'] is String ? json['content'] as String : '',
      comment: json['comment'] is String ? json['comment'] as String : '',
      enabled: json['enabled'] != false,
      constant: json['constant'] == true,
      caseSensitive: json['caseSensitive'] == true,
      matchWholeWords: json['matchWholeWords'] == true,
      order: (json['order'] as num?)?.toInt() ?? 100,
      scanDepth: (json['scanDepth'] as num?)?.toInt(),
    );
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LorebookEntry &&
          id == other.id &&
          listEquals(keys, other.keys) &&
          listEquals(secondaryKeys, other.secondaryKeys) &&
          selectiveLogic == other.selectiveLogic &&
          content == other.content &&
          comment == other.comment &&
          enabled == other.enabled &&
          constant == other.constant &&
          caseSensitive == other.caseSensitive &&
          matchWholeWords == other.matchWholeWords &&
          order == other.order &&
          scanDepth == other.scanDepth;

  @override
  int get hashCode => Object.hash(
        id,
        Object.hashAll(keys),
        Object.hashAll(secondaryKeys),
        selectiveLogic,
        content,
        comment,
        enabled,
        constant,
        caseSensitive,
        matchWholeWords,
        order,
        scanDepth,
      );
}

/// A collection of conditional background facts (SillyTavern World Info style).
///
/// Stored as JSON maps in the `lorebooks_v1` Hive box.
@immutable
class Lorebook {
  static const int defaultScanDepth = 2;
  static const int defaultBudgetPercent = 25;

  final String id;
  final String name;
  final bool enabled;
  final List<LorebookEntry> entries;
  final int scanDepth;
  final int budgetPercent;
  final bool recursive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Lorebook({
    required this.id,
    required this.name,
    this.enabled = true,
    List<LorebookEntry> entries = const [],
    int scanDepth = defaultScanDepth,
    int budgetPercent = defaultBudgetPercent,
    this.recursive = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : entries = List.unmodifiable(entries),
        scanDepth = scanDepth < 0 ? 0 : scanDepth,
        budgetPercent = budgetPercent.clamp(1, 100),
        createdAt = (createdAt ?? DateTime.now()).toUtc(),
        updatedAt = (updatedAt ?? createdAt ?? DateTime.now()).toUtc();

  Lorebook copyWith({
    String? id,
    String? name,
    bool? enabled,
    List<LorebookEntry>? entries,
    int? scanDepth,
    int? budgetPercent,
    bool? recursive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Lorebook(
      id: id ?? this.id,
      name: name ?? this.name,
      enabled: enabled ?? this.enabled,
      entries: entries ?? this.entries,
      scanDepth: scanDepth ?? this.scanDepth,
      budgetPercent: budgetPercent ?? this.budgetPercent,
      recursive: recursive ?? this.recursive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'enabled': enabled,
        'entries': [for (final entry in entries) entry.toJson()],
        'scanDepth': scanDepth,
        'budgetPercent': budgetPercent,
        'recursive': recursive,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Lorebook.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String ||
        id.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty) {
      throw const FormatException('Lorebook is missing required fields.');
    }
    final rawEntries = json['entries'];
    final parsedEntries = <LorebookEntry>[];
    if (rawEntries is List) {
      for (final item in rawEntries) {
        if (item is Map) {
          parsedEntries.add(
            LorebookEntry.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    final createdAtRaw = json['createdAt'];
    final createdAt = createdAtRaw is String
        ? DateTime.parse(createdAtRaw)
        : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final updatedAtRaw = json['updatedAt'];
    final updatedAt =
        updatedAtRaw is String ? DateTime.parse(updatedAtRaw) : createdAt;

    return Lorebook(
      id: id,
      name: name.trim(),
      enabled: json['enabled'] != false,
      entries: parsedEntries,
      scanDepth: (json['scanDepth'] as num?)?.toInt() ?? defaultScanDepth,
      budgetPercent:
          (json['budgetPercent'] as num?)?.toInt() ?? defaultBudgetPercent,
      recursive: json['recursive'] == true,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Lorebook &&
          id == other.id &&
          name == other.name &&
          enabled == other.enabled &&
          listEquals(entries, other.entries) &&
          scanDepth == other.scanDepth &&
          budgetPercent == other.budgetPercent &&
          recursive == other.recursive;

  @override
  int get hashCode => Object.hash(
        id,
        name,
        enabled,
        Object.hashAll(entries),
        scanDepth,
        budgetPercent,
        recursive,
      );
}

/// Resolves which lorebooks are active for the current chat.
///
/// Precedence per book:
/// 1. Explicit per-chat toggle in [chatOverrides] (`true` forces on, `false`
///    forces off).
/// 2. Linked to the active persona (`personaBookIds.contains(book.id)` and
///    `book.enabled`).
/// 3. Otherwise inactive.
List<Lorebook> resolveActiveLorebooks({
  required List<Lorebook> allBooks,
  required Iterable<String> personaBookIds,
  required Map<String, bool> chatOverrides,
}) {
  final linked = personaBookIds.toSet();
  final active = <Lorebook>[];
  for (final book in allBooks) {
    final override = chatOverrides[book.id];
    if (override == true) {
      active.add(book.enabled ? book : book.copyWith(enabled: true));
    } else if (override == false) {
      continue;
    } else if (linked.contains(book.id) && book.enabled) {
      active.add(book);
    }
  }
  return active;
}

const Object _lorebookUnset = Object();
