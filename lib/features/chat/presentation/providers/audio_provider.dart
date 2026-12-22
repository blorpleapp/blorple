import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:waveform_flutter/waveform_flutter.dart';

import '../../../../services/audio_focus_bridge.dart';
import '../../../../services/network_policy_service.dart';
import '../../../../services/neural_tts_service.dart';
import '../../../../services/voice_reply_utils.dart';
import '../../../settings/presentation/providers/voice_settings_provider.dart';

/// Platform abstraction over `flutter_tts` so voice queueing, rate mapping,
/// language selection, and focus-loss handling can be unit tested without
/// platform channels.
abstract class TtsEngine {
  Future<void> setLanguage(String language);
  Future<void> setVoice(Map<String, String> voice);
  Future<void> setSpeechRate(double rate);
  Future<void> setVolume(double volume);
  Future<void> setPitch(double pitch);
  Future<void> speak(String text);
  Future<void> stop();
  Future<List<SystemTtsVoice>> getVoices();
  Future<Map<String, String>?> getDefaultVoice();
  void setCompletionHandler(void Function() handler);
  void setCancelHandler(void Function() handler);
  void setErrorHandler(void Function(dynamic message) handler);
}

class FlutterTtsEngine implements TtsEngine {
  FlutterTtsEngine([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  @override
  Future<void> setLanguage(String language) => _tts.setLanguage(language);

  @override
  Future<void> setVoice(Map<String, String> voice) => _tts.setVoice(voice);

  @override
  Future<void> setSpeechRate(double rate) => _tts.setSpeechRate(rate);

  @override
  Future<void> setVolume(double volume) => _tts.setVolume(volume);

  @override
  Future<void> setPitch(double pitch) => _tts.setPitch(pitch);

  @override
  Future<void> speak(String text) => _tts.speak(text);

  @override
  Future<void> stop() => _tts.stop();

  @override
  Future<List<SystemTtsVoice>> getVoices() async {
    try {
      final raw = await _tts.getVoices;
      if (raw is! List) return const [];
      return [
        for (final entry in raw)
          if (SystemTtsVoice.fromPlatformMap(entry) case final voice?) voice,
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<Map<String, String>?> getDefaultVoice() async {
    try {
      final raw = await _tts.getDefaultVoice;
      if (raw is Map) {
        final name = raw['name']?.toString();
        final locale = raw['locale']?.toString();
        if (name != null &&
            name.isNotEmpty &&
            locale != null &&
            locale.isNotEmpty) {
          return {'name': name, 'locale': locale};
        }
      }
    } catch (_) {
      // Not supported on every platform.
    }
    return null;
  }

  @override
  void setCompletionHandler(void Function() handler) =>
      _tts.setCompletionHandler(handler);

  @override
  void setCancelHandler(void Function() handler) =>
      _tts.setCancelHandler(handler);

  @override
  void setErrorHandler(void Function(dynamic message) handler) =>
      _tts.setErrorHandler(handler);
}

final ttsEngineProvider = Provider<TtsEngine>((ref) => FlutterTtsEngine());

final audioFocusBridgeProvider = Provider<AudioFocusBridge>((ref) {
  final bridge = MethodChannelAudioFocusBridge();
  ref.onDispose(bridge.dispose);
  return bridge;
});

class _QueuedUtterance {
  final String text;
  final String? preferredLanguage;

  const _QueuedUtterance(this.text, this.preferredLanguage);
}

class TtsNotifier extends Notifier<String?> {
  late TtsEngine _engine;
  late AudioFocusBridge _focusBridge;
  AudioPlayer? _neuralPlayer;
  StreamSubscription<PlayerState>? _playerSub;
  Future<void>? _initFuture;
  bool _usingNeuralVoice = false;
  bool _voiceModeActive = false;

  final Queue<_QueuedUtterance> _queue = Queue<_QueuedUtterance>();
  bool _speakingChunk = false;
  bool _streamOpen = false;
  int _generation = 0;
  Future<void> _streamPrep = Future<void>.value();
  Map<String, String>? _defaultVoice;
  bool _voiceOrLanguageOverridden = false;

  /// Whether the most recent utterance played through a local neural TTS model
  /// (`llamadart` TextToSpeechEngine) rather than system `flutter_tts`.
  bool get isUsingNeuralVoice => _usingNeuralVoice;

  /// True while [VoiceModeScreen] owns the conversation loop so auto-read
  /// never double speaks a reply.
  bool get isVoiceModeActive => _voiceModeActive;

  @override
  String? build() {
    _engine = ref.watch(ttsEngineProvider);
    _focusBridge = ref.watch(audioFocusBridgeProvider);
    _focusBridge.setFocusLostHandler(() {
      unawaited(stop());
    });
    // TTS is configured on the first utterance instead of when the chat
    // screen builds, avoiding platform-channel jank on the first chat frame.
    ref.onDispose(() {
      _generation++;
      _queue.clear();
      _streamOpen = false;
      _speakingChunk = false;
      unawaited(_engine.stop());
      unawaited(_focusBridge.abandonFocus());
      _playerSub?.cancel();
      _neuralPlayer?.dispose();
    });
    return null;
  }

  /// Marks whether Voice Mode is active. Entering Voice Mode immediately stops
  /// any ongoing chat playback.
  void setVoiceModeActive(bool active) {
    _voiceModeActive = active;
    if (active) {
      unawaited(stop());
    }
  }

  /// Lists system voices reported by the device's TTS engine.
  Future<List<SystemTtsVoice>> listSystemVoices() => _engine.getVoices();

  VoiceSettingsState _currentSettings() {
    try {
      return ref.read(voiceSettingsProvider);
    } catch (_) {
      return const VoiceSettingsState();
    }
  }

  VoiceChoice _effectiveVoice(VoiceSettingsState settings) {
    final strictOffline = NetworkPolicyService().isStrictOfflineMode;
    return settings.effectiveVoice(strictOffline: strictOffline);
  }

  Future<void> _ensureInitialized() => _initFuture ??= _initTts();

  Future<void> _initTts() async {
    try {
      _defaultVoice = await _engine.getDefaultVoice();
      await _engine.setVolume(1.0);
      await _engine.setPitch(1.0);

      _engine.setCompletionHandler(() {
        _onSystemChunkFinished();
      });

      // Only stop() cancels an utterance, and it has already reset the state.
      // The callback arrives late, when the next reply may be speaking.
      _engine.setCancelHandler(() {});

      _engine.setErrorHandler((msg) {
        debugPrint('TTS error: $msg');
        _onSystemChunkFailed();
      });
    } catch (e) {
      debugPrint('Error initializing TTS: $e');
    }
  }

  void _onSystemChunkFinished() {
    if (!_speakingChunk) return;
    _speakingChunk = false;
    final gen = _generation;
    if (_queue.isNotEmpty) {
      unawaited(_pumpQueue(gen));
    } else if (!_streamOpen) {
      state = null;
      unawaited(_focusBridge.abandonFocus());
    }
  }

  void _onSystemChunkFailed() {
    _speakingChunk = false;
    _streamOpen = false;
    _queue.clear();
    state = null;
    unawaited(_focusBridge.abandonFocus());
  }

  Future<bool> _trySpeakNeural(
    String cleanText,
    String messageId, {
    required double speed,
    String? modelId,
    int? generation,
  }) async {
    try {
      final neural = ref.read(neuralTtsServiceProvider);
      LocalNeuralTtsModel? modelOverride;
      if (modelId != null && modelId.isNotEmpty) {
        final models = await neural.listModels();
        for (final m in models) {
          if (m.id == modelId.toLowerCase()) {
            modelOverride = m;
            break;
          }
        }
        if (modelOverride == null) return false;
      }
      final output = await neural.synthesize(
        cleanText,
        modelOverride: modelOverride,
      );
      if (output == null || output.wavBytes.isEmpty) return false;
      if (state != messageId ||
          (generation != null && generation != _generation)) {
        return true; // Stopped while synthesizing.
      }

      final tmpDir = await getTemporaryDirectory();
      final wavFile = File(
        p.join(
          tmpDir.path,
          'neural_tts_${DateTime.now().millisecondsSinceEpoch}.wav',
        ),
      );
      await wavFile.writeAsBytes(output.wavBytes, flush: true);

      final player = _neuralPlayer ??= AudioPlayer();
      await _playerSub?.cancel();
      _playerSub = player.playerStateStream.listen((playerState) {
        if (playerState.processingState == ProcessingState.completed) {
          if (state == messageId) {
            state = null;
            unawaited(_focusBridge.abandonFocus());
          }
          unawaited(wavFile.delete().catchError((_) => wavFile));
        }
      });
      await player.setFilePath(wavFile.path);
      await player.setSpeed(clampTtsSpeed(speed));
      await _focusBridge.requestFocus();
      _usingNeuralVoice = true;
      await player.play();
      return true;
    } catch (e) {
      debugPrint('Neural TTS unavailable, falling back to system voice: $e');
      return false;
    }
  }

  /// Speaks [text] for [messageId], or stops if [messageId] is already
  /// speaking. System voices are queued sentence by sentence; a neural voice
  /// speaks the full cleaned reply.
  Future<void> speak(
    String text,
    String messageId, {
    String? preferredLanguage,
  }) async {
    if (state == messageId) {
      await stop();
      return;
    }

    await stop();
    final cleanText = cleanTextForSpeech(text);
    if (cleanText.isEmpty) {
      state = null;
      return;
    }

    final gen = ++_generation;
    state = messageId;

    final settings = _currentSettings();
    final effective = _effectiveVoice(settings);

    if (effective.isNeural) {
      if (await _trySpeakNeural(
        cleanText,
        messageId,
        speed: settings.speed,
        modelId: effective.neuralModelId,
        generation: gen,
      )) {
        return;
      }
      if (gen != _generation || state != messageId) return;
    }

    final sentences = SentenceSplitter.splitAll(cleanText)
        .map(cleanTextForSpeech)
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
    if (sentences.isEmpty) {
      if (gen == _generation) state = null;
      return;
    }

    _usingNeuralVoice = false;
    _streamOpen = false;
    _queue.clear();
    for (final sentence in sentences) {
      _queue.add(_QueuedUtterance(sentence, preferredLanguage));
    }
    await _focusBridge.requestFocus();
    if (gen != _generation) return;
    await _pumpQueue(gen);
  }

  /// Opens a live streaming speech queue for [messageId]. Call
  /// [enqueueSentence] as sentences finish and [finishStream] when the reply
  /// completes.
  ///
  /// Updates state synchronously so an immediate [enqueueSentence] call is
  /// never dropped while platform stop/focus calls complete.
  Future<void> startStream(String messageId) {
    final gen = ++_generation;
    _usingNeuralVoice = false;
    _streamOpen = true;
    _speakingChunk = false;
    _queue.clear();
    state = messageId;
    final prep = _prepareStream(gen);
    _streamPrep = prep;
    return prep;
  }

  Future<void> _prepareStream(int gen) async {
    try {
      await _engine.stop();
    } catch (_) {}
    try {
      await _neuralPlayer?.stop();
    } catch (_) {}
    if (gen != _generation) return;
    await _focusBridge.requestFocus();
  }

  /// Appends one finished sentence to the active stream for [messageId].
  void enqueueSentence(
    String rawSentence,
    String messageId, {
    String? preferredLanguage,
  }) {
    if (state != messageId || !_streamOpen) return;
    final cleaned = cleanTextForSpeech(rawSentence);
    if (cleaned.isEmpty) return;
    _queue.add(_QueuedUtterance(cleaned, preferredLanguage));
    if (!_speakingChunk) {
      unawaited(_pumpQueue(_generation));
    }
  }

  /// Re-tags the active speaking message ID (for example from a temporary
  /// streaming ID to the committed message's timestamp ID) without stopping
  /// playback.
  void retagActiveId(String oldId, String newId) {
    if (state == oldId) {
      state = newId;
    }
  }

  /// Marks the active stream for [messageId] as finished. Remaining queued
  /// sentences finish playing before returning to idle.
  void finishStream(String messageId) {
    if (state != messageId) return;
    _streamOpen = false;
    if (!_speakingChunk && _queue.isEmpty) {
      state = null;
      unawaited(_focusBridge.abandonFocus());
    }
  }

  Future<void> _pumpQueue(int gen) async {
    if (gen != _generation || _speakingChunk) return;
    if (_queue.isEmpty) {
      if (!_streamOpen && state != null) {
        state = null;
        unawaited(_focusBridge.abandonFocus());
      }
      return;
    }

    _speakingChunk = true;
    final next = _queue.removeFirst();

    await _streamPrep;
    if (gen != _generation) {
      _speakingChunk = false;
      return;
    }

    await _ensureInitialized();
    if (gen != _generation) {
      _speakingChunk = false;
      return;
    }

    try {
      final settings = _currentSettings();
      final effective = _effectiveVoice(settings);
      await _engine.setSpeechRate(androidFlutterTtsRate(settings.speed));

      if (effective.isSystem &&
          effective.name != null &&
          effective.locale != null) {
        await _engine.setVoice({
          'name': effective.name!,
          'locale': effective.locale!,
        });
        _voiceOrLanguageOverridden = true;
      } else {
        final detected =
            detectLanguageFromScript(next.text) ?? next.preferredLanguage;
        if (detected != null && detected.isNotEmpty) {
          await _engine.setLanguage(detected);
          _voiceOrLanguageOverridden = true;
        } else if (_voiceOrLanguageOverridden && _defaultVoice != null) {
          await _engine.setVoice(_defaultVoice!);
          _voiceOrLanguageOverridden = false;
        }
      }

      if (gen != _generation) {
        _speakingChunk = false;
        return;
      }
      await _engine.speak(next.text);
    } catch (e) {
      debugPrint('Error speaking chunk: $e');
      if (gen == _generation) {
        _speakingChunk = false;
        if (_queue.isNotEmpty) {
          unawaited(_pumpQueue(gen));
        } else if (!_streamOpen) {
          state = null;
          unawaited(_focusBridge.abandonFocus());
        }
      }
    }
  }

  Future<void> stopIfActive(String messageId) async {
    if (state == messageId) {
      await stop();
    }
  }

  Future<void> stop() async {
    final gen = ++_generation;
    _streamOpen = false;
    _speakingChunk = false;
    _queue.clear();
    try {
      await _engine.stop();
    } catch (_) {}
    try {
      await _neuralPlayer?.stop();
    } catch (_) {}
    // A new reply may have started to speak while these ran.
    if (gen != _generation) return;
    unawaited(_focusBridge.abandonFocus());
    state = null;
  }
}

final ttsProvider = NotifierProvider<TtsNotifier, String?>(TtsNotifier.new);

class SttState {
  final bool isListening;
  final String lastWords;
  final bool isAvailable;
  final Stream<Amplitude>? amplitudeStream;

  SttState({
    this.isListening = false,
    this.lastWords = '',
    this.isAvailable = false,
    this.amplitudeStream,
  });

  SttState copyWith({
    bool? isListening,
    String? lastWords,
    bool? isAvailable,
    Stream<Amplitude>? amplitudeStream,
  }) {
    return SttState(
      isListening: isListening ?? this.isListening,
      lastWords: lastWords ?? this.lastWords,
      isAvailable: isAvailable ?? this.isAvailable,
      amplitudeStream: amplitudeStream ?? this.amplitudeStream,
    );
  }
}

class SttNotifier extends Notifier<SttState> {
  final SpeechToText _speechToText = SpeechToText();
  StreamController<Amplitude>? _amplitudeController;

  @override
  SttState build() {
    ref.onDispose(() {
      _amplitudeController?.close();
    });
    return SttState();
  }

  Future<void> _initSpeech() async {
    try {
      bool available = await _speechToText.initialize(
        onError: (val) {
          state = state.copyWith(isListening: false);
          _amplitudeController?.close();
          _amplitudeController = null;
        },
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            state = state.copyWith(isListening: false);
            _amplitudeController?.close();
            _amplitudeController = null;
          }
        },
      );
      state = state.copyWith(isAvailable: available);
    } catch (_) {
      state = state.copyWith(isAvailable: false);
    }
  }

  Future<void> startListening(void Function(String) onResult) async {
    if (state.isListening) return;

    // Starting dictation always stops any active TTS playback.
    await ref.read(ttsProvider.notifier).stop();

    if (!state.isAvailable) {
      await _initSpeech();
      if (!state.isAvailable) return;
    }

    await _amplitudeController?.close();
    _amplitudeController = StreamController<Amplitude>.broadcast();

    state = state.copyWith(
      isListening: true,
      lastWords: '',
      amplitudeStream: _amplitudeController!.stream,
    );

    await _speechToText.listen(
      onResult: (result) {
        state = state.copyWith(lastWords: result.recognizedWords);
        onResult(result.recognizedWords);
      },
      onSoundLevelChange: (level) {
        // level is typically in dB, normalize it for waveform_flutter
        // SpeechToText sound levels are often 0-10 or -10 to 10 depending on platform
        // We'll normalize to 0-100 range
        final normalized = ((level + 2) * 20).clamp(0.0, 100.0);
        _amplitudeController?.add(Amplitude(current: normalized, max: 100));
      },
    );
  }

  Future<void> stopListening() async {
    if (!state.isListening) return;
    await _speechToText.stop();
    await _amplitudeController?.close();
    _amplitudeController = null;
    state = state.copyWith(isListening: false, amplitudeStream: null);
  }
}

final sttProvider = NotifierProvider<SttNotifier, SttState>(SttNotifier.new);
