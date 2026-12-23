import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/media/domain/transcript.dart';
import 'package:pocketllm_lite/features/media/presentation/screens/transcript_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/audio_recording_service.dart';
import 'package:pocketllm_lite/services/background_task_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

import 'speech_test_kit.dart';

class _Storage extends StorageService {
  final _items = <String, Transcript>{};
  final _changes = ValueNotifier(0);

  @override
  Listenable get transcriptsListenable => _changes;
  @override
  List<Transcript> getTranscripts() => _items.values.toList();
  @override
  Transcript? getTranscript(String id) => _items[id];
  @override
  Future<void> saveTranscript(Transcript transcript) async {
    _items[transcript.id] = transcript;
    _changes.value++;
  }

  @override
  Future<void> deleteTranscript(String id) async {
    _items.remove(id);
    _changes.value++;
  }
}

class _Player implements AudioRecordingService {
  @override
  final ValueNotifier<AudioRecordingState> state =
      ValueNotifier(const AudioRecordingState());
  final positions = StreamController<Duration>.broadcast(sync: true);
  final played = <Duration>[];

  @override
  String? playingPath;
  @override
  Stream<Duration> get position => positions.stream;

  @override
  Future<void> playFrom(String filePath, Duration at) async {
    playingPath = filePath;
    played.add(at);
    state.value = const AudioRecordingState(isPlaying: true);
  }

  @override
  Future<void> pausePlayback() async =>
      state.value = const AudioRecordingState();
  @override
  Future<void> stopPlayback() => pausePlayback();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory root;
  late File audio;
  late _Storage storage;
  late _Player player;

  setUp(() {
    root = Directory.systemTemp.createTempSync('blorple_transcript_page_');
    audio = File('${root.path}/a.wav')..writeAsBytesSync([1]);
    storage = _Storage();
    player = _Player();
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<void> open(
    WidgetTester tester, {
    int lines = 6,
    int? at,
    String? audioPath,
    TranscriptState state = TranscriptState.done,
    String? problem,
  }) async {
    await storage.saveTranscript(
      Transcript(
        id: 't',
        name: 'Garden talk',
        createdAt: DateTime(2026),
        language: 'en',
        modelId: 'whisper-tiny-en',
        audioPath: audioPath ?? audio.path,
        durationMs: lines * 3000,
        state: state,
        problem: problem,
        lines: [
          for (var i = 0; i < lines; i++)
            TranscriptLine(
              startMs: i * 3000,
              endMs: i * 3000 + 2000,
              text: 'Line number $i${i % 3 == 0 ? ' with a longer text that '
                  'needs more than one row on a phone' : ''}',
              speakerChange: i == 1,
            ),
        ],
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          audioRecordingServiceProvider.overrideWithValue(player),
          audioTranscriptionServiceProvider.overrideWithValue(
            speechService(
              root: root,
              storage: storage,
              tasks: BackgroundTaskService(),
              recognizer: FakeRecognizer((_) async => 'x'),
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TranscriptScreen(id: 't', openAtMs: at),
        ),
      ),
    );
    // Whether the recording exists is asked of the real file system.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump();
  }

  Future<void> tapLine(WidgetTester tester, String text) async {
    await tester.tap(find.textContaining(text));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump();
  }

  bool isCurrent(WidgetTester tester, String label) => tester
      .widgetList<Semantics>(find.byType(Semantics))
      .where((item) => item.properties.label == label)
      .single
      .properties
      .selected!;

  testWidgets('a tap plays from that line, and the line played is marked',
      (tester) async {
    await open(tester);
    expect(find.text('Speaker change (guess)'), findsOneWidget);
    await tapLine(tester, 'Line number 2');
    expect(player.played, [const Duration(seconds: 6)]);
    expect(isCurrent(tester, '00:06, Line number 2'), isTrue);

    player.positions.add(const Duration(milliseconds: 12100));
    await tester.pump();
    expect(isCurrent(tester, '00:12, Line number 4'), isTrue);
    expect(isCurrent(tester, '00:06, Line number 2'), isFalse);
    expect(find.text('00:12 of 00:18'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('without the recording the text stays and it says why',
      (tester) async {
    await open(tester, audioPath: '${root.path}/gone.wav');
    expect(find.byTooltip('Play'), findsNothing);
    await tapLine(tester, 'Line number 2');
    expect(player.played, isEmpty);
    expect(
      find.text('The recording is no longer on this phone. The text stays.'),
      findsOneWidget,
    );
  });

  testWidgets('a line can be corrected', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Edit text'));
    await tester.pumpAndSettle();
    await tapLine(tester, 'Line number 2');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Corrected');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(player.played, isEmpty);
    expect(storage.getTranscript('t')!.lines[2].text, 'Corrected');
    expect(find.text('Corrected'), findsOneWidget);
  });

  testWidgets('search keeps the lines that match', (tester) async {
    await open(tester, lines: 300);
    await tester.tap(find.byTooltip('Search in the text'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'number 217');
    await tester.pumpAndSettle();
    expect(find.text('Line number 217'), findsOneWidget);
    expect(find.text('Line number 1'), findsNothing);
  });

  testWidgets('opens thousands of lines at the time of a source',
      (tester) async {
    await open(tester, lines: 3000, at: 2500 * 3000 + 999);
    await tester.pumpAndSettle();
    expect(find.text('Line number 2500'), findsOneWidget);
    expect(isCurrent(tester, '2:05:00, Line number 2500'), isTrue);
  });

  testWidgets('a stopped job says where, a failed one why', (tester) async {
    await open(tester, state: TranscriptState.stopped);
    expect(find.text('Stopped at 00:00'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    await open(
      tester,
      state: TranscriptState.failed,
      problem: 'noModel',
    );
    await tester.pump();
    expect(
      find.text('The speech model is not on this phone.'),
      findsOneWidget,
    );
  });

  testWidgets('the menu guesses speakers and deletes', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Guess speaker changes'), findsOneWidget);
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(
      find.text('The text and the recording are deleted from this phone.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(storage.getTranscript('t'), isNotNull);
  });
}
