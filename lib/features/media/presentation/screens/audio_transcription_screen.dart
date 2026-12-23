import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as path;

import '../../../../core/constants/app_constants.dart';
import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../core/widgets/model_prerequisite_dialog.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/audio_recording_service.dart';
import '../../../../services/device_model_fit_service.dart';
import '../../../model_browser/presentation/widgets/abi_support_guard.dart';
import '../../domain/speech_models.dart';
import '../../domain/transcript.dart';
import '../widgets/ask_text.dart';

/// Languages in their own name, so a speaker finds theirs in every language of
/// the app.
const _languages = <String, String>{
  'en': 'English',
  'es': 'Español',
  'zh': '中文',
  'ja': '日本語',
  'ko': '한국어',
  'hi': 'हिन्दी',
  'de': 'Deutsch',
  'fr': 'Français',
};

/// Makes sure [model] is on the phone, offering to download it.
Future<bool> ensureSpeechModel(
  BuildContext context,
  WidgetRef ref,
  SpeechModel model,
) async {
  final installed =
      await ref.read(modelStorageServiceProvider).installedSpeechModelIds();
  if (installed.contains(model.id)) return true;
  if (!context.mounted ||
      !await guardAbiSupport(context, ref, LocalModelRuntimeKind.liteRtLm) ||
      !context.mounted) {
    return false;
  }
  final l10n = AppLocalizations.of(context);
  final result = await showModelPrerequisiteDialog(
    context: context,
    modelId: model.id,
    title: l10n.transcriptModelSetup,
    explanation: l10n.transcriptModelWhy(model.name),
  );
  if (result == ModelPrerequisiteResult.chooseAnother && context.mounted) {
    await context.push('/settings/model-catalog?query=Speech');
  }
  return result == ModelPrerequisiteResult.installed;
}

/// Asks for one of the models that understand [language].
Future<SpeechModel?> pickSpeechModelFor(
  BuildContext context,
  WidgetRef ref,
  String language, {
  String? selected,
}) async {
  final installed =
      await ref.read(modelStorageServiceProvider).installedSpeechModelIds();
  if (!context.mounted) return null;
  final id = await PocketGlassPickerSheet.show<String>(
    context: context,
    title: AppLocalizations.of(context).transcriptModel,
    selectedValue: selected,
    items: [
      for (final model in speechModels)
        if (model.understands(language) &&
            (model.isOffered || installed.contains(model.id)))
          PocketPickerItem(
            value: model.id,
            title: model.name,
            trailingMeta:
                installed.contains(model.id) ? null : '${model.sizeMb} MB',
            icon: Icons.graphic_eq_rounded,
          ),
    ],
  );
  return speechModelById(id);
}

class AudioTranscriptionScreen extends ConsumerStatefulWidget {
  const AudioTranscriptionScreen({super.key});

  @override
  ConsumerState<AudioTranscriptionScreen> createState() =>
      _AudioTranscriptionScreenState();
}

class _AudioTranscriptionScreenState
    extends ConsumerState<AudioTranscriptionScreen> {
  Set<String> _installed = const {};
  String? _error;
  String? _chosenModel;
  late String _language;

  @override
  void initState() {
    super.initState();
    final storage = ref.read(storageServiceProvider);
    final saved = storage.getSetting(AppConstants.audioLanguageKey);
    _language = _languages.containsKey(saved) ? saved as String : 'auto';
    _chosenModel = storage.getSetting(AppConstants.speechModelKey) as String?;
    unawaited(_refreshModels());
  }

  Future<void> _refreshModels() async {
    final installed =
        await ref.read(modelStorageServiceProvider).installedSpeechModelIds();
    if (mounted) setState(() => _installed = installed);
  }

  /// The user's choice when it fits the language, else what is installed, else
  /// what to download.
  SpeechModel get _model {
    final chosen = speechModelById(_chosenModel);
    if (chosen != null &&
        chosen.understands(_language) &&
        (chosen.isOffered || _installed.contains(chosen.id))) {
      return chosen;
    }
    return pickSpeechModel(installed: _installed, language: _language) ??
        suggestedSpeechModel(_language);
  }

  Future<void> _pickAudio() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.audio);
    final selected = picked?.files.single.path;
    if (selected == null) return;
    try {
      await ref.read(audioRecordingServiceProvider).useFile(selected);
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).transcriptProblemBroken,
        );
      }
    }
  }

  Future<void> _pickLanguage() async {
    final picked = await PocketGlassPickerSheet.show<String>(
      context: context,
      title: AppLocalizations.of(context).transcriptLanguage,
      selectedValue: _language,
      items: [
        PocketPickerItem(
          value: 'auto',
          title: AppLocalizations.of(context).transcriptLanguageAuto,
          icon: Icons.language_rounded,
        ),
        for (final MapEntry(:key, :value) in _languages.entries)
          PocketPickerItem(
            value: key,
            title: value,
            icon: Icons.language_rounded,
          ),
      ],
    );
    if (picked == null || !mounted) return;
    setState(() => _language = picked);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.audioLanguageKey, picked);
  }

  Future<void> _pickModel() async {
    final picked = await pickSpeechModelFor(
      context,
      ref,
      _language,
      selected: _model.id,
    );
    if (picked == null || !mounted) return;
    setState(() => _chosenModel = picked.id);
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.speechModelKey, picked.id);
  }

  Future<void> _transcribe(String filePath) async {
    final service = ref.read(audioTranscriptionServiceProvider);
    final model = _model;
    final ready = await ensureSpeechModel(context, ref, model);
    await _refreshModels();
    if (!ready || !mounted) return;
    if (service.isBusy) {
      setState(() => _error = AppLocalizations.of(context).transcriptBusy);
      return;
    }
    await ref.read(audioRecordingServiceProvider).stopPlayback();
    final transcript = await service.create(
      filePath: filePath,
      name: path.basenameWithoutExtension(filePath),
      language: _language,
      model: model,
    );
    if (service.isBusy) return;
    unawaited(service.run(transcript.id));
    if (!mounted) return;
    setState(() => _error = null);
    await context.push('/media/transcript/${transcript.id}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recording = ref.watch(audioRecordingServiceProvider);
    final service = ref.watch(audioTranscriptionServiceProvider);
    final storage = ref.watch(storageServiceProvider);
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final model = _model;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(title: l10n.audioWorkspace),
      body: ListenableBuilder(
        listenable:
            Listenable.merge([storage.transcriptsListenable, service.live]),
        builder: (context, _) {
          final transcripts = storage.getTranscripts();
          return EdgeFade(
            top: topInset,
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 32),
              itemCount: transcripts.length + 1,
              itemBuilder: (context, index) => index > 0
                  ? _TranscriptTile(
                      transcript: service.find(transcripts[index - 1].id) ??
                          transcripts[index - 1],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ValueListenableBuilder(
                          valueListenable: recording.state,
                          builder: (context, state, _) => _SourceCard(
                            state: state,
                            recording: recording,
                            onUpload: _pickAudio,
                            onTranscribe: _transcribe,
                            onMoved: service.audioMoved,
                          ),
                        ),
                        const SizedBox(height: 16),
                        PocketGlassSelectRow(
                          label: l10n.transcriptLanguage,
                          value: _languages[_language] ??
                              l10n.transcriptLanguageAuto,
                          onTap: _pickLanguage,
                        ),
                        const SizedBox(height: 12),
                        PocketGlassSelectRow(
                          label: l10n.transcriptModel,
                          value: model.name,
                          metaBadge: _installed.contains(model.id)
                              ? null
                              : '${model.sizeMb} MB',
                          onTap: _pickModel,
                        ),
                        if (_error case final error?)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: AppBanner(
                              kind: AppBannerKind.error,
                              message: error,
                            ),
                          ),
                        if (transcripts.isNotEmpty)
                          M3SectionHeader(title: l10n.transcripts),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _TranscriptTile extends StatelessWidget {
  const _TranscriptTile({required this.transcript});

  final Transcript transcript;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final running = transcript.state == TranscriptState.running;
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(transcript.createdAt.toLocal());
    final length = transcriptTime(transcript.durationMs);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        radius: 22,
        shadow: false,
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(
              transcript.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              [
                date,
                if (running && transcript.durationMs == 0)
                  l10n.transcriptReading
                else if (running)
                  l10n.transcriptProgress(
                    transcriptTime(transcript.doneMs),
                    length,
                  )
                else if (transcript.durationMs > 0)
                  length,
              ].join(' · '),
            ),
            trailing: transcript.state == TranscriptState.failed
                ? Icon(
                    Icons.error_outline,
                    color: Theme.of(context).colorScheme.error,
                  )
                : null,
            onTap: () => context.push('/media/transcript/${transcript.id}'),
          ),
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  final AudioRecordingState state;
  final AudioRecordingService recording;
  final VoidCallback onUpload;
  final Future<void> Function(String path) onTranscribe;
  final Future<void> Function(String from, String to) onMoved;

  const _SourceCard({
    required this.state,
    required this.recording,
    required this.onUpload,
    required this.onTranscribe,
    required this.onMoved,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final active = state.phase == AudioRecordingPhase.recording ||
        state.phase == AudioRecordingPhase.paused;
    return Padding(
      padding: EdgeInsets.zero,
      child: GlassPanel(
        radius: 22,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!active && state.filePath == null)
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      PocketActionButton(
                        onPressed: recording.start,
                        icon: Icons.mic,
                        label: l10n.audioRecord,
                      ),
                      PocketActionButton(
                        onPressed: onUpload,
                        icon: Icons.audio_file,
                        variant: PocketButtonVariant.secondary,
                        label: l10n.audioUpload,
                      ),
                    ],
                  ),
                if (active) ...[
                  Text(
                    _duration(state.elapsed),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: ((state.amplitudeDb + 60) / 60).clamp(0.02, 1.0),
                    color: colors.onSurface,
                    backgroundColor: colors.surfaceContainerHighest,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      AppIconButton(
                        onPressed: state.phase == AudioRecordingPhase.paused
                            ? recording.resume
                            : recording.pause,
                        icon: state.phase == AudioRecordingPhase.paused
                            ? AppIcons.playArrowRounded
                            : const AppIconSpec(Icons.pause),
                        tooltip: state.phase == AudioRecordingPhase.paused
                            ? l10n.audioResume
                            : l10n.audioPause,
                      ),
                      AppIconButton(
                        onPressed: recording.stop,
                        icon: AppIcons.stop,
                        tooltip: l10n.audioStopSave,
                      ),
                      AppIconButton(
                        onPressed: recording.cancel,
                        icon: AppIcons.close,
                        color: colors.error,
                        tooltip: l10n.audioDiscard,
                      ),
                    ],
                  ),
                ],
                if (!active && state.filePath != null) ...[
                  Text(
                    path.basename(state.filePath!),
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      PocketActionButton(
                        onPressed: recording.togglePlayback,
                        icon: state.isPlaying ? Icons.pause : Icons.play_arrow,
                        variant: PocketButtonVariant.secondary,
                        height: 40,
                        label:
                            state.isPlaying ? l10n.audioPause : l10n.audioPlay,
                      ),
                      PocketActionButton(
                        onPressed: () => _rename(context),
                        icon: Icons.edit,
                        variant: PocketButtonVariant.secondary,
                        height: 40,
                        label: l10n.audioRename,
                      ),
                      PocketActionButton(
                        onPressed: () async {
                          await recording.stopPlayback();
                          await recording.start();
                        },
                        icon: Icons.mic,
                        variant: PocketButtonVariant.secondary,
                        height: 40,
                        label: l10n.audioRecord,
                      ),
                      PocketActionButton(
                        onPressed: onUpload,
                        icon: Icons.swap_horiz,
                        variant: PocketButtonVariant.secondary,
                        height: 40,
                        label: l10n.audioReplace,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PocketActionButton(
                    onPressed: () => onTranscribe(state.filePath!),
                    icon: Icons.subtitles,
                    label: l10n.transcribe,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final from = state.filePath!;
    final name = await askText(
      context,
      title: AppLocalizations.of(context).audioRename,
      initial: path.basenameWithoutExtension(from),
    );
    if (name == null) return;
    try {
      await onMoved(from, await recording.rename(name));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError ? error.message : '$error',
          ),
        ),
      );
    }
  }

  String _duration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
