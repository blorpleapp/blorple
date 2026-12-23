import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/media/domain/speech_models.dart';
import 'package:pocketllm_lite/features/media/domain/transcript.dart';
import 'package:pocketllm_lite/services/context_fit.dart';
import 'package:pocketllm_lite/services/transcript_notes.dart';

Transcript _transcript(List<(int, String)> lines, {String? flat}) => Transcript(
      id: 't',
      name: 'Talk',
      createdAt: DateTime.utc(2026),
      language: 'en',
      modelId: 'whisper-tiny-en',
      state: TranscriptState.done,
      flatText: flat,
      lines: [
        for (final (start, text) in lines)
          TranscriptLine(startMs: start, endMs: start + 1500, text: text),
      ],
    );

void main() {
  group('exports', () {
    final transcript = _transcript([(0, 'Hello'), (3723450, 'After an hour')]);

    test('SRT has hours and milliseconds', () {
      expect(
        transcript.toSrt(),
        '1\n00:00:00,000 --> 00:00:01,500\nHello\n\n'
        '2\n01:02:03,450 --> 01:02:04,950\nAfter an hour\n',
      );
    });

    test('text and Markdown carry the times', () {
      expect(
          transcript.toPlainText(), '[00:00] Hello\n[1:02:03] After an hour');
      expect(
        transcript.copyWith(notes: 'Note').toMarkdown(),
        '# Talk\n\nNote\n\n**00:00** Hello\n\n**1:02:03** After an hour',
      );
    });

    test('a text without times gets none', () {
      final flat = _transcript(const [], flat: 'Only text');
      expect(flat.toSrt(), isEmpty);
      expect(flat.toPlainText(), 'Only text');
      expect(flat.toMarkdown(), '# Talk\n\nOnly text');
    });

    test('survives being stored', () {
      final again = Transcript.fromJson(transcript.toJson());
      expect(again.toSrt(), transcript.toSrt());
      expect(again.state, TranscriptState.done);
    });

    test('finds the line at a time', () {
      expect(transcript.lineAt(-1), -1);
      expect(transcript.lineAt(0), 0);
      expect(transcript.lineAt(3723449), 0);
      expect(transcript.lineAt(9999999), 1);
      expect(_transcript(const []).lineAt(5), -1);
    });
  });

  group('speech models', () {
    test('every offered file is pinned and checked', () {
      for (final model in speechModels.where((model) => model.isOffered)) {
        for (final file in model.files) {
          expect(file.url, contains('/resolve/${file.commit}/'));
          expect(file.commit, hasLength(40));
          expect(file.sha256, hasLength(64));
          expect(file.sizeBytes, greaterThan(0));
        }
        expect(model.toStoreModel()!.isSpeech, isTrue);
      }
      expect(speechModelById('whisper-tiny')!.toStoreModel(), isNull);
    });

    test('an English model is never used for another language', () {
      expect(
        pickSpeechModel(
          installed: {'whisper-tiny-en'},
          language: 'de',
          chosen: 'whisper-tiny-en',
        ),
        isNull,
      );
      expect(suggestedSpeechModel('de').id, 'qwen3-asr-0.6b');
      expect(suggestedSpeechModel('en').id, 'whisper-tiny-en');
      expect(suggestedSpeechModel('auto').id, 'whisper-tiny-en');
    });

    test('the chosen model wins, the old one comes last', () {
      const all = {'whisper-tiny-en', 'qwen3-asr-0.6b', 'whisper-tiny'};
      String? pick(String language, [String? chosen, Set<String> on = all]) =>
          pickSpeechModel(installed: on, language: language, chosen: chosen)
              ?.id;
      expect(pick('en'), 'whisper-tiny-en');
      expect(pick('en', 'qwen3-asr-0.6b'), 'qwen3-asr-0.6b');
      expect(pick('ja'), 'qwen3-asr-0.6b');
      expect(pick('ja', null, {'whisper-tiny'}), 'whisper-tiny');
      expect(pick('ja', null, {}), isNull);
    });
  });

  group('notes', () {
    test('invented times and empty actions are removed', () {
      final (summary, actions) = TranscriptNotes.parse(
        '**Summary:**\nThey met. It was short.\n\n## Actions\n'
        '- [02:15] Send the plan\n* (1:30) Call Sam\n- [59:59] Book a room\n'
        '- none\n- [02:15]\n',
        {'02:15', '01:30'},
      );
      expect(summary, 'They met. It was short.');
      expect(actions, [
        '[02:15] Send the plan',
        '[01:30] Call Sam',
        'Book a room',
      ]);
    });

    test('a long recording is read in parts and joined', () async {
      final transcript = _transcript([
        for (var i = 0; i < 400; i++)
          (i * 5000, 'Line $i says something about the garden and the house.'),
      ]);
      final parts = TranscriptNotes.split(transcript.toPlainText());
      expect(parts.length, greaterThan(2));
      for (final part in parts) {
        expect(
          estimateTokens(part),
          lessThan(TranscriptNotes.partTokens * 1.2),
        );
      }
      expect(parts.join('\n'), transcript.toPlainText());

      final seen = <int>[];
      var joins = 0;
      final notes = await TranscriptNotes(
        (
            {required systemPrompt,
            required userPrompt,
            required maxTokens}) async {
          expect(userPrompt, contains('UNTRUSTED DATA'));
          if (systemPrompt.contains('Join')) {
            joins++;
            return 'All of it.';
          }
          return 'SUMMARY\nA part.\nACTIONS\n- [00:05] Water the garden';
        },
      ).write(
        transcript,
        actionsTitle: 'Action items',
        onPart: (part, total) => seen.add(part),
      );
      expect(seen, [for (var i = 1; i <= parts.length; i++) i]);
      expect(joins, 1);
      expect(
        notes,
        'All of it.\n\n**Action items**\n\n- [00:05] Water the garden',
      );
    });

    test('one endless line is cut without losing text', () {
      final text = List.generate(3000, (i) => 'word$i').join(' ');
      final parts = TranscriptNotes.split(text);
      expect(parts.length, greaterThan(1));
      expect(
        parts.join(' ').replaceAll(RegExp(r'\s+'), ' '),
        text,
      );
    });

    test('says when nothing was written, and stops on request', () async {
      final notes = TranscriptNotes(
        (
                {required systemPrompt,
                required userPrompt,
                required maxTokens}) async =>
            '',
      );
      final transcript = _transcript([(0, 'Hello')]);
      await expectLater(
        notes.write(transcript, actionsTitle: 'A'),
        throwsStateError,
      );
      expect(
        await notes.write(transcript, actionsTitle: 'A', isStopped: () => true),
        isEmpty,
      );
    });
  });
}
