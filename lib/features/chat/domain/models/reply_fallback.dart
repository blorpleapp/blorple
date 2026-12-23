import 'dart:convert';

/// Why a reply came from this phone although the chat uses a paired computer.
class ReplyFallback {
  const ReplyFallback({required this.computer, required this.model});

  /// Name of the computer that did not answer.
  final String computer;

  /// Name of the on-device model that did.
  final String model;

  String encode() => jsonEncode({'computer': computer, 'model': model});

  static ReplyFallback? tryDecode(Object? source) {
    if (source is! String) return null;
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map) return null;
      final computer = decoded['computer'];
      final model = decoded['model'];
      if (computer is! String || model is! String) return null;
      return ReplyFallback(computer: computer, model: model);
    } on FormatException {
      return null;
    }
  }
}
