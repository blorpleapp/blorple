import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/design_system/pocket_design_system.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../../chat/presentation/providers/audio_provider.dart';
import '../../chat/presentation/providers/models_provider.dart';
import '../providers/phone_control_provider.dart';
import '../services/phone_agent.dart';

/// Labels of the installed apps, for the list of remembered decisions.
final _appNamesProvider = FutureProvider.autoDispose<Map<String, String>>(
  (ref) => ref.watch(phoneChannelProvider).apps(),
);

/// Give Blorple a task to do in the phone's apps (`/phone-control`). Not in
/// the Google Play build, which does not allow it.
class PhoneControlScreen extends ConsumerStatefulWidget {
  const PhoneControlScreen({super.key});

  @override
  ConsumerState<PhoneControlScreen> createState() => _PhoneControlScreenState();
}

class _PhoneControlScreenState extends ConsumerState<PhoneControlScreen>
    with WidgetsBindingObserver {
  final _task = TextEditingController();
  var _spoken = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _task.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The switch is in Android settings, so look again on return.
    if (state == AppLifecycleState.resumed) ref.invalidate(phoneStatusProvider);
  }

  void _start(String task) {
    final model = ref.read(phoneModelProvider).picked;
    if (task.trim().isEmpty || model == null) return;
    _task.text = task;
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    unawaited(
      ref.read(phoneControlProvider.notifier).start(
            task,
            model,
            Localizations.localeOf(context),
          ),
    );
  }

  Future<void> _speak() async {
    final speech = ref.read(sttProvider.notifier);
    if (ref.read(sttProvider).isListening) return speech.stopListening();
    HapticFeedback.selectionClick();
    _task.clear();
    _spoken = true;
    await speech.startListening((words) {
      if (!mounted || !_spoken) return;
      _task.value = TextEditingValue(
        text: words,
        selection: TextSelection.collapsed(offset: words.length),
      );
    });
  }

  /// A spoken task starts by itself, so it needs one tap and no typing. The
  /// last words can arrive just after listening ended.
  Future<void> _afterSpeech() async {
    if (!_spoken) return;
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted || !_spoken) return;
    _spoken = false;
    _start(_task.text);
  }

  Future<void> _pickModel(
    List<UnifiedModel> all,
    UnifiedModel? picked,
    AppLocalizations l10n,
  ) async {
    final id = await PocketGlassPickerSheet.show<String>(
      context: context,
      title: l10n.phoneModel,
      selectedValue: picked?.id,
      items: [
        for (final model in all)
          PocketPickerItem(
            value: model.id,
            title: model.name,
            group: model.providerLabel,
          ),
      ],
    );
    if (id != null) await ref.read(phoneControlProvider.notifier).setModel(id);
  }

  Future<void> _editApp(
    String package,
    String name,
    bool allowed,
    AppLocalizations l10n,
  ) async {
    final choice = await PocketGlassPickerSheet.show<String>(
      context: context,
      title: name,
      selectedValue: allowed ? 'yes' : 'no',
      items: [
        PocketPickerItem(value: 'yes', title: l10n.phoneAppAllowed),
        PocketPickerItem(value: 'ask', title: l10n.phoneAppAsk),
        PocketPickerItem(value: 'no', title: l10n.phoneAppNever),
      ],
    );
    if (choice == null) return;
    await ref.read(phoneControlProvider.notifier).setApp(
          package,
          switch (choice) { 'yes' => true, 'no' => false, _ => null },
        );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final status = ref.watch(phoneStatusProvider).asData?.value;
    final agreed = ref.watch(phoneControlProvider.select((s) => s.agreed));
    ref.listen(sttProvider.select((s) => s.isListening), (was, listening) {
      if (was == true && !listening) unawaited(_afterSpeech());
    });

    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.phoneTitle,
        onBack: () => context.canPop() ? context.pop() : context.go('/chat'),
      ),
      body: SafeArea(
        top: false,
        child: EdgeFade(
          top: topInset,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 36),
            children: [
              if (status == null)
                const SizedBox.shrink()
              else if (!status.supported)
                _paragraph(l10n.phoneNeedsAndroid11)
              else if (!agreed)
                ..._introduction(l10n)
              else if (!status.enabled)
                ..._switchHelp(l10n)
              else
                ..._ready(l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paragraph(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      );

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 20),
        child: Semantics(
          header: true,
          child: Text(
            text,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      );

  Widget _point(Widget mark, String text) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              mark,
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  /// Says what is read and where it goes before anything can be turned on.
  List<Widget> _introduction(AppLocalizations l10n) {
    Widget point(IconData icon, String text) =>
        _point(LiquidGlassIconBadge(icon: icon), text);
    return [
      _heading(l10n.phoneIntroTitle),
      point(LucideIcons.pointer, l10n.phoneIntro),
      point(LucideIcons.eye, l10n.phoneIntroModel),
      point(LucideIcons.messageCircleQuestionMark, l10n.phoneIntroAsk),
      point(LucideIcons.shieldCheck, l10n.phoneIntroNever),
      point(LucideIcons.hand, l10n.phoneIntroStop),
      const SizedBox(height: 8),
      LiquidGlassPrimaryButton(
        height: 56,
        label: l10n.phoneTurnOn,
        onPressed: () =>
            ref.read(phoneControlProvider.notifier).setAgreed(true),
      ),
      const SizedBox(height: 10),
      LiquidGlassPrimaryButton(
        height: 56,
        secondary: true,
        label: l10n.phoneNotNow,
        onPressed: () => context.canPop() ? context.pop() : null,
      ),
    ];
  }

  /// The switch is in Android's settings, where only the user can turn it on.
  List<Widget> _switchHelp(AppLocalizations l10n) {
    final colors = Theme.of(context).colorScheme;
    final phone = ref.read(phoneChannelProvider);
    Widget number(int value) => Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.onSurface.withValues(alpha: 0.07),
          ),
          child: Text(
            '$value',
            textScaler: TextScaler.noScaling,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        );
    return [
      _heading(l10n.phoneSwitchTitle),
      _point(number(1), l10n.phoneSwitchStep1),
      _point(number(2), l10n.phoneSwitchStep2(l10n.phoneTitle)),
      _point(number(3), l10n.phoneSwitchStep3),
      const SizedBox(height: 8),
      LiquidGlassPrimaryButton(
        height: 56,
        label: l10n.phoneOpenSettings,
        onPressed: phone.openSettings,
      ),
      const SizedBox(height: 10),
      LiquidGlassPrimaryButton(
        height: 56,
        secondary: true,
        label: l10n.phoneGreyedOut,
        onPressed: () async {
          if (await showAppConfirm(
            context: context,
            title: l10n.phoneGreyedOut,
            message: l10n.phoneGreyedHelp,
            confirmLabel: l10n.phoneContinue,
            cancelLabel: l10n.cancel,
          )) {
            await phone.openAppInfo();
          }
        },
      ),
    ];
  }

  Future<void> _turnOff(AppLocalizations l10n) async {
    if (!await showAppConfirm(
      context: context,
      title: l10n.phoneTurnOff,
      message: l10n.phoneTurnOffConfirm,
      confirmLabel: l10n.phoneTurnOff,
      cancelLabel: l10n.cancel,
    )) {
      return;
    }
    await ref.read(phoneControlProvider.notifier).setAgreed(false);
    await ref.read(phoneChannelProvider).turnOff();
    if (mounted) ref.invalidate(phoneStatusProvider);
  }

  List<Widget> _ready(AppLocalizations l10n) {
    final running = ref.watch(phoneControlProvider.select((s) => s.running));
    return running
        ? _working(l10n)
        : [
            ..._ask(l10n),
            ..._options(l10n),
          ];
  }

  Widget _orb(AgentOrbState state, {VoidCallback? onTap}) => Center(
        // The button below says and does the same.
        child: ExcludeSemantics(
          child: GestureDetector(
            onTap: onTap,
            child: AgentOrb(state: state, size: 112, density: 2, dotSize: .8),
          ),
        ),
      );

  Widget _bigWords(String text, {bool live = false}) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 18, 8, 22),
        child: Semantics(
          header: !live,
          liveRegion: live,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      );

  /// While a task runs there is one thing to do here: stop it.
  List<Widget> _working(AppLocalizations l10n) {
    final colors = Theme.of(context).colorScheme;
    final steps = ref.watch(phoneControlProvider.select((s) => s.steps));
    return [
      const SizedBox(height: 28),
      _orb(AgentOrbState.working),
      _bigWords(steps.lastOrNull ?? l10n.phoneStarting, live: true),
      LiquidGlassPrimaryButton(
        height: 64,
        icon: LucideIcons.square,
        label: l10n.phoneStop,
        onPressed: ref.read(phoneControlProvider.notifier).stop,
      ),
      const SizedBox(height: 22),
      for (final step in steps.reversed.skip(1))
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Text(
            step,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
    ];
  }

  Widget _result(PhoneTaskResult result) {
    final colors = Theme.of(context).colorScheme;
    final (icon, color) = switch (result.end) {
      PhoneTaskEnd.done => (LucideIcons.circleCheck, colors.onSurface),
      PhoneTaskEnd.stopped => (LucideIcons.circleStop, colors.onSurface),
      PhoneTaskEnd.failed => (LucideIcons.circleAlert, colors.error),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: GlassPanel(
        radius: 22,
        shadow: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: SelectableText(
                    result.text,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600, color: color),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _ask(AppLocalizations l10n) {
    final picked = ref.watch(phoneModelProvider).picked;
    final listening = ref.watch(sttProvider.select((s) => s.isListening));
    final result = ref.watch(phoneControlProvider.select((s) => s.result));
    if (picked == null) {
      return [
        const SizedBox(height: 28),
        _orb(AgentOrbState.base),
        _bigWords(l10n.phoneNoModel),
        LiquidGlassPrimaryButton(
          height: 64,
          icon: LucideIcons.download,
          label: l10n.setupFindTitle,
          onPressed: () => context.push('/model-browser'),
        ),
      ];
    }
    return [
      if (result != null) _result(result) else const SizedBox(height: 12),
      _orb(
        listening ? AgentOrbState.searching : AgentOrbState.base,
        onTap: _speak,
      ),
      _bigWords(
        listening ? l10n.phoneListening : l10n.phoneHero,
        live: listening,
      ),
      LiquidGlassPrimaryButton(
        height: 64,
        icon: listening ? LucideIcons.square : LucideIcons.mic,
        label: listening ? l10n.phoneStop : l10n.phoneTapToTalk,
        onPressed: _speak,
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
              PocketMinimalField(
                label: l10n.phoneTask,
                controller: _task,
                hintText: l10n.phoneTaskHint,
                maxLines: 5,
              ),
              ValueListenableBuilder(
                valueListenable: _task,
                builder: (context, value, _) =>
                    value.text.trim().isEmpty || listening
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: LiquidGlassPrimaryButton(
                              height: 56,
                              icon: LucideIcons.play,
                              label: l10n.phoneStart,
                              onPressed: () => _start(value.text),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      AppSectionLabel(l10n.phoneExamples),
      AppGroup(
        margin: EdgeInsets.zero,
        children: [
          for (final (icon, task) in [
            (AppIcons.timer, l10n.phoneTaskHint),
            (AppIcons.playArrowRounded, l10n.phoneExampleMusic),
            (AppIcons.searchRounded, l10n.phoneExampleMaps),
          ])
            AppListTile(icon: icon, title: task, onTap: () => _start(task)),
        ],
      ),
    ];
  }

  Widget _toggle(String title, bool value, ValueChanged<bool> onChanged) {
    final colors = Theme.of(context).colorScheme;
    return LiquidGlassToggleListTile(
      contentPadding: EdgeInsets.zero,
      style: LiquidGlassToggleStyle.compact.copyWith(
        activeColor: colors.onSurface,
        thumbColor: colors.surface,
        glyphOnColor: colors.surface,
      ),
      title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
      value: value,
      onChanged: onChanged,
    );
  }

  List<Widget> _options(AppLocalizations l10n) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(phoneControlProvider);
    final notifier = ref.read(phoneControlProvider.notifier);
    final (:all, :picked) = ref.watch(phoneModelProvider);
    final names = ref.watch(_appNamesProvider).asData?.value ?? const {};

    return [
      const SizedBox(height: 8),
      AppSectionLabel(l10n.phoneOptions),
      GlassPanel(
        radius: 22,
        shadow: false,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PocketGlassSelectRow(
                  label: l10n.phoneModel,
                  value: picked?.name ?? l10n.phoneNoModel,
                  metaBadge: picked?.providerLabel,
                  onTap:
                      all.isEmpty ? null : () => _pickModel(all, picked, l10n),
                ),
                const SizedBox(height: 8),
                _toggle(l10n.phoneAloud, state.readAloud,
                    (on) => unawaited(notifier.setReadAloud(on))),
                _toggle(l10n.phoneSlow, state.slow,
                    (on) => unawaited(notifier.setSlow(on))),
                if (picked?.supportsVision ?? false)
                  _toggle(l10n.phoneImages, state.sendImages,
                      (on) => unawaited(notifier.setSendImages(on))),
              ],
            ),
          ),
        ),
      ),
      if (state.apps.isNotEmpty) ...[
        const SizedBox(height: 8),
        AppSectionLabel(l10n.phoneApps),
        AppGroup(
          margin: EdgeInsets.zero,
          children: [
            for (final app in state.apps.entries)
              AppListTile(
                title: names[app.key] ?? app.key,
                trailing: Text(
                  app.value ? l10n.phoneAppAllowed : l10n.phoneAppNever,
                  style:
                      text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                ),
                onTap: () => _editApp(
                  app.key,
                  names[app.key] ?? app.key,
                  app.value,
                  l10n,
                ),
              ),
          ],
        ),
      ],
      const SizedBox(height: 22),
      LiquidGlassPrimaryButton(
        height: 56,
        secondary: true,
        label: l10n.phoneTurnOff,
        onPressed: () => _turnOff(l10n),
      ),
    ];
  }
}
