enum TranscriptState { running, done, stopped, failed }

/// What was said between two pauses.
class TranscriptLine {
  const TranscriptLine({
    required this.startMs,
    required this.endMs,
    required this.text,
    this.speakerChange = false,
  });

  factory TranscriptLine.fromJson(Map<String, dynamic> json) => TranscriptLine(
        startMs: json['s'] as int,
        endMs: json['e'] as int,
        text: json['t'] as String,
        speakerChange: json['c'] == true,
      );

  final int startMs;
  final int endMs;
  final String text;

  /// A guess from the sound, never a claim to know who speaks.
  final bool speakerChange;

  String get time => transcriptTime(startMs);

  TranscriptLine copyWith({String? text, bool? speakerChange}) =>
      TranscriptLine(
        startMs: startMs,
        endMs: endMs,
        text: text ?? this.text,
        speakerChange: speakerChange ?? this.speakerChange,
      );

  Map<String, dynamic> toJson() => {
        's': startMs,
        'e': endMs,
        't': text,
        if (speakerChange) 'c': true,
      };
}

class Transcript {
  const Transcript({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.language,
    required this.modelId,
    this.audioPath,
    this.durationMs = 0,
    this.state = TranscriptState.running,
    this.doneMs = 0,
    this.lines = const [],
    this.flatText,
    this.speakersGuessed = false,
    this.notes = '',
    this.knowledgeIds = const [],
    this.problem,
  });

  factory Transcript.fromJson(Map<String, dynamic> json) => Transcript(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        language: json['language'] as String? ?? 'auto',
        modelId: json['modelId'] as String? ?? '',
        audioPath: json['audioPath'] as String?,
        durationMs: json['durationMs'] as int? ?? 0,
        state: TranscriptState.values.asNameMap()[json['state']] ??
            TranscriptState.stopped,
        doneMs: json['doneMs'] as int? ?? 0,
        lines: [
          for (final line in json['lines'] as List? ?? const [])
            TranscriptLine.fromJson(Map<String, dynamic>.from(line as Map)),
        ],
        flatText: json['flatText'] as String?,
        speakersGuessed: json['speakersGuessed'] == true,
        notes: json['notes'] as String? ?? '',
        knowledgeIds: [
          ...(json['knowledgeIds'] as List? ?? const []).whereType<String>(),
        ],
        problem: json['problem'] as String?,
      );

  final String id;
  final String name;
  final DateTime createdAt;
  final String language;
  final String modelId;

  /// Null, or a file that is gone, when only the text is left.
  final String? audioPath;
  final int durationMs;
  final TranscriptState state;

  /// How far the recording was read, so a stopped job can go on from there.
  final int doneMs;
  final List<TranscriptLine> lines;

  /// Transcripts from before there were times. They get none afterwards.
  final String? flatText;
  final bool speakersGuessed;
  final String notes;
  final List<String> knowledgeIds;
  final String? problem;

  bool get isEmpty => lines.isEmpty && (flatText ?? '').isEmpty;
  String get text => flatText ?? lines.map((line) => line.text).join('\n');

  Transcript copyWith({
    String? name,
    String? language,
    String? modelId,
    String? audioPath,
    int? durationMs,
    TranscriptState? state,
    int? doneMs,
    List<TranscriptLine>? lines,
    String? flatText,
    bool? speakersGuessed,
    String? notes,
    List<String>? knowledgeIds,
    String? Function()? problem,
  }) =>
      Transcript(
        id: id,
        createdAt: createdAt,
        name: name ?? this.name,
        language: language ?? this.language,
        modelId: modelId ?? this.modelId,
        audioPath: audioPath ?? this.audioPath,
        durationMs: durationMs ?? this.durationMs,
        state: state ?? this.state,
        doneMs: doneMs ?? this.doneMs,
        lines: lines ?? this.lines,
        flatText: flatText ?? this.flatText,
        speakersGuessed: speakersGuessed ?? this.speakersGuessed,
        notes: notes ?? this.notes,
        knowledgeIds: knowledgeIds ?? this.knowledgeIds,
        problem: problem == null ? this.problem : problem(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'language': language,
        'modelId': modelId,
        if (audioPath != null) 'audioPath': audioPath,
        'durationMs': durationMs,
        'state': state.name,
        'doneMs': doneMs,
        'lines': [for (final line in lines) line.toJson()],
        if (flatText != null) 'flatText': flatText,
        if (speakersGuessed) 'speakersGuessed': true,
        if (notes.isNotEmpty) 'notes': notes,
        if (knowledgeIds.isNotEmpty) 'knowledgeIds': knowledgeIds,
        if (problem != null) 'problem': problem,
      };

  /// A backup holds the text. The recording, and anything that points at files
  /// or documents of this phone, stays behind.
  Map<String, dynamic> toBackupJson() => {
        ...toJson()
          ..remove('audioPath')
          ..remove('knowledgeIds')
          ..remove('problem'),
        if (state == TranscriptState.running)
          'state': TranscriptState.stopped.name,
      };

  /// The line spoken at [ms], or the last one before it.
  int lineAt(int ms) {
    var low = 0;
    var high = lines.length - 1;
    var found = -1;
    while (low <= high) {
      final middle = (low + high) >> 1;
      if (lines[middle].startMs <= ms) {
        found = middle;
        low = middle + 1;
      } else {
        high = middle - 1;
      }
    }
    return found;
  }

  String toPlainText({bool times = true}) =>
      flatText ??
      [
        for (final line in lines)
          times ? '[${line.time}] ${line.text}' : line.text,
      ].join('\n');

  String toMarkdown() => [
        '# $name',
        if (notes.trim().isNotEmpty) notes.trim(),
        if (flatText case final text?)
          text
        else
          [for (final line in lines) '**${line.time}** ${line.text}']
              .join('\n\n'),
      ].join('\n\n');

  /// Empty for a transcript without times: subtitles need real ones.
  String toSrt() => [
        for (final (index, line) in lines.indexed)
          '${index + 1}\n${_srtTime(line.startMs)} --> '
              '${_srtTime(line.endMs)}\n${line.text}\n',
      ].join('\n');
}

String _two(int value) => value.toString().padLeft(2, '0');

/// 02:15, or 1:02:15 after an hour.
String transcriptTime(int ms) {
  final seconds = ms ~/ 1000;
  final rest = '${_two(seconds ~/ 60 % 60)}:${_two(seconds % 60)}';
  return seconds < 3600 ? rest : '${seconds ~/ 3600}:$rest';
}

String _srtTime(int ms) => '${_two(ms ~/ 3600000)}:${_two(ms ~/ 60000 % 60)}:'
    '${_two(ms ~/ 1000 % 60)},${(ms % 1000).toString().padLeft(3, '0')}';
