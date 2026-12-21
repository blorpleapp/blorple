import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Makes a stored value safe to send: string keys, plain JSON types, and no
/// characters that Postgres refuses (NUL and half of a surrogate pair).
Object? cloudJson(Object? value) => switch (value) {
      null || bool() || int() => value,
      double() => value.isFinite ? value : null,
      String() => cleanText(value),
      DateTime() => value.toUtc().toIso8601String(),
      Map() => {
          for (final entry in value.entries)
            cleanText('${entry.key}'): cloudJson(entry.value),
        },
      Iterable() => [for (final item in value) cloudJson(item)],
      _ => cleanText('$value'),
    };

final _unsafeText = RegExp('[\u0000\ud800-\udfff]');

String cleanText(String text) {
  if (!text.contains(_unsafeText)) return text;
  final out = StringBuffer();
  // Reading by code point pairs surrogates up; a lone one stays in the range.
  for (final rune in text.runes) {
    final bad = rune == 0 || (rune >= 0xD800 && rune <= 0xDFFF);
    out.writeCharCode(bad ? 0xFFFD : rune);
  }
  return out.toString();
}

Object? _sorted(Object? value) => switch (value) {
      Map() => {
          for (final key in value.keys.cast<String>().toList()..sort())
            key: _sorted(value[key]),
        },
      List() => [for (final item in value) _sorted(item)],
      _ => value,
    };

String hashText(String text) => sha256.convert(utf8.encode(text)).toString();

/// A fingerprint that does not depend on key order.
String hashJson(Object? value) => hashText(jsonEncode(_sorted(value)));

/// One part of a larger item: a chat message or a document chunk.
class CloudPart {
  const CloudPart({
    required this.content,
    required this.data,
    required this.hash,
  });

  final String content;
  final Map<String, dynamic> data;
  final String hash;
}

/// A file that a row points to. The bucket stores it under its SHA-256.
class CloudBlob {
  const CloudBlob({required this.sha, required this.mime, required this.read});

  final String sha;
  final String mime;
  final Future<Uint8List> Function() read;
}

class CloudPayload {
  const CloudPayload(this.data, {this.parts, this.blob});

  final Map<String, dynamic> data;
  final List<CloudPart>? parts;
  final CloudBlob? blob;
}

/// An item on this phone: its fingerprint now, its content only when needed.
class CloudItem {
  const CloudItem(this.hash, this.load);

  CloudItem.of(Map<String, dynamic> data)
      : this(hashJson(data), () => CloudPayload(data));

  final String hash;
  final FutureOr<CloudPayload> Function() load;
}

/// Where the parts of an item live, and the function that saves both at once.
class CloudPartTable {
  const CloudPartTable(this.table, this.parentColumn, this.pushFunction);

  final String table;
  final String parentColumn;
  final String pushFunction;
}

/// One kind of data and how this phone reads and writes it.
abstract class CloudCollection {
  const CloudCollection();

  String get table;

  CloudPartTable? get parts => null;

  /// False for logs: they go up, are kept there, and never come back.
  bool get restores => true;

  /// When this phone meets an existing backup for the first time, the backup's
  /// version replaces what is here (settings, built-in personas).
  bool get backupWinsFirst => false;

  /// When both sides changed, keep this phone's version as a second copy
  /// instead of dropping either one.
  bool get keepsBoth => false;

  FutureOr<Map<String, CloudItem>> items();

  /// One item as it is right now.
  Future<CloudItem?> item(String id) async => (await items())[id];

  /// Files go up before the chats that point to them.
  bool get uploadsFirst => false;

  /// True while an item is open and must not be replaced under the user.
  bool isBusy(String id) => false;

  /// Writes items from the backup. A null payload means it was deleted.
  /// Throws [FormatException] for content this version cannot read.
  Future<void> apply(String id, CloudPayload? payload) async {}
}
