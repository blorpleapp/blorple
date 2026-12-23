import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

/// The sound of a 16 kHz mono 16-bit WAV file, read in parts.
class SpeechWav {
  SpeechWav._(this.path, this._dataOffset, this.sampleCount);

  static const sampleRate = 16000;

  final String path;
  final int _dataOffset;
  final int sampleCount;

  int get durationMs => sampleCount * 1000 ~/ sampleRate;

  /// Null when [path] is not such a file and has to be converted first.
  static SpeechWav? tryOpen(String path) {
    final file = File(path).openSync();
    try {
      final length = file.lengthSync();
      final riff = file.readSync(12);
      if (riff.length < 12 ||
          _tag(riff, 0) != 'RIFF' ||
          _tag(riff, 8) != 'WAVE') {
        return null;
      }
      var offset = 12;
      var suitable = false;
      while (offset + 8 <= length) {
        file.setPositionSync(offset);
        final header = file.readSync(8);
        final tag = _tag(header, 0);
        final size = ByteData.sublistView(header).getUint32(4, Endian.little);
        final body = offset + 8;
        if (tag == 'fmt ') {
          final format = file.readSync(16);
          if (format.length < 16) return null;
          final data = ByteData.sublistView(format);
          final kind = data.getUint16(0, Endian.little);
          suitable = (kind == 1 || kind == 0xfffe) &&
              data.getUint16(2, Endian.little) == 1 &&
              data.getUint32(4, Endian.little) == sampleRate &&
              data.getUint16(14, Endian.little) == 16;
        } else if (tag == 'data') {
          if (!suitable) return null;
          // A recorder that was killed leaves a wrong size behind.
          final available = length - body;
          final bytes = size == 0 || size > available ? available : size;
          return SpeechWav._(path, body, bytes ~/ 2);
        }
        offset = body + size + (size & 1);
      }
      return null;
    } finally {
      file.closeSync();
    }
  }

  static String _tag(Uint8List bytes, int at) =>
      String.fromCharCodes(bytes, at, at + 4);

  /// Samples from [start], fewer than [count] at the end of the file.
  Int16List _read(RandomAccessFile file, int start, int count) {
    final available = math.max(0, math.min(count, sampleCount - start));
    file.setPositionSync(_dataOffset + start * 2);
    final bytes = file.readSync(available * 2);
    // Copied, so the view starts at an even address.
    return Uint8List.fromList(bytes).buffer.asInt16List(0, bytes.length ~/ 2);
  }

  Int16List samples(SpeechPiece piece) {
    final file = File(path).openSync();
    try {
      final start = piece.startMs * sampleRate ~/ 1000;
      return _read(file, start, piece.lengthMs * sampleRate ~/ 1000);
    } finally {
      file.closeSync();
    }
  }
}

/// A 16 kHz mono 16-bit WAV file with [samples].
Uint8List speechWavBytes(Int16List samples) {
  final data = samples.lengthInBytes;
  final bytes = Uint8List(44 + data);
  final view = ByteData.sublistView(bytes);
  void tag(int at, String text) => bytes.setAll(at, text.codeUnits);
  tag(0, 'RIFF');
  view.setUint32(4, 36 + data, Endian.little);
  tag(8, 'WAVEfmt ');
  view
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, SpeechWav.sampleRate, Endian.little)
    ..setUint32(28, SpeechWav.sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  tag(36, 'data');
  view.setUint32(40, data, Endian.little);
  bytes.setAll(44, samples.buffer.asUint8List(samples.offsetInBytes, data));
  return bytes;
}

/// A stretch of speech between two pauses.
class SpeechPiece {
  const SpeechPiece(this.startMs, this.endMs);

  final int startMs;
  final int endMs;

  int get lengthMs => endMs - startMs;

  @override
  bool operator ==(Object other) =>
      other is SpeechPiece && other.startMs == startMs && other.endMs == endMs;
  @override
  int get hashCode => Object.hash(startMs, endMs);
  @override
  String toString() => '$startMs-$endMs';
}

/// Finds where people speak, so each piece can be recognized on its own.
///
/// The times of a transcript come from here and not from the speech model:
/// models return none, or unreliable ones, and invent words during silence.
Future<List<SpeechPiece>> findSpeech(String wavPath) =>
    Isolate.run(() => findSpeechSync(wavPath));

const _frameMs = 30;
const _frame = SpeechWav.sampleRate * _frameMs ~/ 1000;
const _hangover = 400 ~/ _frameMs;
const _paddingMs = 150;
const _shortestMs = 250;
const _joinMs = 350;
const _longestMs = 15000;
const _earliestCutMs = 8000;

List<SpeechPiece> findSpeechSync(String wavPath) {
  final wav = SpeechWav.tryOpen(wavPath);
  if (wav == null) throw const FormatException('Not a 16 kHz mono WAV file.');
  final frames = wav.sampleCount ~/ _frame;
  if (frames == 0) return const [];

  // One byte pair per frame: under 2 MB for three hours.
  final loudness = Float32List(frames);
  final hissing = Uint8List(frames);
  _measure(wav, loudness, hissing);
  final floors = _noiseFloors(loudness);

  final raw = <(int, int)>[];
  int? start;
  var last = 0;
  for (var i = 0; i < frames; i++) {
    final above = loudness[i] - floors[i ~/ _framesPerFloor];
    if (start == null) {
      if (above >= 9) {
        start = i;
        last = i;
      }
    } else if (above >= 6 || above >= 3 && hissing[i] == 1) {
      last = i;
    } else if (i - last > _hangover) {
      raw.add((start, last + 1));
      start = null;
    }
  }
  if (start != null) raw.add((start, last + 1));

  final pieces = <SpeechPiece>[];
  for (final (from, to) in raw) {
    if ((to - from) * _frameMs < _shortestMs) continue;
    final startMs = math.max(
      pieces.isEmpty ? 0 : pieces.last.endMs,
      from * _frameMs - _paddingMs,
    );
    final endMs = math.min(wav.durationMs, to * _frameMs + _paddingMs);
    if (pieces.isNotEmpty &&
        startMs - pieces.last.endMs < _joinMs &&
        endMs - pieces.last.startMs <= _longestMs) {
      pieces.last = SpeechPiece(pieces.last.startMs, endMs);
    } else {
      pieces.add(SpeechPiece(startMs, endMs));
    }
  }
  return [for (final piece in pieces) ..._cut(piece, loudness)];
}

void _measure(SpeechWav wav, Float32List loudness, Uint8List hissing) {
  const atOnce = 1000;
  final file = File(wav.path).openSync();
  try {
    for (var first = 0; first < loudness.length; first += atOnce) {
      final samples = wav._read(file, first * _frame, atOnce * _frame);
      final count = math.min(atOnce, samples.length ~/ _frame);
      for (var f = 0; f < count; f++) {
        // Without the mean, a microphone with an offset sounds loud.
        var sum = 0;
        for (var i = 0; i < _frame; i++) {
          sum += samples[f * _frame + i];
        }
        final mean = sum / _frame;
        var energy = 0.0;
        var crossings = 0;
        var before = samples[f * _frame] - mean;
        for (var i = 0; i < _frame; i++) {
          final value = samples[f * _frame + i] - mean;
          energy += value * value;
          if (value < 0 != before < 0) crossings++;
          before = value;
        }
        final rms = math.sqrt(energy / _frame) / 32768;
        loudness[first + f] = 20 * math.log(math.max(rms, 1e-5)) / math.ln10;
        // Consonants such as s and f are quiet but cross zero often.
        hissing[first + f] = crossings > _frame * 0.25 ? 1 : 0;
      }
    }
  } finally {
    file.closeSync();
  }
}

const _framesPerFloor = 1000 ~/ _frameMs;

/// How loud the background is around each second.
List<double> _noiseFloors(Float32List loudness) {
  const around = 15 * _framesPerFloor;
  final count = loudness.length ~/ _framesPerFloor + 1;
  return List.generate(count, (second) {
    final middle = second * _framesPerFloor;
    final from = math.max(0, middle - around);
    final to = math.min(loudness.length, middle + around);
    final window = Float32List.fromList(loudness.sublist(from, to))..sort();
    final quiet = window.isEmpty ? -100.0 : window[window.length ~/ 10];
    // Not below -65, or the hiss after digital silence counts as speech. Not
    // above -35, or someone who never pauses counts as background.
    return quiet.clamp(-65.0, -35.0);
  }, growable: false);
}

/// Cuts a piece that is too long for the model at its quietest moment.
Iterable<SpeechPiece> _cut(SpeechPiece piece, Float32List loudness) sync* {
  var start = piece.startMs;
  while (piece.endMs - start > _longestMs) {
    // Leaves enough for the last part to have words in it.
    final latest = math.min(start + _longestMs, piece.endMs - 1000);
    var best = latest ~/ _frameMs;
    var quietest = double.infinity;
    for (var i = (start + _earliestCutMs) ~/ _frameMs;
        i < latest ~/ _frameMs;
        i++) {
      var sum = 0.0;
      for (var j = i - 2; j <= i + 2; j++) {
        sum += loudness[j.clamp(0, loudness.length - 1)];
      }
      if (sum < quietest) {
        quietest = sum;
        best = i;
      }
    }
    final cut = best * _frameMs;
    yield SpeechPiece(start, cut);
    start = cut;
  }
  yield SpeechPiece(start, piece.endMs);
}

/// Marks pieces that sound like someone else than the piece before.
///
/// A guess from pitch and timbre. It does not know who speaks, and one person
/// who laughs or whispers can look like two.
Future<List<bool>> guessSpeakerChanges(
  String wavPath,
  List<SpeechPiece> pieces,
) =>
    Isolate.run(() => guessSpeakerChangesSync(wavPath, pieces));

List<bool> guessSpeakerChangesSync(String wavPath, List<SpeechPiece> pieces) {
  final wav = SpeechWav.tryOpen(wavPath);
  if (wav == null) throw const FormatException('Not a 16 kHz mono WAV file.');
  _Voice? before;
  var beforeEnd = 0;
  return [
    for (final piece in pieces)
      () {
        final voice = _Voice.of(wav.samples(piece));
        final previous = before;
        final pause = piece.startMs - beforeEnd;
        // Too little voiced sound says nothing; keep comparing with the last
        // voice that was clear.
        if (voice == null) return false;
        before = voice;
        beforeEnd = piece.endMs;
        return previous != null &&
            previous.distance(voice) > (pause > 800 ? 1.0 : 1.25);
      }(),
  ];
}

class _Voice {
  _Voice(this.pitch, this.bands);

  final double pitch;
  final List<double> bands;

  static const _size = 1024;
  static final _edges = [
    for (var i = 0; i <= 10; i++) (100 * math.pow(40, i / 10)).toDouble(),
  ];

  static _Voice? of(Int16List samples) {
    final pitches = <double>[];
    final sums = List.filled(10, 0.0);
    // Up to about 60 looks per piece are enough and keep long ones quick.
    final step = math.max(_size ~/ 2, samples.length ~/ 60);
    for (var at = 0; at + _size <= samples.length; at += step) {
      final frame = Float64List(_size);
      var mean = 0.0;
      for (var i = 0; i < _size; i++) {
        mean += samples[at + i];
      }
      mean /= _size;
      var energy = 0.0;
      for (var i = 0; i < _size; i++) {
        frame[i] = samples[at + i] - mean;
        energy += frame[i] * frame[i];
      }
      if (math.sqrt(energy / _size) < 150) continue;
      final pitch = _pitchOf(frame);
      if (pitch == null) continue;
      pitches.add(pitch);
      final power = _bandsOf(frame);
      for (var b = 0; b < 10; b++) {
        sums[b] += power[b];
      }
    }
    if (pitches.length < 4) return null;
    pitches.sort();
    final logs = [
      for (final sum in sums) math.log(sum / pitches.length + 1),
    ];
    final mean = logs.reduce((a, b) => a + b) / 10;
    return _Voice(
      pitches[pitches.length ~/ 2],
      [for (final value in logs) value - mean],
    );
  }

  /// Around 1 for a clear difference: about five semitones of pitch, or a
  /// different sound at the same pitch.
  double distance(_Voice other) {
    final semitones = 12 * (math.log(pitch / other.pitch) / math.ln2).abs();
    var shape = 0.0;
    for (var b = 0; b < 10; b++) {
      final difference = bands[b] - other.bands[b];
      shape += difference * difference;
    }
    return semitones / 5 + math.sqrt(shape / 10) / 4;
  }

  static double? _pitchOf(Float64List frame) {
    const shortest = SpeechWav.sampleRate ~/ 400;
    const longest = SpeechWav.sampleRate ~/ 70;
    var zero = 0.0;
    const window = _size - longest;
    for (var i = 0; i < window; i++) {
      zero += frame[i] * frame[i];
    }
    final scores = Float64List(longest + 1);
    var top = 0.0;
    for (var lag = shortest; lag <= longest; lag++) {
      var sum = 0.0;
      var shifted = 0.0;
      for (var i = 0; i < window; i++) {
        sum += frame[i] * frame[i + lag];
        shifted += frame[i + lag] * frame[i + lag];
      }
      scores[lag] = sum / math.sqrt(zero * shifted + 1);
      top = math.max(top, scores[lag]);
    }
    if (top < 0.5) return null; // Not voiced.
    // The first peak near the top: later ones are multiples of the pitch.
    for (var lag = shortest + 1; lag < longest; lag++) {
      if (scores[lag] >= top * 0.9 &&
          scores[lag] >= scores[lag - 1] &&
          scores[lag] >= scores[lag + 1]) {
        return SpeechWav.sampleRate / lag;
      }
    }
    return null;
  }

  static List<double> _bandsOf(Float64List frame) {
    final real = Float64List(_size);
    final imaginary = Float64List(_size);
    for (var i = 0; i < _size; i++) {
      real[i] =
          frame[i] * (0.5 - 0.5 * math.cos(2 * math.pi * i / (_size - 1)));
    }
    _fft(real, imaginary);
    final bands = List.filled(10, 0.0);
    for (var i = 1; i < _size ~/ 2; i++) {
      final hertz = i * SpeechWav.sampleRate / _size;
      for (var b = 0; b < 10; b++) {
        if (hertz >= _edges[b] && hertz < _edges[b + 1]) {
          bands[b] += real[i] * real[i] + imaginary[i] * imaginary[i];
          break;
        }
      }
    }
    return bands;
  }

  static void _fft(Float64List re, Float64List im) {
    final n = re.length;
    for (var i = 1, j = 0; i < n; i++) {
      var bit = n >> 1;
      for (; j & bit != 0; bit >>= 1) {
        j ^= bit;
      }
      j ^= bit;
      if (i < j) {
        final r = re[i];
        re[i] = re[j];
        re[j] = r;
        final m = im[i];
        im[i] = im[j];
        im[j] = m;
      }
    }
    for (var length = 2; length <= n; length <<= 1) {
      final angle = -2 * math.pi / length;
      for (var start = 0; start < n; start += length) {
        for (var k = 0; k < length ~/ 2; k++) {
          final c = math.cos(angle * k);
          final s = math.sin(angle * k);
          final a = start + k;
          final b = a + length ~/ 2;
          final r = re[b] * c - im[b] * s;
          final m = re[b] * s + im[b] * c;
          re[b] = re[a] - r;
          im[b] = im[a] - m;
          re[a] += r;
          im[a] += m;
        }
      }
    }
  }
}

final _space = RegExp(r'\s+');

/// Speech models can get stuck on a phrase. More than six in a row of the same
/// one to four words become one.
String withoutLoops(String text) {
  final words = text.trim().split(_space);
  final kept = <String>[];
  var i = 0;
  while (i < words.length) {
    var skipped = false;
    for (var size = 1; size <= 4 && !skipped; size++) {
      var times = 1;
      while (_same(words, i, i + times * size, size)) {
        times++;
      }
      if (times > 6) {
        kept.addAll(words.sublist(i, i + size));
        i += times * size;
        skipped = true;
      }
    }
    if (!skipped) kept.add(words[i++]);
  }
  return kept.join(' ');
}

bool _same(List<String> words, int a, int b, int size) {
  if (b + size > words.length) return false;
  for (var i = 0; i < size; i++) {
    if (words[a + i].toLowerCase() != words[b + i].toLowerCase()) return false;
  }
  return true;
}
