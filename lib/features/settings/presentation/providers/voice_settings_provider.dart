import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../../../../services/network_policy_service.dart';
import '../../../../services/neural_tts_service.dart';
import '../../../../services/voice_reply_utils.dart';

class VoiceSettingsState {
  final bool autoRead;
  final VoiceChoice voice;
  final double speed;

  const VoiceSettingsState({
    this.autoRead = false,
    this.voice = VoiceChoice.automatic,
    this.speed = defaultTtsSpeed,
  });

  VoiceChoice effectiveVoice({required bool strictOffline}) =>
      resolveEffectiveVoice(voice, strictOffline: strictOffline);

  VoiceSettingsState copyWith({
    bool? autoRead,
    VoiceChoice? voice,
    double? speed,
  }) =>
      VoiceSettingsState(
        autoRead: autoRead ?? this.autoRead,
        voice: voice ?? this.voice,
        speed: speed ?? this.speed,
      );
}

class VoiceSettingsNotifier extends Notifier<VoiceSettingsState> {
  @override
  VoiceSettingsState build() {
    try {
      final storage = ref.watch(storageServiceProvider);
      final rawAutoRead = storage.getSetting(
        AppConstants.voiceAutoReadKey,
        defaultValue: false,
      );
      final autoRead = rawAutoRead is bool ? rawAutoRead : false;

      final rawVoice = storage.getSetting(AppConstants.voiceSelectionKey);
      VoiceChoice voice;
      if (rawVoice is String && rawVoice.isNotEmpty) {
        voice = VoiceChoice.decode(rawVoice);
      } else {
        // Respect a previously configured neural TTS model when upgrading.
        final legacyNeural =
            storage.getSetting(AppConstants.neuralTtsModelIdKey);
        if (legacyNeural is String && legacyNeural.trim().isNotEmpty) {
          voice = VoiceChoice.neural(legacyNeural.trim());
        } else {
          voice = VoiceChoice.automatic;
        }
      }

      final rawSpeed = storage.getSetting(
        AppConstants.voiceSpeedKey,
        defaultValue: defaultTtsSpeed,
      );
      final speed = clampTtsSpeed(
        rawSpeed is num ? rawSpeed.toDouble() : defaultTtsSpeed,
      );

      return VoiceSettingsState(
        autoRead: autoRead,
        voice: voice,
        speed: speed,
      );
    } catch (_) {
      return const VoiceSettingsState();
    }
  }

  Future<void> setAutoRead(bool value) async {
    state = state.copyWith(autoRead: value);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.voiceAutoReadKey, value);
  }

  Future<void> setVoice(VoiceChoice choice) async {
    final strictOffline = NetworkPolicyService().isStrictOfflineMode;
    if (strictOffline && choice.isSystem && choice.networkRequired) {
      return;
    }
    state = state.copyWith(voice: choice);
    final storage = ref.read(storageServiceProvider);
    await storage.saveSetting(AppConstants.voiceSelectionKey, choice.encode());
    final neural = ref.read(neuralTtsServiceProvider);
    if (choice.isNeural && choice.neuralModelId != null) {
      await neural.setSelectedModel(choice.neuralModelId);
    } else {
      await neural.setSelectedModel(null);
    }
  }

  Future<void> setSpeed(double value) async {
    final clamped = clampTtsSpeed(value);
    state = state.copyWith(speed: clamped);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.voiceSpeedKey, clamped);
  }
}

final voiceSettingsProvider =
    NotifierProvider<VoiceSettingsNotifier, VoiceSettingsState>(
  VoiceSettingsNotifier.new,
);
