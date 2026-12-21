import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import 'chat_diagnostics.dart';

/// Hides keys and tokens that an error text may repeat.
String redactSecrets(String text) => text.replaceAll(
      RegExp(
        r'(?:sk-[A-Za-z0-9_-]{6,}|Bearer\s+[^\s"]+|AIza[A-Za-z0-9_-]{10,}'
        r'|gh[opsu]_[A-Za-z0-9]{10,}|hf_[A-Za-z0-9]{10,}|sbp_[A-Za-z0-9_]{10,}'
        r'|sb_(?:secret|publishable)_[A-Za-z0-9_-]{6,}'
        r'|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'
        r'|(?:api[_-]?key|token|password)["\s]*[:=]["\s]*[^\s"&,}]+)',
        caseSensitive: false,
      ),
      '[hidden]',
    );

/// Every reply attempt with its chat, retry number, timing and failure reason.
/// Written only while a cloud backup is connected, which is the one place it
/// is shown; the small on-device diagnostics list stays as it was.
class ReplyRunLog {
  static const boxName = 'reply_runs_v1';
  static const maxEntries = 500;
  static const _uuid = Uuid();

  static Box? get _box => Hive.isBoxOpen(boxName) ? Hive.box(boxName) : null;

  static Future<void> open() => Hive.openBox(boxName);

  static Future<void> clear() async => _box?.clear();

  static Map<String, Map<String, dynamic>> entries() => {
        for (final entry in _box?.toMap().entries ?? const <MapEntry>[])
          '${entry.key}': Map<String, dynamic>.from(entry.value as Map),
      };

  static Future<void> record({
    required String chatId,
    required ChatDiagnosticEntry entry,
    Object? error,
  }) async {
    final box = _box;
    if (box == null) return;
    // The same question asked again in the same chat is a retry.
    var attempt = 1;
    for (final raw in box.values.toList().reversed) {
      if (raw is! Map || raw['chatId'] != chatId) continue;
      if (raw['historyMessageCount'] == entry.historyMessageCount) {
        attempt = (raw['attempt'] as int? ?? 1) + 1;
      }
      break;
    }
    final message = error == null ? null : redactSecrets('$error');
    await box.put(_uuid.v7(), {
      ...entry.toJson(),
      'chatId': chatId,
      'attempt': attempt,
      if (message != null)
        'errorMessage':
            message.length > 2000 ? message.substring(0, 2000) : message,
    });
    if (box.length > maxEntries) {
      await box.deleteAll(box.keys.take(box.length - maxEntries).toList());
    }
  }
}
