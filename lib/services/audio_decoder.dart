import 'dart:io';

import 'package:flutter/services.dart';

import 'speech_segmenter.dart';

enum AudioProblem { missing, noSound, unsupported, tooLong, broken, cancelled }

class AudioDecodeException implements Exception {
  const AudioDecodeException(this.problem);

  final AudioProblem problem;

  @override
  String toString() => 'AudioDecodeException(${problem.name})';
}

/// A recording as 16 kHz mono WAV. [release] deletes it when it is a copy.
class DecodedAudio {
  const DecodedAudio(this.path, {this.isTemporary = false});

  final String path;
  final bool isTemporary;

  Future<void> release() async {
    if (!isTemporary) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      // The system clears the cache folder.
    }
  }
}

/// Reads any recording the phone can play. Nothing leaves the phone.
class AudioDecoder {
  const AudioDecoder();

  static const _channel = MethodChannel('pocketllm_lite/audio_decoder');

  Future<DecodedAudio> open(String path, {required String jobId}) async {
    final file = File(path);
    if (!await file.exists() || await file.length() == 0) {
      throw const AudioDecodeException(AudioProblem.missing);
    }
    if (SpeechWav.tryOpen(path) != null) return DecodedAudio(path);
    try {
      final decoded = await _channel.invokeMethod<String>('decode', {
        'id': jobId,
        'path': path,
      });
      return DecodedAudio(decoded!, isTemporary: true);
    } on PlatformException catch (error) {
      throw AudioDecodeException(
        switch (error.code) {
          'AUDIO_NO_TRACK' => AudioProblem.noSound,
          'AUDIO_NO_CODEC' => AudioProblem.unsupported,
          'AUDIO_TOO_LONG' => AudioProblem.tooLong,
          'AUDIO_CANCELLED' => AudioProblem.cancelled,
          _ => AudioProblem.broken,
        },
      );
    } on MissingPluginException {
      throw const AudioDecodeException(AudioProblem.unsupported);
    }
  }

  Future<void> cancel(String jobId) async {
    try {
      await _channel.invokeMethod<void>('cancel', {'id': jobId});
    } on MissingPluginException {
      // Nothing to stop.
    }
  }
}
