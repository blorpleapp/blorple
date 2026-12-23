import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:pocketllm_lite/core/domain/background_task.dart';
import 'package:pocketllm_lite/features/media/domain/speech_models.dart';
import 'package:pocketllm_lite/features/media/domain/transcript.dart';
import 'package:pocketllm_lite/services/audio_decoder.dart';
import 'package:pocketllm_lite/services/audio_transcription_service.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/inference_service_factory.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

import '../features/media/speech_test_kit.dart';

class _FailingDecoder extends AudioDecoder {
  const _FailingDecoder(this.problem);
  final AudioProblem problem;

  @override
  Future<DecodedAudio> open(String path, {required String jobId}) async =>
      throw AudioDecodeException(problem);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late StorageService storage;
  late BackgroundTaskService tasks;
  late FakeModels models;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('blorple_transcripts_');
    storage = StorageService();
    await storage.init(testPath: root.path);
    tasks = BackgroundTaskService();
    await tasks.init();
    models = FakeModels(root);
  });

  tearDown(() async {
    await tasks.dispose();
    await Hive.close();
    await root.delete(recursive: true);
  });

  AudioTranscriptionService service(
    FakeRecognizer recognizer, {
    SpeechRoom room = SpeechRoom.ready,
    AudioDecoder decoder = const AudioDecoder(),
  }) =>
      speechService(
        root: root,
        storage: storage,
        tasks: tasks,
        recognizer: recognizer,
        models: models,
        room: room,
        decoder: decoder,
      );

  Future<Transcript> create(
    AudioTranscriptionService service, {
    int phrases = 4,
  }) async =>
      service.create(
        filePath: await writeSpeech(root, phrases),
        name: 'Meeting',
        language: 'en',
        model: speechModels.first,
      );

  test('times come from the sound, and the job ends as done', () async {
    final recognizer = FakeRecognizer((call) async => 'phrase $call');
    final transcripts = service(recognizer);
    final created = await create(transcripts);
    await transcripts.run(created.id);

    final done = storage.getTranscript(created.id)!;
    expect(done.state, TranscriptState.done);
    expect(done.lines.map((line) => line.text), [
      for (var i = 0; i < 4; i++) 'phrase $i',
    ]);
    for (final (index, line) in done.lines.indexed) {
      expect(line.startMs, closeTo(1000 + index * 2500, 250));
      expect(line.endMs, closeTo(2500 + index * 2500, 450));
    }
    expect(done.durationMs, closeTo(11000, 5));
    expect(recognizer.disposed, 1);
    expect(transcripts.live.value, isNull);
    expect(tasks.snapshot.single.state, BackgroundTaskState.completed);
    // The recording was copied to the app's own ones.
    expect(File(done.audioPath!).existsSync(), isTrue);
    expect(done.audioPath, contains('audio'));
  });

  test('a stopped job goes on where it was', () async {
    late AudioTranscriptionService transcripts;
    Future<void>? stopping;
    final recognizer = FakeRecognizer((call) async {
      if (call == 1) stopping = transcripts.stop();
      return 'phrase $call';
    });
    transcripts = service(recognizer);
    final created = await create(transcripts);
    await transcripts.run(created.id);
    await stopping;

    final stopped = storage.getTranscript(created.id)!;
    expect(stopped.state, TranscriptState.stopped);
    expect(stopped.lines, hasLength(2));
    expect(tasks.snapshot.single.state, BackgroundTaskState.cancelled);

    await transcripts.run(created.id);
    final done = storage.getTranscript(created.id)!;
    expect(done.state, TranscriptState.done);
    expect(done.lines.map((line) => line.text), [
      for (var i = 0; i < 4; i++) 'phrase $i',
    ]);
  });

  test('one failed piece is marked and the job goes on', () async {
    final transcripts = service(
      FakeRecognizer(
        (call) async => call == 1 ? throw StateError('no') : 'phrase $call',
      ),
    );
    final created = await create(transcripts);
    await transcripts.run(created.id);
    final done = storage.getTranscript(created.id)!;
    expect(done.state, TranscriptState.done);
    expect(done.lines[1].text, AudioTranscriptionService.notUnderstood);
    expect(done.lines, hasLength(4));
  });

  test('three failures in a row stop, and are tried again later', () async {
    var broken = true;
    final transcripts = service(
      FakeRecognizer(
        (call) async =>
            broken && call > 0 ? throw StateError('no') : 'phrase $call',
      ),
    );
    final created = await create(transcripts);
    await transcripts.run(created.id);
    final failed = storage.getTranscript(created.id)!;
    expect(failed.state, TranscriptState.failed);
    expect(failed.problem, TranscriptProblem.engine.name);
    expect(failed.lines.map((line) => line.text), ['phrase 0']);
    expect(tasks.snapshot.single.state, BackgroundTaskState.failed);

    broken = false;
    await transcripts.run(created.id);
    final done = storage.getTranscript(created.id)!;
    expect(done.state, TranscriptState.done);
    expect(done.problem, isNull);
    expect(done.lines, hasLength(4));
    expect(
      done.lines.map((line) => line.text),
      isNot(contains(AudioTranscriptionService.notUnderstood)),
    );
  });

  test('empty pieces are left out and loops are cut', () async {
    final transcripts = service(
      FakeRecognizer(
        (call) async => call == 0 ? '' : 'thank you ' * 12,
      ),
    );
    final created = await create(transcripts, phrases: 2);
    await transcripts.run(created.id);
    expect(
      storage.getTranscript(created.id)!.lines.map((line) => line.text),
      ['thank you'],
    );
  });

  test('silence and pieces without words say so', () async {
    final transcripts = service(FakeRecognizer((_) async => ''));
    for (final phrases in [0, 2]) {
      final created = await create(transcripts, phrases: phrases);
      await transcripts.run(created.id);
      final failed = storage.getTranscript(created.id)!;
      expect(failed.problem, TranscriptProblem.noSpeech.name);
      expect(failed.isEmpty, isTrue);
    }
  });

  test('every reason to stop is kept', () async {
    Future<String?> problem(AudioTranscriptionService transcripts) async {
      final created = await create(transcripts, phrases: 1);
      await transcripts.run(created.id);
      return storage.getTranscript(created.id)!.problem;
    }

    final recognizer = FakeRecognizer((_) async => 'x');
    expect(
      await problem(service(recognizer, room: SpeechRoom.busy)),
      TranscriptProblem.replyRunning.name,
    );
    expect(
      await problem(service(recognizer, room: SpeechRoom.tooSmall)),
      TranscriptProblem.lowMemory.name,
    );
    for (final audio in AudioProblem.values) {
      if (audio == AudioProblem.cancelled) continue;
      expect(
        await problem(service(recognizer, decoder: _FailingDecoder(audio))),
        audio.name,
      );
    }
    models.installed = {};
    expect(
      await problem(service(recognizer)),
      TranscriptProblem.noModel.name,
    );
    expect(recognizer.calls, 0);
  });

  test('a change made during the job is kept', () async {
    late AudioTranscriptionService transcripts;
    late Transcript created;
    transcripts = service(
      FakeRecognizer((call) async {
        if (call == 1) {
          await transcripts.update(
            created.id,
            (item) => item.copyWith(
              name: 'Renamed',
              lines: [item.lines.first.copyWith(text: 'edited')],
            ),
          );
        }
        return 'phrase $call';
      }),
    );
    created = await create(transcripts, phrases: 3);
    await transcripts.run(created.id);
    final done = storage.getTranscript(created.id)!;
    expect(done.name, 'Renamed');
    expect(done.lines.first.text, 'edited');
    expect(done.lines, hasLength(3));
  });

  test('one job at a time', () async {
    final wait = Completer<String>();
    final transcripts = service(FakeRecognizer((_) => wait.future));
    final created = await create(transcripts, phrases: 1);
    final job = transcripts.run(created.id);
    expect(() => transcripts.run(created.id), throwsStateError);
    wait.complete('done');
    await job;
    expect(transcripts.isBusy, isFalse);
  });

  test('deleting takes the recording along unless it is still used', () async {
    final transcripts = service(FakeRecognizer((_) async => 'x'));
    final first = await create(transcripts, phrases: 1);
    final second = await transcripts.create(
      filePath: first.audioPath!,
      name: 'Again',
      language: 'en',
      model: speechModels.first,
    );
    expect(second.audioPath, first.audioPath);
    await transcripts.delete(first.id);
    expect(File(second.audioPath!).existsSync(), isTrue);
    await transcripts.delete(second.id);
    expect(File(second.audioPath!).existsSync(), isFalse);
    expect(storage.getTranscripts(), isEmpty);
  });

  test('old transcripts move in once, without invented times', () async {
    final old = await tasks.create(
      type: BackgroundTaskType.transcription,
      title: 'Transcribe talk.wav',
      source: '/gone/talk.wav',
    );
    await tasks.complete(
      old.id,
      metadata: {
        'resultId': 'tx_1',
        'text': 'Hello there',
        'fileName': 'talk.wav',
        'createdAt': '2026-10-01T10:00:00.000Z',
        'language': 'en',
      },
    );
    await storage.saveTranscript(
      Transcript(
        id: 'left',
        name: 'Left running',
        createdAt: DateTime(2026),
        language: 'en',
        modelId: 'whisper-tiny-en',
      ),
    );
    await service(FakeRecognizer((_) async => 'x')).restore();
    await service(FakeRecognizer((_) async => 'x')).restore();

    final moved = storage.getTranscript('tx_1')!;
    expect(moved.flatText, 'Hello there');
    expect(moved.lines, isEmpty);
    expect(moved.toSrt(), isEmpty);
    expect(moved.createdAt.toUtc(), DateTime.utc(2026, 10, 1, 10));
    expect(tasks.snapshot, isEmpty);
    expect(storage.getTranscripts(), hasLength(2));
    expect(storage.getTranscript('left')!.state, TranscriptState.stopped);
  });

  test('a backup carries the text, never the recording', () async {
    final transcripts = service(FakeRecognizer((_) async => 'spoken'));
    final created = await create(transcripts, phrases: 1);
    await transcripts.run(created.id);
    await transcripts.update(
      created.id,
      (item) => item.copyWith(knowledgeIds: ['doc'], notes: 'Notes'),
    );
    final backup = storage.exportBackupData();
    final saved = (backup['transcripts'] as List).single as Map;
    expect(saved.containsKey('audioPath'), isFalse);
    expect(saved.containsKey('knowledgeIds'), isFalse);

    // On this phone the recording is found again.
    await storage.restoreBackupDataAtomically(backup);
    expect(storage.getTranscript(created.id)!.audioPath, isNotNull);
    expect(storage.getTranscript(created.id)!.knowledgeIds, ['doc']);

    await storage.deleteTranscript(created.id);
    final counts = await storage.restoreBackupDataAtomically(backup);
    expect(counts['transcripts'], 1);
    final restored = storage.getTranscript(created.id)!;
    expect(restored.text, 'spoken');
    expect(restored.notes, 'Notes');
    expect(restored.audioPath, isNull);

    await storage.deleteTranscript(created.id);
    await storage.importData(backup);
    expect(storage.getTranscript(created.id)!.text, 'spoken');
  });

  test('speaker marks come and go without touching the text', () async {
    final transcripts = service(FakeRecognizer((call) async => 'p$call'));
    final created = await create(transcripts, phrases: 3);
    await transcripts.run(created.id);
    await transcripts.guessSpeakers(created.id, true);
    final guessed = storage.getTranscript(created.id)!;
    expect(guessed.speakersGuessed, isTrue);
    expect(guessed.lines.any((line) => line.speakerChange), isFalse);
    await transcripts.guessSpeakers(created.id, false);
    expect(storage.getTranscript(created.id)!.speakersGuessed, isFalse);
    expect(guessed.text, 'p0\np1\np2');
  });
}
