import '../features/media/domain/transcript.dart';
import 'context_fit.dart';
import 'untrusted_context.dart';

typedef NotesGenerator = Future<String> Function({
  required String systemPrompt,
  required String userPrompt,
  required int maxTokens,
});

/// Writes a short summary and the action items of a transcript, part by part,
/// so a long recording fits a small model.
class TranscriptNotes {
  const TranscriptNotes(this._generate);

  static const partTokens = 1400;

  static const _partPrompt =
      'You write notes about a part of a transcribed recording, in the '
      'language of the recording.\n'
      'Answer in exactly this form:\n'
      'SUMMARY\n'
      'two to four short sentences\n'
      'ACTIONS\n'
      '- [time] what somebody has to do\n'
      'Copy the time from the line the action comes from. Write only what the '
      'text says. If nobody has to do anything, write nothing under ACTIONS.';

  static const _joinPrompt =
      'You are given summaries of the parts of one recording, in order. Join '
      'them into one summary of at most six short sentences, in the same '
      'language. Write only what they say. Output only the summary.';

  final NotesGenerator _generate;

  /// [onPart] is called before each part. Throws [StateError] when the model
  /// wrote nothing usable.
  Future<String> write(
    Transcript transcript, {
    required String actionsTitle,
    void Function(int part, int parts)? onPart,
    bool Function()? isStopped,
  }) async {
    final parts = split(transcript.toPlainText());
    final times = {for (final line in transcript.lines) line.time};
    var summaries = <String>[];
    final actions = <String>{};
    for (final (index, part) in parts.indexed) {
      if (isStopped?.call() ?? false) return '';
      onPart?.call(index + 1, parts.length);
      final (summary, found) = parse(
        await _generate(
          systemPrompt: _partPrompt,
          userPrompt: frameUntrusted('the transcript of a recording', part),
          maxTokens: 400,
        ),
        times,
      );
      if (summary.isNotEmpty) summaries.add(summary);
      actions.addAll(found);
    }
    while (summaries.length > 1) {
      final joined = <String>[];
      final groups = split(summaries.join('\n'));
      for (final group in groups) {
        if (isStopped?.call() ?? false) return '';
        final text = await _generate(
          systemPrompt: _joinPrompt,
          userPrompt: frameUntrusted('the summaries', group),
          maxTokens: 300,
        );
        if (text.trim().isNotEmpty) joined.add(text.trim());
      }
      // No shorter than before: more rounds would not help.
      if (joined.isEmpty || joined.length >= summaries.length) {
        summaries = [(joined.isEmpty ? summaries : joined).join('\n\n')];
      } else {
        summaries = joined;
      }
    }
    if (summaries.isEmpty && actions.isEmpty) {
      throw StateError('The model wrote no notes.');
    }
    return [
      ...summaries,
      if (actions.isNotEmpty) '**$actionsTitle**',
      if (actions.isNotEmpty) actions.map((action) => '- $action').join('\n'),
    ].join('\n\n');
  }

  /// Parts of at most [partTokens], cut between lines, or between sentences
  /// where one line is longer than that.
  static List<String> split(String text) {
    final parts = <String>[];
    var part = StringBuffer();
    var size = 0;
    void close() {
      if (size > 0) parts.add(part.toString().trim());
      part = StringBuffer();
      size = 0;
    }

    void add(String piece, String end) {
      final cost = estimateTokens(piece) + 1;
      if (size + cost > partTokens) close();
      part.write('$piece$end');
      size += cost;
    }

    for (final line in text.split('\n')) {
      if (line.trim().isEmpty) continue;
      if (estimateTokens(line) < partTokens) {
        add(line, '\n');
        continue;
      }
      // Also for text without any full stop.
      for (final match
          in RegExp('.{1,400}(?:[.!?。！？]|\\s|\$)|.{1,400}').allMatches(line)) {
        add(match.group(0)!, '');
      }
    }
    close();
    return parts;
  }

  static final _heading = RegExp(
      r'^[\s#*_]*(summary|actions?|action items)'
      r'[\s*_:]*$',
      caseSensitive: false);
  static final _time = RegExp(r'[\[(]?\b(\d{1,2}(?::\d{2}){1,2})\b[\])]?');
  static final _none =
      RegExp(r'^\W*(none|nothing|no actions?|n/?a)\W*$', caseSensitive: false);

  /// Splits an answer, and removes every time that is not in [times].
  static (String summary, List<String> actions) parse(
    String answer,
    Set<String> times,
  ) {
    final summary = <String>[];
    final actions = <String>[];
    var inActions = false;
    for (final raw in answer.split('\n')) {
      final heading = _heading.firstMatch(raw)?.group(1)?.toLowerCase();
      if (heading != null) {
        inActions = heading != 'summary';
        continue;
      }
      final line = raw
          .replaceAllMapped(_time, (match) {
            final known =
                times.contains(match[1]) || times.contains('0${match[1]}');
            if (!known) return '';
            return times.contains(match[1])
                ? '[${match[1]}]'
                : '[0${match[1]}]';
          })
          .replaceAll(RegExp(r'\s{2,}'), ' ')
          .trim();
      if (line.isEmpty || _none.hasMatch(line)) continue;
      if (inActions) {
        final text = line.replaceFirst(RegExp(r'^([-*•]|\d+[.)])\s*'), '');
        if (text.replaceAll(_time, '').trim().isNotEmpty) actions.add(text);
      } else {
        summary.add(line);
      }
    }
    return (summary.join(' '), actions);
  }
}
