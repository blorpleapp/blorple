import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/audio_recording_service.dart';
import '../../../../services/audio_transcription_service.dart';
import '../../../../services/rag_service.dart';
import '../../../../services/transcript_notes.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../domain/speech_models.dart';
import '../../domain/transcript.dart';
import '../widgets/ask_text.dart';
import 'audio_transcription_screen.dart';

enum _Action {
  notes,
  knowledge,
  speakers,
  copy,
  share,
  save,
  rename,
  again,
  delete,
}

enum _Format { text, markdown, subtitles }

/// A recording as text: a tap on a line plays it from there.
class TranscriptScreen extends ConsumerStatefulWidget {
  const TranscriptScreen({super.key, required this.id, this.openAtMs});

  final String id;

  /// Scrolls to what was said at this time, for sources in a chat.
  final int? openAtMs;

  @override
  ConsumerState<TranscriptScreen> createState() => _TranscriptScreenState();
}

class _TranscriptScreenState extends ConsumerState<TranscriptScreen> {
  final _scroll = ScrollController();
  final _query = TextEditingController();
  final _keys = <int, GlobalKey>{};
  late final AudioTranscriptionService _service =
      ref.read(audioTranscriptionServiceProvider);
  late final AudioRecordingService _player =
      ref.read(audioRecordingServiceProvider);
  StreamSubscription<Duration>? _position;

  /// The line being played or opened, and where the player is.
  int _current = -1;
  int _playedMs = 0;
  bool _follow = true;
  bool _searching = false;
  bool _editing = false;
  bool _audioMissing = false;

  /// What the page is busy with, shown instead of the player.
  String? _busy;

  Transcript? get _transcript => _service.find(widget.id);

  @override
  void initState() {
    super.initState();
    _position = _player.position.listen(_onPosition);
    _query.addListener(() => setState(() {}));
    if (widget.openAtMs case final ms?) {
      _playedMs = ms;
      _current = _transcript?.lineAt(ms) ?? -1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(_current));
    }
    unawaited(_checkAudio());
  }

  @override
  void dispose() {
    unawaited(_position?.cancel());
    if (_player.playingPath == _transcript?.audioPath) {
      unawaited(_player.pausePlayback());
    }
    _scroll.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _checkAudio() async {
    final path = _transcript?.audioPath;
    final there = path != null && await File(path).exists();
    if (mounted) setState(() => _audioMissing = !there);
  }

  void _onPosition(Duration position) {
    final transcript = _transcript;
    if (transcript == null ||
        !_player.state.value.isPlaying ||
        _player.playingPath != transcript.audioPath) {
      return;
    }
    final ms = position.inMilliseconds;
    final line = transcript.lineAt(ms);
    if (line == _current && ms ~/ 1000 == _playedMs ~/ 1000) return;
    final moved = line != _current;
    setState(() {
      _playedMs = ms;
      _current = line;
    });
    if (moved && _follow && !_searching) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(line));
    }
  }

  /// Lines have different heights and only the visible ones exist, so this
  /// jumps closer until the wanted one is built.
  Future<void> _reveal(int line) async {
    for (var tries = 0; tries < 12; tries++) {
      if (!mounted || line < 0 || !_scroll.hasClients) return;
      final built = _keys[line]?.currentContext;
      if (built != null && built.mounted) {
        return Scrollable.ensureVisible(
          built,
          alignment: 0.35,
          duration: const Duration(milliseconds: 250),
        );
      }
      final position = _scroll.position;
      final target = _guessOffset(line);
      if (target == null) return;
      _scroll.jumpTo(target.clamp(0, position.maxScrollExtent));
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// Where [line] should be, counted from the nearest line on the page with
  /// the average height of the lines there.
  double? _guessOffset(int line) {
    final built = [
      for (final MapEntry(:key, :value) in _keys.entries)
        if (value.currentContext?.findRenderObject() case final RenderBox box
            when box.attached && box.hasSize)
          (index: key, box: box),
    ]..sort((a, b) => a.index.compareTo(b.index));
    if (built.isEmpty) return null;
    double offsetOf(RenderBox box) =>
        RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
    final first = offsetOf(built.first.box);
    final last = offsetOf(built.last.box) + built.last.box.size.height;
    final average = (last - first) / built.length;
    final nearest = line < built.first.index ? built.first : built.last;
    return offsetOf(nearest.box) + (line - nearest.index) * average;
  }

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _playFrom(int ms) async {
    final path = _transcript?.audioPath;
    final l10n = AppLocalizations.of(context);
    if (path == null || !await File(path).exists()) {
      if (!mounted) return;
      // Once is enough: the page stays useful without the sound.
      if (!_audioMissing) setState(() => _audioMissing = true);
      _say(l10n.transcriptProblemMissing);
      return;
    }
    _follow = true;
    setState(() {
      _playedMs = ms;
      _current = _transcript?.lineAt(ms) ?? -1;
    });
    try {
      await _player.playFrom(path, Duration(milliseconds: ms));
    } catch (_) {
      if (mounted) _say(l10n.transcriptProblemUnsupported);
    }
  }

  Future<void> _tapLine(int index, TranscriptLine line) async {
    if (!_editing) return _playFrom(line.startMs);
    final text = await askText(
      context,
      title: AppLocalizations.of(context).transcriptEdit,
      initial:
          line.text == AudioTranscriptionService.notUnderstood ? '' : line.text,
      maxLines: 8,
    );
    if (text == null) return;
    await _service.update(
      widget.id,
      (transcript) => transcript.copyWith(
        lines: [
          for (final item in transcript.lines)
            item.startMs == line.startMs ? item.copyWith(text: text) : item,
        ],
      ),
    );
  }

  Future<void> _run() async {
    final transcript = _transcript;
    if (transcript == null) return;
    if (_service.isBusy) {
      _say(AppLocalizations.of(context).transcriptBusy);
      return;
    }
    final model = speechModelById(transcript.modelId);
    if (model == null ||
        !model.isOffered &&
            transcript.problem == TranscriptProblem.noModel.name) {
      return _again();
    }
    if (model.isOffered && !await ensureSpeechModel(context, ref, model)) {
      return;
    }
    if (!_service.isBusy) unawaited(_service.run(widget.id));
  }

  Future<void> _again() async {
    final transcript = _transcript;
    if (transcript == null) return;
    final l10n = AppLocalizations.of(context);
    if (_service.isBusy) return _say(l10n.transcriptBusy);
    final model = await pickSpeechModelFor(
      context,
      ref,
      transcript.language,
      selected: transcript.modelId,
    );
    if (model == null || !mounted) return;
    if (!transcript.isEmpty &&
        !await showAppConfirm(
          context: context,
          title: l10n.transcriptAgain,
          message: l10n.transcriptAgainMessage,
          confirmLabel: l10n.transcriptAgain,
          cancelLabel: l10n.cancel,
        )) {
      return;
    }
    if (!mounted || !await ensureSpeechModel(context, ref, model)) return;
    if (_service.isBusy) return;
    await _service.update(
      widget.id,
      (transcript) => Transcript(
        id: transcript.id,
        name: transcript.name,
        createdAt: transcript.createdAt,
        language: transcript.language,
        modelId: model.id,
        audioPath: transcript.audioPath,
        notes: transcript.notes,
        knowledgeIds: transcript.knowledgeIds,
        state: TranscriptState.stopped,
      ),
    );
    unawaited(_service.run(widget.id));
  }

  Future<void> _writeNotes() async {
    final l10n = AppLocalizations.of(context);
    final transcript = _transcript;
    final modelId = ref.read(chatProvider).selectedModel;
    if (transcript == null) return;
    if (modelId.isEmpty) return _say(l10n.transcriptNotesNoModel);
    if (!await ref.read(isOnDeviceModelProvider)(modelId)) {
      if (!mounted) return;
      final agreed = await showAppConfirm(
        context: context,
        title: l10n.transcriptNotesRemote(modelId),
        message: l10n.transcriptNotesRemoteMessage,
        confirmLabel: l10n.transcriptNotesSend,
        cancelLabel: l10n.cancel,
      );
      if (!agreed) return;
    }
    if (!mounted) return;
    final ask = ref.read(backgroundModelCallProvider);
    setState(() => _busy = l10n.transcriptNotes);
    try {
      final notes = await TranscriptNotes(
        ({required systemPrompt, required userPrompt, required maxTokens}) =>
            ask(
          systemPrompt: systemPrompt,
          userPrompt: userPrompt,
          modelId: modelId,
          maxTokens: maxTokens,
          limit: const Duration(minutes: 5),
        ),
      ).write(
        transcript,
        actionsTitle: l10n.transcriptNotesActions,
        isStopped: () => !mounted,
        onPart: (part, parts) => setState(
          () => _busy = l10n.transcriptNotesPart(part, parts),
        ),
      );
      if (notes.isEmpty) return;
      await _service.update(widget.id, (item) => item.copyWith(notes: notes));
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    } catch (error) {
      debugPrint('Transcript notes failed: $error');
      if (mounted) _say(l10n.transcriptNotesFailed);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _addToKnowledge() async {
    final l10n = AppLocalizations.of(context);
    final transcript = _transcript;
    if (transcript == null) return;
    final rag = ref.read(ragServiceProvider);
    setState(() => _busy = l10n.transcriptKnowledgeAdd);
    Directory? folder;
    try {
      folder = await (await getTemporaryDirectory()).createTemp('transcript_');
      final file = File(p.join(folder.path, _fileName(transcript, 'md')));
      await file.writeAsString(transcript.toMarkdown());
      final document = await rag.ingestDocument(file);
      for (final old in transcript.knowledgeIds) {
        if (old != document.id) await rag.deleteDocument(old);
      }
      await _service.update(
        widget.id,
        (item) => item.copyWith(knowledgeIds: [document.id]),
      );
      if (mounted) _say(l10n.transcriptKnowledgeAdded);
    } catch (error) {
      if (mounted) _say('$error');
    } finally {
      if (await folder?.exists() ?? false) {
        await folder!.delete(recursive: true);
      }
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _guessSpeakers(bool on) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = l10n.transcriptGuessSpeakers);
    try {
      await _service.guessSpeakers(widget.id, on);
    } catch (_) {
      if (mounted) _say(l10n.transcriptProblemMissing);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  static String _fileName(Transcript transcript, String extension) {
    final name =
        transcript.name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]+'), ' ');
    return '${name.trim().isEmpty ? 'transcript' : name.trim()}.$extension';
  }

  /// The name and content in a format the user picks.
  Future<(String, String)?> _export(Transcript transcript) async {
    final l10n = AppLocalizations.of(context);
    PocketPickerItem<_Format> item(_Format format, String title) =>
        PocketPickerItem(
          value: format,
          title: title,
          icon: Icons.description_outlined,
        );
    final format = await PocketGlassPickerSheet.show<_Format>(
      context: context,
      title: transcript.name,
      items: [
        item(_Format.text, l10n.transcriptFormatText),
        item(_Format.markdown, 'Markdown'),
        if (transcript.lines.isNotEmpty)
          item(_Format.subtitles, l10n.transcriptFormatSubtitles),
      ],
    );
    return switch (format) {
      null => null,
      _Format.text => (
          _fileName(transcript, 'txt'),
          transcript.toPlainText(),
        ),
      _Format.markdown => (
          _fileName(transcript, 'md'),
          transcript.toMarkdown(),
        ),
      _Format.subtitles => (_fileName(transcript, 'srt'), transcript.toSrt()),
    };
  }

  Future<void> _share(Transcript transcript) async {
    final export = await _export(transcript);
    if (export == null) return;
    final folder =
        await (await getTemporaryDirectory()).createTemp('transcript_');
    final file = File(p.join(folder.path, export.$1));
    await file.writeAsString(export.$2);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'text/plain')]),
    );
  }

  Future<void> _saveFile(Transcript transcript) async {
    final export = await _export(transcript);
    if (export == null) return;
    await FilePicker.platform.saveFile(
      fileName: export.$1,
      bytes: utf8.encode(export.$2),
    );
  }

  Future<void> _delete(Transcript transcript) async {
    final l10n = AppLocalizations.of(context);
    if (!await showAppConfirm(
      context: context,
      title: l10n.transcriptDelete,
      message: l10n.transcriptDeleteMessage,
      confirmLabel: l10n.transcriptDelete,
      cancelLabel: l10n.cancel,
      destructive: true,
    )) {
      return;
    }
    if (!mounted) return;
    if (transcript.knowledgeIds.isNotEmpty) {
      final rag = ref.read(ragServiceProvider);
      if (await showAppConfirm(
        context: context,
        title: transcript.name,
        message: l10n.transcriptDeleteKnowledge,
        confirmLabel: l10n.transcriptDelete,
        cancelLabel: l10n.transcriptKeep,
        destructive: true,
      )) {
        for (final id in transcript.knowledgeIds) {
          await rag.deleteDocument(id);
        }
      }
    }
    if (_player.playingPath == transcript.audioPath) {
      await _player.stopPlayback();
    }
    await _service.delete(transcript.id);
    if (mounted && context.canPop()) context.pop();
  }

  List<GlassMenuItem<_Action>> _menu(Transcript transcript) {
    final l10n = AppLocalizations.of(context);
    final settled = transcript.state != TranscriptState.running &&
        !transcript.isEmpty &&
        _busy == null;
    GlassMenuItem<_Action> item(
      _Action action,
      String title,
      IconData icon, {
      bool enabled = true,
      bool destructive = false,
    }) =>
        GlassMenuItem(
          value: action,
          label: title,
          icon: icon,
          enabled: enabled,
          destructive: destructive,
        );
    return [
      item(
        _Action.notes,
        transcript.notes.isEmpty
            ? l10n.transcriptNotesCreate
            : l10n.transcriptNotesAgain,
        Icons.checklist_rounded,
        enabled: settled,
      ),
      item(
        _Action.knowledge,
        transcript.knowledgeIds.isEmpty
            ? l10n.transcriptKnowledgeAdd
            : l10n.transcriptKnowledgeUpdate,
        Icons.menu_book_outlined,
        enabled: settled,
      ),
      if (transcript.lines.length > 1 && !_audioMissing)
        item(
          _Action.speakers,
          transcript.speakersGuessed
              ? l10n.transcriptHideSpeakers
              : l10n.transcriptGuessSpeakers,
          Icons.people_outline_rounded,
          enabled: settled,
        ),
      item(
        _Action.copy,
        l10n.transcriptCopy,
        Icons.copy_rounded,
        enabled: !transcript.isEmpty,
      ),
      item(
        _Action.share,
        l10n.transcriptShare,
        Icons.share_outlined,
        enabled: !transcript.isEmpty,
      ),
      item(
        _Action.save,
        l10n.transcriptSaveFile,
        Icons.download_rounded,
        enabled: !transcript.isEmpty,
      ),
      item(_Action.rename, l10n.audioRename, Icons.edit_outlined),
      if (!_audioMissing)
        item(
          _Action.again,
          l10n.transcriptAgain,
          Icons.refresh_rounded,
          enabled: transcript.state != TranscriptState.running,
        ),
      item(
        _Action.delete,
        l10n.transcriptDelete,
        Icons.delete_outline,
        destructive: true,
      ),
    ];
  }

  Future<void> _act(_Action action, Transcript transcript) async {
    final l10n = AppLocalizations.of(context);
    switch (action) {
      case _Action.notes:
        await _writeNotes();
      case _Action.knowledge:
        await _addToKnowledge();
      case _Action.speakers:
        await _guessSpeakers(!transcript.speakersGuessed);
      case _Action.copy:
        await Clipboard.setData(ClipboardData(text: transcript.toPlainText()));
        if (mounted) _say(l10n.transcriptCopied);
      case _Action.share:
        await _share(transcript);
      case _Action.save:
        await _saveFile(transcript);
      case _Action.rename:
        final name = await askText(
          context,
          title: l10n.audioRename,
          initial: transcript.name,
        );
        if (name != null) {
          await _service.update(widget.id, (item) => item.copyWith(name: name));
        }
      case _Action.again:
        await _again();
      case _Action.delete:
        await _delete(transcript);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final storage = ref.watch(storageServiceProvider);
    return ListenableBuilder(
      listenable:
          Listenable.merge([storage.transcriptsListenable, _service.live]),
      builder: (context, _) {
        final transcript = _transcript;
        final canSearch = transcript != null && transcript.lines.isNotEmpty;
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassDetachedAppBar(
            title: transcript?.name ?? l10n.transcripts,
            actions: [
              if (canSearch) ...[
                AppIconButton(
                  icon: _searching ? AppIcons.close : AppIcons.search,
                  tooltip: l10n.transcriptSearch,
                  onPressed: () => setState(() {
                    _searching = !_searching;
                    _query.clear();
                    _scroll.jumpTo(0);
                  }),
                ),
                AppIconButton(
                  icon: _editing
                      ? const AppIconSpec(Icons.check_rounded)
                      : AppIcons.edit,
                  tooltip:
                      _editing ? l10n.transcriptEditDone : l10n.transcriptEdit,
                  onPressed: () => setState(() => _editing = !_editing),
                ),
              ],
              if (transcript != null)
                GlassMenuButton<_Action>(
                  tooltip: l10n.transcriptMore,
                  icon: const AppIcon(AppIcons.moreVertRounded),
                  itemBuilder: (_) => _menu(transcript),
                  onSelected: (action) => _act(action, transcript),
                ),
            ],
          ),
          body: transcript == null
              ? M3EmptyState(
                  icon: Icons.graphic_eq_rounded,
                  title: l10n.transcriptGone,
                )
              : Column(
                  children: [
                    Expanded(child: _buildText(context, transcript)),
                    _buildBottom(context, transcript),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildText(BuildContext context, Transcript transcript) {
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final l10n = AppLocalizations.of(context);
    final needle = _query.text.trim().toLowerCase();
    final shown = [
      for (final (index, line) in transcript.lines.indexed)
        if (needle.isEmpty || line.text.toLowerCase().contains(needle)) index,
    ];
    return EdgeFade(
      top: topInset,
      child: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (notification.direction != ScrollDirection.idle) _follow = false;
          return false;
        },
        child: ListView.builder(
          controller: _scroll,
          padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 24),
          itemCount: shown.length + 1,
          itemBuilder: (context, position) {
            if (position == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_searching)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: PocketMinimalField(
                        label: l10n.transcriptSearch,
                        controller: _query,
                        maxLines: 1,
                        autofocus: true,
                      ),
                    ),
                  if (transcript.notes.isNotEmpty && !_searching)
                    _NotesCard(
                      notes: transcript.notes,
                      onEdit: () => _editNotes(transcript),
                    ),
                  if (transcript.flatText case final text?)
                    SelectableText(text),
                ],
              );
            }
            final index = shown[position - 1];
            final line = transcript.lines[index];
            return _Line(
              key: _keys.putIfAbsent(index, GlobalKey.new),
              line: line,
              isCurrent: index == _current,
              onTap: () => _tapLine(index, line),
            );
          },
        ),
      ),
    );
  }

  Future<void> _editNotes(Transcript transcript) async {
    final notes = await askText(
      context,
      title: AppLocalizations.of(context).transcriptNotes,
      initial: transcript.notes,
      maxLines: 14,
    );
    if (notes == null) return;
    await _service.update(widget.id, (item) => item.copyWith(notes: notes));
  }

  Widget _buildBottom(BuildContext context, Transcript transcript) {
    final l10n = AppLocalizations.of(context);
    final Widget content;
    if (_busy case final busy?) {
      content = _Working(label: busy);
    } else if (transcript.state == TranscriptState.running) {
      final total = transcript.durationMs;
      content = _Working(
        label: total == 0
            ? l10n.transcriptReading
            : l10n.transcriptProgress(
                transcriptTime(transcript.doneMs),
                transcriptTime(total),
              ),
        value: total == 0 ? null : transcript.doneMs / total,
        onStop: _service.stop,
      );
    } else {
      final unfinished = transcript.state != TranscriptState.done;
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (unfinished) ...[
            Text(
              transcript.state == TranscriptState.failed
                  ? _problem(l10n, transcript.problem)
                  : l10n.transcriptStoppedAt(transcriptTime(transcript.doneMs)),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            if (!_audioMissing)
              PocketActionButton(
                label: l10n.transcriptContinue,
                icon: Icons.play_arrow_rounded,
                onPressed: _run,
              ),
          ],
          if (!_audioMissing && !transcript.isEmpty)
            ValueListenableBuilder(
              valueListenable: _player.state,
              builder: (context, state, _) => _PlayerRow(
                isPlaying: state.isPlaying,
                time: transcript.durationMs == 0
                    ? transcriptTime(_playedMs)
                    : l10n.transcriptProgress(
                        transcriptTime(_playedMs),
                        transcriptTime(transcript.durationMs),
                      ),
                onToggle: () => state.isPlaying
                    ? _player.pausePlayback()
                    : _playFrom(_playedMs),
                onSkip: (seconds) => _playFrom(
                  (_playedMs + seconds * 1000).clamp(
                    0,
                    transcript.durationMs == 0
                        ? 1 << 31
                        : transcript.durationMs,
                  ),
                ),
              ),
            ),
        ],
      );
      if (!unfinished && (_audioMissing || transcript.isEmpty)) {
        return const SizedBox.shrink();
      }
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: GlassPanel(
          radius: 22,
          shadow: false,
          child: Material(
            type: MaterialType.transparency,
            child: Padding(padding: const EdgeInsets.all(12), child: content),
          ),
        ),
      ),
    );
  }

  static String _problem(AppLocalizations l10n, String? name) =>
      switch (TranscriptProblem.values.asNameMap()[name]) {
        TranscriptProblem.missing => l10n.transcriptProblemMissing,
        TranscriptProblem.noSound => l10n.transcriptProblemNoSound,
        TranscriptProblem.unsupported => l10n.transcriptProblemUnsupported,
        TranscriptProblem.tooLong => l10n.transcriptProblemTooLong,
        TranscriptProblem.broken => l10n.transcriptProblemBroken,
        TranscriptProblem.noSpeech => l10n.transcriptProblemNoSpeech,
        TranscriptProblem.noModel => l10n.transcriptProblemNoModel,
        TranscriptProblem.replyRunning => l10n.transcriptProblemReplyRunning,
        TranscriptProblem.lowMemory => l10n.transcriptProblemLowMemory,
        TranscriptProblem.engine || null => l10n.transcriptProblemEngine,
      };
}

class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.line,
    required this.isCurrent,
    required this.onTap,
  });

  final TranscriptLine line;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final failed = line.text == AudioTranscriptionService.notUnderstood;
    final text = failed ? l10n.transcriptNotUnderstood : line.text;
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (line.speakerChange)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
            child: Text(l10n.transcriptSpeakerChange, style: quiet),
          ),
        Semantics(
          button: true,
          selected: isCurrent,
          label: '${line.time}, $text',
          excludeSemantics: true,
          onTap: onTap,
          child: Material(
            color:
                isCurrent ? colors.surfaceContainerHighest : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 58,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(line.time, style: quiet),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          text,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.4,
                            color: failed ? colors.onSurfaceVariant : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.notes, required this.onEdit});

  final String notes;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassPanel(
        radius: 22,
        shadow: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.transcriptNotes,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  AppIconButton(
                    icon: AppIcons.edit,
                    tooltip: l10n.transcriptEdit,
                    onPressed: onEdit,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: MarkdownBody(
                  data: notes,
                  // Written from a recording: nothing in it may load.
                  sizedImageBuilder: (_) => const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Working extends StatelessWidget {
  const _Working({required this.label, this.value, this.onStop});

  final String label;
  final double? value;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: value?.clamp(0.0, 1.0),
                color: colors.onSurface,
                backgroundColor: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          ),
        ),
        if (onStop != null) ...[
          const SizedBox(width: 12),
          AppIconButton(
            icon: AppIcons.stop,
            tooltip: AppLocalizations.of(context).audioPause,
            onPressed: onStop,
          ),
        ],
      ],
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.isPlaying,
    required this.time,
    required this.onToggle,
    required this.onSkip,
  });

  final bool isPlaying;
  final String time;
  final VoidCallback onToggle;
  final void Function(int seconds) onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        AppIconButton(
          icon: const AppIconSpec(Icons.replay_10_rounded),
          tooltip: l10n.transcriptBack10,
          onPressed: () => onSkip(-10),
        ),
        AppIconButton(
          icon: isPlaying
              ? const AppIconSpec(Icons.pause)
              : AppIcons.playArrowRounded,
          tooltip: isPlaying ? l10n.audioPause : l10n.audioPlay,
          onPressed: onToggle,
        ),
        AppIconButton(
          icon: const AppIconSpec(Icons.forward_10_rounded),
          tooltip: l10n.transcriptForward10,
          onPressed: () => onSkip(10),
        ),
        Expanded(
          child: Text(
            time,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
