import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pocketllm_lite/features/media/domain/speech_models.dart';
import 'package:pocketllm_lite/services/audio_decoder.dart';
import 'package:pocketllm_lite/services/audio_transcription_service.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/inference_service_factory.dart';
import 'package:pocketllm_lite/services/keep_alive_service.dart';
import 'package:pocketllm_lite/services/model_storage_service.dart';
import 'package:pocketllm_lite/services/speech_recognizer.dart';
import 'package:pocketllm_lite/services/speech_segmenter.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

/// A recording with [phrases] spoken phrases of 1.5 s and 1 s pauses.
Future<String> writeSpeech(Directory folder, int phrases) async {
  final random = math.Random(3);
  final samples = <int>[];
  void add(double seconds, double Function(double t) value) {
    for (var i = 0; i < seconds * SpeechWav.sampleRate; i++) {
      final sound = value(i / SpeechWav.sampleRate) +
          (random.nextDouble() * 2 - 1) * 0.001;
      samples.add((sound * 32767).round());
    }
  }

  add(1, (_) => 0);
  for (var i = 0; i < phrases; i++) {
    add(
      1.5,
      (t) =>
          0.2 *
          (0.65 + 0.35 * math.sin(2 * math.pi * 5 * t)) *
          (math.sin(2 * math.pi * 130 * t) +
              math.sin(2 * math.pi * 260 * t) / 2),
    );
    add(1, (_) => 0);
  }
  final file = File('${folder.path}/speech.wav');
  await file.writeAsBytes(speechWavBytes(Int16List.fromList(samples)));
  return file.path;
}

class FakeRecognizer implements SpeechRecognizer {
  FakeRecognizer(this.answer);

  /// Called with the number of the piece, counted over all jobs.
  final Future<String> Function(int call) answer;
  int calls = 0;
  int disposed = 0;

  @override
  Future<String> recognize(Int16List samples) => answer(calls++);

  @override
  Future<void> dispose() async => disposed++;
}

class FakeModels extends ModelStorageService {
  FakeModels(Directory root) : super(directoryProvider: () async => root);

  Set<String> installed = {'whisper-tiny-en'};

  @override
  Future<Set<String>> installedSpeechModelIds() async => installed;
}

class SilentKeepAlive implements KeepAliveGateway {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

AudioTranscriptionService speechService({
  required Directory root,
  required StorageService storage,
  required BackgroundTaskService tasks,
  required FakeRecognizer recognizer,
  FakeModels? models,
  SpeechRoom room = SpeechRoom.ready,
  AudioDecoder decoder = const AudioDecoder(),
}) =>
    AudioTranscriptionService(
      storage: storage,
      tasks: tasks,
      models: models ?? FakeModels(root),
      makeRoom: (_) async => room,
      documentsDirectory: () async => root,
      decoder: decoder,
      loadRecognizer: (SpeechModel model, folder, language) async => recognizer,
      keepAlive: ProcessKeepAlive(gateway: SilentKeepAlive()),
    );
