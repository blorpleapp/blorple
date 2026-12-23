import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/speech_segmenter.dart';

const _rate = SpeechWav.sampleRate;

/// Builds test sounds second by second.
class _Sound {
  final _samples = <int>[];
  final _random = math.Random(7);

  void _add(double seconds, double Function(int i) value) {
    for (var i = 0; i < (seconds * _rate).round(); i++) {
      _samples.add((value(i) * 32767).round().clamp(-32768, 32767));
    }
  }

  void silence(double seconds) => _add(seconds, (_) => 0);

  void noise(double seconds, double level) =>
      _add(seconds, (_) => (_random.nextDouble() * 2 - 1) * level);

  /// A buzz with overtones, five syllables a second, over a little noise.
  void voice(double seconds,
      {double hertz = 120, double level = 0.2, double tilt = 1}) {
    _add(seconds, (i) {
      final t = i / _rate;
      final syllable = 0.65 + 0.35 * math.sin(2 * math.pi * 5 * t);
      var sum = 0.0;
      var weights = 0.0;
      for (var k = 1; k <= 12; k++) {
        final weight = 1 / math.pow(k, tilt);
        sum += weight * math.sin(2 * math.pi * hertz * k * t);
        weights += weight;
      }
      return level * syllable * sum / weights +
          (_random.nextDouble() * 2 - 1) * 0.001;
    });
  }

  double get seconds => _samples.length / _rate;
  Int16List get samples => Int16List.fromList(_samples);
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('blorple_speech_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String save(_Sound sound, {Uint8List Function(Uint8List)? change}) {
    final bytes = speechWavBytes(sound.samples);
    return (File('${dir.path}/a.wav')
          ..writeAsBytesSync(change == null ? bytes : change(bytes)))
        .path;
  }

  void sane(List<SpeechPiece> pieces, _Sound sound) {
    var end = 0;
    for (final piece in pieces) {
      expect(piece.startMs, greaterThanOrEqualTo(end));
      expect(piece.lengthMs, inInclusiveRange(250, 15000));
      end = piece.endMs;
    }
    expect(end, lessThanOrEqualTo((sound.seconds * 1000).ceil()));
  }

  group('finding speech', () {
    test('times match the sound', () async {
      final sound = _Sound()
        ..noise(2, 0.001)
        ..voice(3)
        ..noise(1.5, 0.001)
        ..voice(2)
        ..noise(1, 0.001);
      final pieces = await findSpeech(save(sound));
      sane(pieces, sound);
      expect(pieces, hasLength(2));
      expect(pieces[0].startMs, closeTo(1850, 80));
      expect(pieces[0].endMs, closeTo(5150, 80));
      expect(pieces[1].startMs, closeTo(6350, 80));
      expect(pieces[1].endMs, closeTo(8650, 80));
    });

    test('silence, noise and a click are no speech', () {
      for (final sound in [
        _Sound()..silence(20),
        _Sound()..noise(20, 0.003),
        _Sound()..noise(20, 0.02),
        _Sound()
          ..silence(3)
          ..noise(0.05, 0.9)
          ..silence(3),
        _Sound()..silence(0.01),
      ]) {
        expect(findSpeechSync(save(sound)), isEmpty);
      }
    });

    test('quiet speech counts, and noise that changes does not', () {
      final sound = _Sound()
        ..noise(5, 0.0005)
        ..voice(2, level: 0.02)
        ..noise(5, 0.0005);
      expect(findSpeechSync(save(sound)), hasLength(1));
    });

    test('a short pause keeps a phrase together', () {
      final sound = _Sound()
        ..silence(1)
        ..voice(2)
        ..silence(0.3)
        ..voice(2)
        ..silence(1);
      expect(findSpeechSync(save(sound)), hasLength(1));
    });

    test('someone who never pauses is cut at quiet moments', () {
      final sound = _Sound()..voice(11);
      final start = sound.seconds;
      sound
        ..silence(0.2)
        ..voice(29);
      final pieces = findSpeechSync(save(sound));
      sane(pieces, sound);
      expect(pieces.length, greaterThanOrEqualTo(3));
      expect(pieces.first.endMs / 1000, closeTo(start + 0.1, 0.15));
      for (var i = 1; i < pieces.length; i++) {
        expect(pieces[i].startMs, pieces[i - 1].endMs); // Nothing is lost.
      }
    });

    test('three hours take seconds', () {
      final block = _Sound()
        ..voice(6)
        ..noise(4, 0.001);
      final hour = Int16List(_rate * 3600);
      final samples = block.samples;
      for (var i = 0; i < hour.length; i++) {
        hour[i] = samples[i % samples.length];
      }
      final path = (File('${dir.path}/long.wav')
            ..writeAsBytesSync(speechWavBytes(hour)))
          .path;
      final watch = Stopwatch()..start();
      expect(findSpeechSync(path), hasLength(360));
      expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    });
  });

  group('wav files', () {
    test('extra chunks, a wrong size and an odd end are fine', () {
      final sound = _Sound()
        ..silence(1)
        ..voice(1);
      final count = sound.samples.length;
      final extra = SpeechWav.tryOpen(
        save(
          sound,
          change: (b) => Uint8List.fromList([
            ...b.take(36),
            ...'LIST'.codeUnits, 3, 0, 0, 0, 1, 2, 3, 0, //
            ...b.skip(36),
          ]),
        ),
      )!;
      expect(extra.sampleCount, count);
      final unfinished = SpeechWav.tryOpen(
        save(sound,
            change: (b) => Uint8List.fromList([...b, 9])..fillRange(40, 44, 0)),
      )!;
      expect(unfinished.sampleCount, count);
    });

    test('other formats have to be converted', () {
      final sound = _Sound()..voice(1);
      expect(
        SpeechWav.tryOpen(save(sound, change: (b) => b..[22] = 2)),
        isNull,
      );
      expect(
        SpeechWav.tryOpen(save(sound, change: (b) => b..[24] = 0)),
        isNull,
      );
      expect(
        SpeechWav.tryOpen(save(sound, change: (_) => Uint8List(5))),
        isNull,
      );
    });

    test('a piece is read back as it was', () {
      final sound = _Sound()
        ..silence(1)
        ..voice(1);
      final wav = SpeechWav.tryOpen(save(sound))!;
      final piece = wav.samples(const SpeechPiece(1000, 1500));
      expect(piece, sound.samples.sublist(_rate, _rate * 3 ~/ 2));
      expect(wav.samples(const SpeechPiece(1900, 2500)).length, _rate ~/ 10);
    });
  });

  group('speaker guess', () {
    (String, List<SpeechPiece>) talk(List<(double, double)> voices) {
      final sound = _Sound();
      final pieces = <SpeechPiece>[];
      for (final (hertz, tilt) in voices) {
        final start = (sound.seconds * 1000).round();
        sound.voice(2, hertz: hertz, tilt: tilt);
        pieces.add(SpeechPiece(start, (sound.seconds * 1000).round()));
        sound.noise(0.6, 0.001);
      }
      return (save(sound), pieces);
    }

    test('two different voices alternate', () async {
      final (path, pieces) =
          talk([(110, 1.4), (220, 0.8), (110, 1.4), (110, 1.4), (220, 0.8)]);
      expect(
        await guessSpeakerChanges(path, pieces),
        [false, true, true, false, true],
      );
    });

    test('one voice that rises and falls stays one', () {
      final (path, pieces) =
          talk([(118, 1.1), (126, 1.1), (112, 1.0), (122, 1.2)]);
      expect(guessSpeakerChangesSync(path, pieces), everyElement(isFalse));
    });
  });

  test('loops are cut, normal repetition stays', () {
    expect(withoutLoops('so ${'thank you ' * 9}bye'), 'so thank you bye');
    expect(withoutLoops('no ' * 20), 'no');
    expect(withoutLoops('very very very good'), 'very very very good');
    expect(withoutLoops(''), '');
  });
}
