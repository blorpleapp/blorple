import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/network_policy_service.dart';
import '../../../../services/neural_tts_service.dart';
import '../../../../services/voice_reply_utils.dart';
import '../../../chat/presentation/providers/audio_provider.dart';
import '../providers/voice_settings_provider.dart';

/// Settings › Voice page (`/settings/voice`).
class VoiceSettingsScreen extends ConsumerStatefulWidget {
  const VoiceSettingsScreen({super.key});

  @override
  ConsumerState<VoiceSettingsScreen> createState() =>
      _VoiceSettingsScreenState();
}

class _VoiceSettingsScreenState extends ConsumerState<VoiceSettingsScreen> {
  static const String _sampleUtteranceId = 'voice_settings_sample';

  List<SystemTtsVoice> _systemVoices = const [];
  List<LocalNeuralTtsModel> _neuralModels = const [];
  bool _loadingVoices = true;
  late final TtsNotifier _tts;

  @override
  void initState() {
    super.initState();
    _tts = ref.read(ttsProvider.notifier);
    Future.microtask(_loadVoices);
  }

  @override
  void dispose() {
    unawaited(_tts.stopIfActive(_sampleUtteranceId));
    super.dispose();
  }

  Future<void> _loadVoices() async {
    try {
      final results = await Future.wait<Object>([
        _tts.listSystemVoices(),
        ref.read(neuralTtsServiceProvider).listModels(),
      ]);
      if (!mounted) return;
      setState(() {
        _systemVoices = results[0] as List<SystemTtsVoice>;
        _neuralModels = results[1] as List<LocalNeuralTtsModel>;
        _loadingVoices = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _loadingVoices = false);
      }
    }
  }

  static String _languageDisplayName(String code) {
    return switch (code.toLowerCase()) {
      'en' => 'English',
      'es' => 'Español',
      'hi' => 'हिन्दी',
      'ja' => '日本語',
      'ko' => '한국어',
      'zh' => '中文',
      'de' => 'Deutsch',
      'fr' => 'Français',
      'it' => 'Italiano',
      'pt' => 'Português',
      'ru' => 'Русский',
      'ar' => 'العربية',
      'nl' => 'Nederlands',
      'pl' => 'Polski',
      'tr' => 'Türkçe',
      'vi' => 'Tiếng Việt',
      'id' => 'Bahasa Indonesia',
      'th' => 'ไทย',
      'uk' => 'Українська',
      _ => code.toUpperCase(),
    };
  }

  String _voiceDisplayLabel(
    VoiceChoice effective,
    AppLocalizations l10n,
  ) {
    if (effective.isAutomatic) return l10n.voiceAutomatic;
    if (effective.isNeural) {
      for (final model in _neuralModels) {
        if (model.id == effective.neuralModelId?.toLowerCase()) {
          return model.name;
        }
      }
      return effective.neuralModelId ?? l10n.voiceAutomatic;
    }
    final name = effective.name ?? '';
    final locale = effective.locale ?? '';
    if (name.isEmpty) return l10n.voiceAutomatic;
    return locale.isEmpty ? name : '$name ($locale)';
  }

  Future<void> _openVoicePicker(
    VoiceChoice effectiveVoice,
    bool strictOffline,
  ) async {
    if (_loadingVoices) {
      await _loadVoices();
      if (!mounted) return;
    }
    final l10n = AppLocalizations.of(context);
    final appLang = Localizations.localeOf(context).languageCode;
    final groups = groupAndSortSystemVoices(
      _systemVoices,
      preferredLanguageCode: appLang,
    );

    final items = <PocketPickerItem<VoiceChoice>>[
      PocketPickerItem<VoiceChoice>(
        value: VoiceChoice.automatic,
        title: l10n.voiceAutomatic,
        icon: LucideIcons.sparkles,
      ),
      for (final group in groups)
        for (final voice in group.voices)
          PocketPickerItem<VoiceChoice>(
            value: VoiceChoice.system(
              name: voice.name,
              locale: voice.locale,
              networkRequired: voice.networkRequired,
            ),
            title: voice.name,
            subtitle: voice.networkRequired ? l10n.voiceNeedsInternet : null,
            trailingMeta: voice.locale,
            icon: voice.networkRequired ? LucideIcons.cloud : LucideIcons.volume2,
            enabled: !(strictOffline && voice.networkRequired),
            group: _languageDisplayName(group.languageCode),
          ),
      for (final model in _neuralModels)
        PocketPickerItem<VoiceChoice>(
          value: VoiceChoice.neural(model.id),
          title: model.name,
          icon: LucideIcons.cpu,
          group: l10n.voiceNeuralGroup,
        ),
    ];

    final picked = await PocketGlassPickerSheet.show<VoiceChoice>(
      context: context,
      title: l10n.voicePickerLabel,
      selectedValue: effectiveVoice,
      items: items,
    );
    if (picked == null || !mounted) return;
    HapticFeedback.selectionClick();
    await ref.read(voiceSettingsProvider.notifier).setVoice(picked);
  }

  Future<void> _toggleListen(AppLocalizations l10n) async {
    HapticFeedback.selectionClick();
    final langCode = Localizations.localeOf(context).languageCode;
    await _tts.speak(
      l10n.voiceSampleSentence,
      _sampleUtteranceId,
      preferredLanguage: langCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final settings = ref.watch(voiceSettingsProvider);
    final strictOffline = NetworkPolicyService().isStrictOfflineMode;
    final effectiveVoice =
        settings.effectiveVoice(strictOffline: strictOffline);
    final isPlayingSample = ref.watch(
      ttsProvider.select((activeId) => activeId == _sampleUtteranceId),
    );
    final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
      activeColor: colors.onSurface,
      thumbColor: colors.surface,
      glyphOnColor: colors.surface,
    );

    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.voiceTitle,
        onBack: () {
          final router = GoRouter.maybeOf(context);
          if (router != null && router.canPop()) {
            router.pop();
          } else {
            Navigator.of(context).maybePop();
          }
        },
      ),
      body: SafeArea(
        top: false,
        child: EdgeFade(
          top: topInset,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 36),
            children: [
              GlassPanel(
                radius: 22,
                shadow: false,
                child: Material(
                  type: MaterialType.transparency,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Semantics(
                      toggled: settings.autoRead,
                      label: l10n.voiceReadRepliesAloud,
                      child: LiquidGlassToggleListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        style: toggleStyle,
                        secondary: Icon(
                          LucideIcons.volume2,
                          size: 20,
                          color: colors.onSurface,
                        ),
                        title: Text(
                          l10n.voiceReadRepliesAloud,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        value: settings.autoRead,
                        onChanged: (enabled) async {
                          HapticFeedback.selectionClick();
                          await ref
                              .read(voiceSettingsProvider.notifier)
                              .setAutoRead(enabled);
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GlassPanel(
                radius: 22,
                shadow: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        button: true,
                        label:
                            '${l10n.voicePickerLabel}: ${_voiceDisplayLabel(effectiveVoice, l10n)}',
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: PocketGlassSelectRow(
                            label: l10n.voicePickerLabel,
                            value: _voiceDisplayLabel(effectiveVoice, l10n),
                            onTap: () => _openVoicePicker(
                              effectiveVoice,
                              strictOffline,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Semantics(
                        slider: true,
                        label:
                            '${l10n.voiceSpeedLabel}: ${settings.speed.toStringAsFixed(1)}x',
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Center(
                            child: PocketPrecisionBarSlider(
                              label: l10n.voiceSpeedLabel,
                              value: settings.speed,
                              min: minTtsSpeed,
                              max: maxTtsSpeed,
                              step: 0.1,
                              decimals: 1,
                              unit: '×',
                              onChanged: (value) {
                                unawaited(
                                  ref
                                      .read(voiceSettingsProvider.notifier)
                                      .setSpeed(value),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Semantics(
                        button: true,
                        label: isPlayingSample
                            ? l10n.voiceStop
                            : l10n.voiceListen,
                        child: LiquidGlassPrimaryButton(
                          height: 48,
                          secondary: isPlayingSample,
                          icon: isPlayingSample
                              ? LucideIcons.square
                              : LucideIcons.play,
                          label: isPlayingSample
                              ? l10n.voiceStop
                              : l10n.voiceListen,
                          onPressed: () => _toggleListen(l10n),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
