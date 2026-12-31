import 'network_policy_service.dart';
import 'remote_provider_registry.dart';
import 'reply_run_log.dart';

/// Why a user is reporting an AI response.
///
/// Google Play requires apps that generate AI content to let users report
/// harmful or offensive output from inside the app. Blorple never sends a
/// report anywhere by itself: the user reviews the exact text, then chooses
/// whether to send it, to share it (email, GitHub issue, chat app) or only to
/// keep it on the device.
enum ResponseReportReason {
  harmful('Harmful or dangerous'),
  hateful('Hateful or harassing'),
  sexual('Sexual or explicit'),
  privacy('Reveals personal information'),
  misleading('False or misleading'),
  other('Something else');

  const ResponseReportReason(this.label);
  final String label;
}

class ResponseReport {
  final ResponseReportReason reason;
  final String note;
  final String modelName;
  final String response;
  final DateTime createdAt;

  /// Optional: the user's prompt that led to the response. Only included when
  /// the user chose to include it.
  final String? prompt;

  const ResponseReport({
    required this.reason,
    required this.response,
    required this.modelName,
    required this.createdAt,
    this.note = '',
    this.prompt,
  });

  /// The exact text the user sees and can share. Nothing else is attached:
  /// no device identifiers, no chat history, no other messages.
  String toShareText() {
    final buffer = StringBuffer()
      ..writeln('Blorple: report of an AI response')
      ..writeln('Reason: ${reason.label}')
      ..writeln('Model: ${modelName.isEmpty ? 'unknown' : modelName}')
      ..writeln('Date: ${createdAt.toUtc().toIso8601String()}');
    if (note.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Note from the user:')
        ..writeln(note.trim());
    }
    if (prompt != null && prompt!.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Prompt:')
        ..writeln(prompt!.trim());
    }
    buffer
      ..writeln()
      ..writeln('Response:')
      ..writeln(response.trim());
    return buffer.toString();
  }

  static const maxSentReply = 6000;

  /// The exact text [ReportSender] sends, and the sheet shows before that.
  /// Shorter than [toShareText]: the AI's reply only with [includeResponse],
  /// no time, and keys, mail addresses and addresses of the user's own network
  /// are hidden.
  String toSendText({required bool includeResponse}) {
    final reply = response.trim();
    return _hidePrivate([
      'Reason: ${reason.label}',
      'Model: ${_plainModelName(modelName)}',
      if (note.trim().isNotEmpty) '\nIn my words:\n${note.trim()}',
      if (prompt != null && prompt!.trim().isNotEmpty)
        '\nMy message:\n${_cut(prompt!.trim())}',
      if (includeResponse && reply.isNotEmpty) '\nAI reply:\n${_cut(reply)}',
    ].join('\n'));
  }

  static String _cut(String text) => text.runes.length <= maxSentReply
      ? text
      : '${String.fromCharCodes(text.runes.take(maxSentReply))}\n[shortened]';

  /// The model without the provider the user named or the folder it is in.
  static String _plainModelName(String name) {
    final model =
        RemoteProviderConfig.decodeSelection(name)?.modelId ?? name.trim();
    final last = model.split(RegExp(r'[/\\]')).last;
    return last.isEmpty ? 'unknown' : last;
  }

  static final _mail = RegExp(r'[\w.+-]+@[\w-]+(?:\.[\w-]+)+');
  static final _url = RegExp(r'''[a-zA-Z][a-zA-Z0-9+.-]*://[^\s)>\]"']+''');
  static final _host = RegExp(
    r'(?<![\w.])(?:\d{1,3}(?:\.\d{1,3}){3}|localhost'
    r'|[\w-]+(?:\.[\w-]+)*\.(?:local|lan|home\.arpa|ts\.net))(?![\w])(?::\d+)?',
    caseSensitive: false,
  );

  static String _hidePrivate(String text) {
    bool own(String url) {
      final uri = Uri.tryParse(url);
      return uri == null ||
          uri.userInfo.isNotEmpty ||
          NetworkPolicyService().isLocalNetwork(uri);
    }

    return redactSecrets(text)
        .replaceAllMapped(_url, (m) => own(m[0]!) ? '[address]' : m[0]!)
        .replaceAll(_mail, '[mail address]')
        .replaceAllMapped(
          _host,
          (m) => own('http://${m[0]}') ? '[address]' : m[0]!,
        );
  }

  /// A one-line, content-free summary for the local activity log.
  String toLogSummary() => 'Reported an AI response (${reason.label}, model '
      '${modelName.isEmpty ? 'unknown' : modelName}, '
      '${response.length} characters)';
}
