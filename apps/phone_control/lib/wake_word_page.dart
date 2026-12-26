import 'dart:async';

import 'package:blorple_shared/agent_orb.dart';
import 'package:blorple_shared/edge_fade.dart';
import 'package:blorple_shared/glass_app_bar.dart';
import 'package:blorple_shared/pocket_controls.dart';
import 'package:blorple_shared/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/app_localizations.dart';
import 'services/wake_word.dart';

enum _Step { name, listening, stuck, done }

/// Lets the user choose a name and say it a few times.
class WakeWordPage extends ConsumerStatefulWidget {
  const WakeWordPage({super.key, required this.words});

  final String words;

  @override
  ConsumerState<WakeWordPage> createState() => _WakeWordPageState();
}

class _WakeWordPageState extends ConsumerState<WakeWordPage> {
  late final _name = TextEditingController(text: widget.words);
  late final WakeWord _wake = ref.read(wakeWordProvider.notifier);
  var _step = _Step.name;
  var _count = 0;
  String? _hint;

  String get _words => _name.text.trim();

  @override
  void dispose() {
    if (_step == _Step.listening || _step == _Step.stuck) {
      unawaited(_wake.leave());
    }
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_words.isEmpty) return;
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);
    if (!await _wake.allow()) {
      if (mounted) setState(() => _hint = l10n.wakeAllow);
      return;
    }
    await _wake.begin();
    if (!mounted) return;
    setState(() {
      _step = _Step.listening;
      _count = 0;
      _hint = null;
    });
    await _listen(l10n);
  }

  Future<void> _listen(AppLocalizations l10n) async {
    var different = 0;
    var short = 0;
    while (mounted && _count < WakeWord.recordings) {
      final (:outcome, :count) = await _wake.record();
      if (!mounted) return;
      if (outcome == WakeRecording.ok) {
        unawaited(HapticFeedback.mediumImpact());
        different = 0;
      }
      if (outcome == WakeRecording.different && ++different == 3) {
        // The first recordings may have been the odd ones.
        await _wake.begin();
        if (!mounted) return;
        different = 0;
      }
      // One short recording was cut off; two mean the name is too short.
      short = outcome == WakeRecording.short ? short + 1 : 0;
      final stuck = outcome == WakeRecording.busy || short == 2;
      setState(() {
        _count =
            different == 0 && outcome == WakeRecording.different ? 0 : count;
        _hint = switch (outcome) {
          WakeRecording.ok => null,
          WakeRecording.quiet => l10n.wakeQuiet,
          WakeRecording.short => stuck ? l10n.wakeShort : l10n.wakeQuiet,
          WakeRecording.different => l10n.wakeDifferent,
          WakeRecording.busy => l10n.wakeBusy,
        };
        // Nothing the user can say again would help here.
        if (stuck) _step = _Step.stuck;
      });
      if (stuck) return _wake.leave();
    }
    await _wake.learn(_words);
    if (!mounted) return;
    unawaited(HapticFeedback.heavyImpact());
    setState(() {
      _step = _Step.done;
      _hint = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final asking = _step == _Step.name || _step == _Step.stuck;
    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(title: l10n.wakeTitle),
      body: SafeArea(
        top: false,
        child: EdgeFade(
          top: topInset,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, topInset + 40, 16, 36),
            children: [
              Center(
                child: ExcludeSemantics(
                  child: AgentOrb(
                    state: _step == _Step.listening
                        ? AgentOrbState.searching
                        : AgentOrbState.base,
                    size: 112,
                    density: 2,
                    dotSize: .8,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 22),
                child: Semantics(
                  liveRegion: !asking,
                  child: Text(
                    switch (_step) {
                      _Step.name || _Step.stuck => l10n.wakeName,
                      _Step.listening => l10n.wakeSay(_words),
                      _Step.done => l10n.wakeDone(_words),
                    },
                    textAlign: TextAlign.center,
                    style: text.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (_step == _Step.listening)
                Semantics(
                  label: '$_count / ${WakeWord.recordings}',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < WakeWord.recordings; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          width: i < _count ? 16 : 12,
                          height: i < _count ? 16 : 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colors.onSurface
                                .withValues(alpha: i < _count ? 1 : .16),
                          ),
                        ),
                    ],
                  ),
                ),
              if (asking)
                PocketMinimalField(
                  label: l10n.wakeTitle,
                  controller: _name,
                  hintText: 'Hello Blorple',
                  maxLines: 1,
                  onSubmitted: (_) => _start(),
                ),
              if (_hint case final hint?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 20, 8, 0),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      hint,
                      textAlign: TextAlign.center,
                      style: text.bodyLarge,
                    ),
                  ),
                ),
              const SizedBox(height: 22),
              if (_step != _Step.listening)
                LiquidGlassPrimaryButton(
                  height: 64,
                  label: asking ? l10n.phoneStart : l10n.wakeFinish,
                  onPressed: asking ? _start : () => Navigator.pop(context),
                ),
              if (_step == _Step.name)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 22, 8, 0),
                  child: Text(
                    l10n.wakeAbout,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
