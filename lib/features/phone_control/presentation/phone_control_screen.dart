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

  void _start(UnifiedModel model) {
    if (_task.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    unawaited(ref.read(sttProvider.notifier).stopListening());
    HapticFeedback.selectionClick();
    unawaited(
      ref.read(phoneControlProvider.notifier).start(
            _task.text,
            model,
            Localizations.localeOf(context),
          ),
    );
  }

  Future<void> _speak() async {
    final speech = ref.read(sttProvider.notifier);
    if (ref.read(sttProvider).isListening) return speech.stopListening();
    await speech.startListening((words) {
      if (!mounted) return;
      _task.value = TextEditingValue(
        text: words,
        selection: TextSelection.collapsed(offset: words.length),
      );
    });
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
              else if (!agreed || !status.enabled)
                ..._setup(l10n, agreed)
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

  /// Says what is read and where it goes before anything can be turned on.
  List<Widget> _setup(AppLocalizations l10n, bool agreed) {
    final phone = ref.read(phoneChannelProvider);
    return [
      _paragraph(l10n.phoneIntro),
      _paragraph(l10n.phoneIntroModel),
      _paragraph(l10n.phoneIntroAsk),
      _paragraph(l10n.phoneIntroNever),
      const SizedBox(height: 8),
      LiquidGlassPrimaryButton(
        height: 48,
        label: agreed ? l10n.phoneOpenSettings : l10n.phoneTurnOn,
        onPressed: () async {
          await ref.read(phoneControlProvider.notifier).setAgreed(true);
          await phone.openSettings();
        },
      ),
      const SizedBox(height: 10),
      if (agreed)
        LiquidGlassPrimaryButton(
          height: 48,
          secondary: true,
          label: l10n.phoneGreyedOut,
          onPressed: phone.openAppInfo,
        )
      else
        LiquidGlassPrimaryButton(
          height: 48,
          secondary: true,
          label: l10n.phoneNotNow,
          onPressed: () => context.canPop() ? context.pop() : null,
        ),
    ];
  }

  List<Widget> _ready(AppLocalizations l10n) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(phoneControlProvider);
    final notifier = ref.read(phoneControlProvider.notifier);
    final (:all, :picked) = ref.watch(phoneModelProvider);
    final listening = ref.watch(sttProvider.select((s) => s.isListening));
    final names = ref.watch(_appNamesProvider).asData?.value ?? const {};
    final result = state.result;

    return [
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
              const SizedBox(height: 14),
              if (state.running)
                LiquidGlassPrimaryButton(
                  height: 48,
                  icon: LucideIcons.square,
                  label: l10n.phoneStop,
                  onPressed: notifier.stop,
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: LiquidGlassPrimaryButton(
                        height: 48,
                        secondary: true,
                        icon: listening ? LucideIcons.square : LucideIcons.mic,
                        label: listening ? l10n.phoneStop : l10n.phoneSpeak,
                        onPressed: _speak,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: LiquidGlassPrimaryButton(
                        height: 48,
                        icon: LucideIcons.play,
                        label: l10n.phoneStart,
                        onPressed: picked == null ? null : () => _start(picked),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      if (state.steps.isNotEmpty || result != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 18, 8, 4),
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final step in state.steps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      step,
                      style: text.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                if (result != null)
                  Text(
                    result.text,
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: result.end == PhoneTaskEnd.failed
                          ? colors.error
                          : colors.onSurface,
                    ),
                  ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 14),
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
                  onTap: state.running || all.isEmpty
                      ? null
                      : () => _pickModel(all, picked, l10n),
                ),
                if (picked?.supportsVision ?? false) ...[
                  const SizedBox(height: 8),
                  LiquidGlassToggleListTile(
                    contentPadding: EdgeInsets.zero,
                    style: LiquidGlassToggleStyle.compact.copyWith(
                      activeColor: colors.onSurface,
                      thumbColor: colors.surface,
                      glyphOnColor: colors.surface,
                    ),
                    title: Text(l10n.phoneImages, style: text.bodyLarge),
                    value: state.sendImages,
                    onChanged: (on) => unawaited(notifier.setSendImages(on)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      if (state.apps.isNotEmpty) ...[
        AppSectionLabel(l10n.phoneApps),
        AppGroup(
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
        height: 48,
        secondary: true,
        label: l10n.phoneTurnOff,
        onPressed: () async {
          await notifier.setAgreed(false);
          await ref.read(phoneChannelProvider).turnOff();
          ref.invalidate(phoneStatusProvider);
        },
      ),
    ];
  }
}
