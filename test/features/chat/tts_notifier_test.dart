import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/audio_provider.dart';
import 'package:pocketllm_lite/features/settings/presentation/providers/voice_settings_provider.dart';
import 'package:pocketllm_lite/services/audio_focus_bridge.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/voice_reply_utils.dart';

class _InMemoryStorage extends StorageService {
  final Map<String, dynamic> settings = {};

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) {
    return settings.containsKey(key) ? settings[key] : defaultValue;
  }

  @override
  Future<void> saveSetting(String key, dynamic value) async {
    settings[key] = value;
  }

  @override
  Future<void> deleteSetting(String key) async {
    settings.remove(key);
  }
}

class _FakeTtsEngine implements TtsEngine {
  final List<String> spoken = [];
  final List<String> setLanguages = [];
  final List<Map<String, String>> setVoices = [];
  final List<double> setRates = [];
  int stopCount = 0;

  void Function()? _onComplete;
  void Function()? onCancel;

  void completeCurrent() => _onComplete?.call();

  @override
  Future<Map<String, String>?> getDefaultVoice() async =>
      const {'name': 'device-default', 'locale': 'de-DE'};

  @override
  Future<List<SystemTtsVoice>> getVoices() async => const [
        SystemTtsVoice(
          name: 'en-local',
          locale: 'en-US',
          networkRequired: false,
        ),
        SystemTtsVoice(
          name: 'en-net',
          locale: 'en-US',
          networkRequired: true,
        ),
      ];

  @override
  void setCancelHandler(void Function() handler) => onCancel = handler;

  @override
  void setCompletionHandler(void Function() handler) => _onComplete = handler;

  @override
  void setErrorHandler(void Function(dynamic message) handler) {}

  @override
  Future<void> setLanguage(String language) async {
    setLanguages.add(language);
  }

  @override
  Future<void> setPitch(double pitch) async {}

  @override
  Future<void> setSpeechRate(double rate) async {
    setRates.add(rate);
  }

  @override
  Future<void> setVoice(Map<String, String> voice) async {
    setVoices.add(voice);
  }

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
  }

  @override
  Future<void> stop() async {
    stopCount++;
  }
}

class _FakeAudioFocusBridge implements AudioFocusBridge {
  int requests = 0;
  int abandons = 0;
  void Function()? _onFocusLost;

  void triggerFocusLoss() => _onFocusLost?.call();

  @override
  Future<void> abandonFocus() async {
    abandons++;
  }

  @override
  void dispose() {
    _onFocusLost = null;
  }

  @override
  Future<bool> requestFocus() async {
    requests++;
    return true;
  }

  @override
  void setFocusLostHandler(void Function() onFocusLost) {
    _onFocusLost = onFocusLost;
  }
}

void main() {
  late _InMemoryStorage storage;
  late _FakeTtsEngine engine;
  late _FakeAudioFocusBridge focus;
  late ProviderContainer container;

  setUp(() {
    storage = _InMemoryStorage();
    NetworkPolicyService().init(storage);
    engine = _FakeTtsEngine();
    focus = _FakeAudioFocusBridge();
    container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        ttsEngineProvider.overrideWithValue(engine),
        audioFocusBridgeProvider.overrideWithValue(focus),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('queues sentences one by one, maps speed, and never forces en-US',
      () async {
    await container.read(voiceSettingsProvider.notifier).setSpeed(1.5);
    final notifier = container.read(ttsProvider.notifier);

    await notifier.speak('First sentence. Second sentence.', 'msg-1');

    expect(container.read(ttsProvider), 'msg-1');
    expect(engine.spoken, ['First sentence.']);
    expect(engine.setRates.last, closeTo(0.75, 1e-9));
    expect(engine.setLanguages, isEmpty);
    expect(focus.requests, 1);

    engine.completeCurrent();
    await Future<void>.delayed(Duration.zero);

    expect(engine.spoken, ['First sentence.', 'Second sentence.']);
    expect(container.read(ttsProvider), 'msg-1');

    engine.completeCurrent();
    await Future<void>.delayed(Duration.zero);

    expect(container.read(ttsProvider), isNull);
    expect(focus.abandons, greaterThanOrEqualTo(1));
  });

  test('streams sentences live without dropping the first sentence', () async {
    final notifier = container.read(ttsProvider.notifier);

    final startFuture = notifier.startStream('stream-1');
    notifier.enqueueSentence('Hello world.', 'stream-1');
    notifier.enqueueSentence('안녕하세요.', 'stream-1');
    await startFuture;
    await Future<void>.delayed(Duration.zero);

    expect(engine.spoken, ['Hello world.']);
    expect(container.read(ttsProvider), 'stream-1');

    notifier.retagActiveId('stream-1', 'msg-42');
    notifier.finishStream('msg-42');
    expect(container.read(ttsProvider), 'msg-42');

    engine.completeCurrent();
    await Future<void>.delayed(Duration.zero);

    expect(engine.spoken, ['Hello world.', '안녕하세요.']);
    expect(engine.setLanguages, contains('ko'));

    engine.completeCurrent();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(ttsProvider), isNull);
  });

  test('tapping speaker again, focus loss, and voice mode stop playback',
      () async {
    final notifier = container.read(ttsProvider.notifier);

    await notifier.speak('One. Two.', 'msg-1');
    expect(container.read(ttsProvider), 'msg-1');

    // Tapping speaker on same message toggles off.
    await notifier.speak('One. Two.', 'msg-1');
    expect(container.read(ttsProvider), isNull);

    // Incoming audio focus loss stops speech immediately.
    await notifier.speak('One. Two.', 'msg-2');
    expect(container.read(ttsProvider), 'msg-2');
    focus.triggerFocusLoss();
    await Future<void>.delayed(Duration.zero);
    expect(container.read(ttsProvider), isNull);

    // Entering voice mode stops chat playback.
    await notifier.speak('One. Two.', 'msg-3');
    expect(container.read(ttsProvider), 'msg-3');
    notifier.setVoiceModeActive(true);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(ttsProvider), isNull);
    expect(notifier.isVoiceModeActive, isTrue);
  });

  test('Strict Offline falls back a saved network voice to Automatic',
      () async {
    final netVoice = VoiceChoice.system(
      name: 'en-net',
      locale: 'en-US',
      networkRequired: true,
    );
    await container.read(voiceSettingsProvider.notifier).setVoice(netVoice);
    await storage.saveSetting(AppConstants.strictOfflineModeKey, true);

    await container.read(ttsProvider.notifier).speak('Hello offline.', 'msg-1');
    expect(engine.setVoices, isEmpty);
    expect(engine.spoken, ['Hello offline.']);
  });
}
