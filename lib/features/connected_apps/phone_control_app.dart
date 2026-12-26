import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/design_system.dart';
import '../../l10n/app_localizations.dart';
import '../../services/external_navigation_service.dart';
import '../../services/intent_action_service.dart';
import '../chat/presentation/providers/models_provider.dart';
import 'connected_apps_provider.dart';

const _package = 'app.blorple.control';

final phoneControlIntentsProvider =
    Provider<IntentActionService>((ref) => PlatformIntentActionService());

final _installedProvider = FutureProvider.autoDispose<bool>(
  (ref) async => (await ref.watch(phoneControlIntentsProvider).apps())
      .containsKey(_package),
);

/// Connects the Phone Control app and shows the models it can use. Tasks are
/// given in that app only. It is an app of its own because Google Play does not
/// allow what it does, so nothing in the Google Play build may lead here.
class PhoneControlPage extends ConsumerStatefulWidget {
  const PhoneControlPage({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PhoneControlPage()),
      );

  @override
  ConsumerState<PhoneControlPage> createState() => _PhoneControlPageState();
}

class _PhoneControlPageState extends ConsumerState<PhoneControlPage> {
  /// The app may have been installed or removed meanwhile.
  late final _return = AppLifecycleListener(
    onResume: () => ref.invalidate(_installedProvider),
  );

  @override
  void initState() {
    super.initState();
    _return;
  }

  @override
  void dispose() {
    _return.dispose();
    super.dispose();
  }

  Future<void> _get() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ExternalNavigationService().openHttpUrl(
        Uri.https(
          'github.com',
          '/blorpleapp/blorple/releases/tag/phone-control',
        ),
        trigger: 'phone_control_app',
      );
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _remove(ConnectedApp app, AppLocalizations l10n) async {
    if (!await showAppConfirm(
      context: context,
      title: l10n.connectedAppRemove(app.label),
      message: l10n.phoneControlRemoveConfirm,
      confirmLabel: l10n.mcpProgramRemove,
      cancelLabel: l10n.cancel,
      destructive: true,
    )) {
      return;
    }
    await ref.read(connectedAppsProvider.notifier).remove(app.package);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final intents = ref.watch(phoneControlIntentsProvider);
    final installed = ref.watch(_installedProvider).asData?.value;
    final app = ref
        .watch(connectedAppsProvider)
        .asData
        ?.value
        .where((app) => app.package == _package)
        .firstOrNull;
    final models = [
      if (app != null && installed == true)
        for (final model
            in ref.watch(unifiedModelsProvider).asData?.value ?? const [])
          if (model.availabilityState == 'ready') model,
    ];

    final top = <Widget>[
      if (installed != null) ...[
        Center(
          child: ExcludeSemantics(
            child: Image.asset(
              'assets/branding/app/phone-control.png',
              width: 96,
              height: 96,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 22),
          child: Text(
            !installed
                ? l10n.phoneControlAbout
                : app == null
                    ? l10n.phoneControlConnect
                    : l10n.computersConnected,
            textAlign: TextAlign.center,
            style: app == null || !installed
                ? text.bodyLarge
                : text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        LiquidGlassPrimaryButton(
          height: 56,
          label: !installed
              ? l10n.phoneControlGet
              : app == null
                  ? l10n.computersConnect
                  : l10n.phoneControlOpen,
          // It asks for the connection itself, and Android says who asks.
          onPressed: installed
              ? () => unawaited(intents.openApp(_package))
              : () => unawaited(_get()),
        ),
      ],
      if (installed == true && app != null) ...[
        const SizedBox(height: 18),
        AppGroup(
          margin: EdgeInsets.zero,
          children: [
            AppListTile(
              icon: AppIcons.history,
              title: l10n.history,
              onTap: () => unawaited(intents.openPhoneHistory()),
            ),
            AppListTile(
              icon: AppIcons.close,
              title: l10n.connectedAppRemove(app.label),
              onTap: () => unawaited(_remove(app, l10n)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AppSectionLabel(l10n.storageModelsUsed),
      ],
    ];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(title: l10n.phoneControlTitle),
      body: AppBarFade(
        child: SafeArea(
          top: false,
          child: ListView.builder(
            padding: EdgeInsets.fromLTRB(
              16,
              LiquidGlassDetachedAppBar.bodyInset(context) + 24,
              16,
              32,
            ),
            // An online provider can have hundreds of models.
            itemCount: top.length + models.length,
            itemBuilder: (context, index) {
              if (index < top.length) return top[index];
              final model = models[index - top.length];
              const round = Radius.circular(AppRadii.xl);
              return Material(
                color: colors.surfaceContainerHigh,
                borderRadius: BorderRadius.vertical(
                  top: index == top.length ? round : Radius.zero,
                  bottom: model == models.last ? round : Radius.zero,
                ),
                child: ListTile(
                  title: Text(model.name),
                  subtitle: Text(model.providerLabel),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
