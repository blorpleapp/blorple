import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/design_system/pocket_controls.dart';
import '../../../core/providers.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../cloud_backup_controller.dart';
import '../data/cloud_error.dart';

/// Connects the user's own Supabase project, logs in and shows the backup.
/// Opened from Settings, and from "Log in" on the welcome screen, where it
/// returns true once the user carries on into the app.
class CloudBackupScreen extends ConsumerStatefulWidget {
  const CloudBackupScreen({super.key, this.welcome = false});

  final bool welcome;

  @override
  ConsumerState<CloudBackupScreen> createState() => _CloudBackupScreenState();
}

class _CloudBackupScreenState extends ConsumerState<CloudBackupScreen> {
  final _url = TextEditingController();
  final _token = TextEditingController();
  final _key = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _connecting = false;
  bool _byHand = false;
  bool _skipConfirmation = true;
  bool _signingUp = false;
  bool _busy = false;
  CloudErrorKind? _error;

  CloudBackupController get _cloud => ref.read(cloudBackupProvider.notifier);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    // Changing a provider is not allowed while the screen is being built.
    await Future<void>.delayed(Duration.zero);
    await _cloud.load();
    if (!mounted) return;
    _email.text = ref.read(cloudBackupProvider).connection?.email ?? '';
  }

  @override
  void dispose() {
    for (final field in [_url, _token, _key, _email, _password]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<bool> _try(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    CloudErrorKind? error;
    try {
      await action();
    } on CloudError catch (failure) {
      error = failure.kind;
    } catch (_) {
      error = CloudErrorKind.server;
    }
    if (!mounted) return false;
    setState(() {
      _busy = false;
      _error = error;
    });
    return error == null;
  }

  Future<void> _open(String url) async {
    try {
      await ref.read(externalNavigationServiceProvider).openHttpUrl(
            Uri.parse(url),
            trigger: 'cloud_backup',
            preferInAppBrowser: true,
          );
    } catch (_) {
      if (mounted) setState(() => _error = CloudErrorKind.blocked);
    }
  }

  Future<void> _connect() async {
    final done = await _try(
      () => _byHand
          ? _cloud.connect(_url.text, _key.text)
          : _cloud.setUp(
              _url.text,
              _token.text,
              skipEmailConfirmation: _skipConfirmation,
            ),
    );
    if (!done || !mounted) return;
    _token.clear();
    setState(() {
      _connecting = false;
      _signingUp = true;
    });
  }

  Future<void> _logIn({bool mergeAccounts = false}) async {
    final done = await _try(
      () => _cloud.logIn(
        _email.text,
        _password.text,
        create: _signingUp,
        mergeAccounts: mergeAccounts,
      ),
    );
    if (!mounted) return;
    if (done) {
      _password.clear();
      TextInput.finishAutofillContext();
      unawaited(_cloud.syncNow());
      return;
    }
    // The account exists now, so the next try is a login.
    if (_error == CloudErrorKind.otherAccount ||
        _error == CloudErrorKind.emailNotConfirmed) {
      setState(() => _signingUp = false);
    }
    if (_error != CloudErrorKind.otherAccount) return;
    final l10n = AppLocalizations.of(context);
    final merge = await showGlassConfirmDialog(
      context: context,
      title: l10n.cloudOtherAccountTitle,
      message: l10n.cloudOtherAccountMessage,
      confirmLabel: l10n.cloudContinue,
      cancelLabel: l10n.cloudCancel,
    );
    if (merge && mounted) await _logIn(mergeAccounts: true);
  }

  Future<void> _signOut() async {
    final l10n = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final storage = ref.read(storageServiceProvider);
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: l10n.cloudSignOut,
      message: l10n.cloudSignOutMessage,
      confirmLabel: l10n.cloudSignOut,
      cancelLabel: l10n.cloudCancel,
    );
    if (!confirmed) return;
    await _cloud.signOut();
    await storage.saveSetting(
      AppConstants.cinematicOnboardingCompletedKey,
      false,
    );
    router.go('/onboarding');
  }

  Future<void> _disconnect() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: l10n.cloudDisconnect,
      message: l10n.cloudDisconnectMessage,
      confirmLabel: l10n.cloudDisconnect,
      cancelLabel: l10n.cloudCancel,
      destructive: true,
    );
    if (!confirmed) return;
    await _cloud.disconnect();
    if (mounted) setState(() => _error = null);
  }

  Future<void> _unlock() => showGlassSheet<void>(
        context: context,
        builder: (_) => const _UnlockSheet(),
      );

  Future<void> _askMassDelete(int count) async {
    final l10n = AppLocalizations.of(context);
    final delete = await showGlassConfirmDialog(
      context: context,
      title: l10n.cloudMassDeleteTitle(count),
      message: l10n.cloudMassDeleteMessage,
      confirmLabel: l10n.cloudDelete,
      cancelLabel: l10n.cloudCancel,
      destructive: true,
    );
    if (delete) await _cloud.syncNow(allowMassDelete: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(cloudBackupProvider);
    final children = switch (state.stage) {
      CloudStage.loading => const <Widget>[],
      CloudStage.disconnected =>
        _connecting ? _connectForm(l10n) : _question(l10n),
      CloudStage.signedOut => _loginForm(l10n, state),
      CloudStage.signedIn => _status(l10n, state),
    };
    final canGoBack = state.stage == CloudStage.disconnected && _connecting;
    return PopScope(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _connecting = false);
      },
      child: AppPage(
        title: l10n.cloudTitle,
        onBack: () => Navigator.of(context).maybePop(),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            32,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandLogo(asset: BrandLogo.supabase, size: 56),
            const SizedBox(height: 16),
            Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );

  Widget _link(String label, IconData icon, VoidCallback onTap) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 16),
          label: Text(label),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size(48, 48),
            padding: EdgeInsets.zero,
          ),
        ),
      );

  List<Widget> _errorLine(AppLocalizations l10n, CloudErrorKind? error) => [
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.circleAlert,
                    size: 18,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      cloudErrorText(l10n, error),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ];

  Widget _toggle(
    String title,
    bool value,
    ValueChanged<bool>? onChanged, {
    bool grouped = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    return LiquidGlassToggleListTile(
      style: LiquidGlassToggleStyle.compact.copyWith(
        activeColor: colors.onSurface,
        thumbColor: colors.surface,
        glyphOnColor: colors.surface,
      ),
      contentPadding: grouped
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 4)
          : EdgeInsets.zero,
      title: Text(title),
      value: value,
      onChanged: onChanged,
    );
  }

  List<Widget> _question(AppLocalizations l10n) => [
        _heading(l10n.cloudQuestion),
        ..._errorLine(l10n, _error),
        PocketActionButton(
          label: l10n.cloudYesConnect,
          height: 50,
          onPressed: () => setState(() => _connecting = true),
        ),
        const SizedBox(height: 12),
        PocketActionButton(
          label: l10n.cloudCreateProject,
          icon: LucideIcons.externalLink,
          height: 50,
          variant: PocketButtonVariant.secondary,
          onPressed: () => _open('https://supabase.com/dashboard/new'),
        ),
      ];

  List<Widget> _connectForm(AppLocalizations l10n) => [
        PocketGlassSegmentedControl<bool>(
          options: [
            PocketSegmentOption(value: false, label: l10n.cloudAutomatic),
            PocketSegmentOption(value: true, label: l10n.cloudByHand),
          ],
          selected: _byHand,
          onChanged: _busy
              ? null
              : (value) => setState(() {
                    _byHand = value;
                    _error = null;
                  }),
        ),
        const SizedBox(height: 24),
        PocketMinimalField(
          label: l10n.cloudProjectUrl,
          controller: _url,
          hintText: 'https://abc.supabase.co',
          keyboardType: TextInputType.url,
          maxLines: 1,
        ),
        const SizedBox(height: 16),
        if (_byHand) ...[
          PocketMinimalField(
            label: l10n.cloudPublishableKey,
            controller: _key,
            hintText: 'sb_publishable_…',
            maxLines: 1,
          ),
          const SizedBox(height: 8),
          _link(l10n.cloudCopySql, LucideIcons.copy, () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(
              ClipboardData(text: await CloudBackupController.loadSql()),
            );
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.cloudSqlCopied)),
            );
          }),
          _link(
            l10n.cloudOpenSqlEditor,
            LucideIcons.externalLink,
            () => _open('https://supabase.com/dashboard/project/_/sql/new'),
          ),
        ] else ...[
          PocketMinimalField(
            label: l10n.cloudAccessToken,
            controller: _token,
            hintText: 'sbp_…',
            helperText: l10n.cloudTokenNote,
            secretLabels: (show: l10n.showPassword, hide: l10n.hidePassword),
          ),
          const SizedBox(height: 8),
          _link(
            l10n.cloudCreateToken,
            LucideIcons.externalLink,
            () => _open('https://supabase.com/dashboard/account/tokens'),
          ),
          _toggle(
            l10n.cloudSkipConfirmation,
            _skipConfirmation,
            _busy ? null : (value) => setState(() => _skipConfirmation = value),
          ),
        ],
        const SizedBox(height: 20),
        ..._errorLine(l10n, _error),
        PocketActionButton(
          label: l10n.cloudConnect,
          height: 50,
          loading: _busy,
          onPressed: _busy ? null : _connect,
        ),
      ];

  List<Widget> _loginForm(AppLocalizations l10n, CloudBackupState state) => [
        _heading(state.connection!.url.host),
        PocketGlassSegmentedControl<bool>(
          options: [
            PocketSegmentOption(value: false, label: l10n.cloudLogIn),
            PocketSegmentOption(value: true, label: l10n.cloudSignUp),
          ],
          selected: _signingUp,
          onChanged: _busy
              ? null
              : (value) => setState(() {
                    _signingUp = value;
                    _error = null;
                  }),
        ),
        const SizedBox(height: 24),
        AutofillGroup(
          child: Column(
            children: [
              PocketMinimalField(
                label: l10n.cloudEmail,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                maxLines: 1,
                autofillHints: const [AutofillHints.username],
              ),
              const SizedBox(height: 16),
              PocketMinimalField(
                label: l10n.cloudPassword,
                controller: _password,
                secretLabels: (
                  show: l10n.showPassword,
                  hide: l10n.hidePassword
                ),
                autofillHints: [
                  _signingUp
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                onSubmitted: _busy ? null : (_) => _logIn(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ..._errorLine(l10n, _error ?? state.error),
        PocketActionButton(
          label: _signingUp ? l10n.cloudSignUp : l10n.cloudLogIn,
          height: 50,
          loading: _busy,
          onPressed: _busy ? null : _logIn,
        ),
        const SizedBox(height: 12),
        PocketActionButton(
          label: l10n.cloudOtherProject,
          height: 50,
          variant: PocketButtonVariant.secondary,
          onPressed: _busy ? null : _disconnect,
        ),
      ];

  List<Widget> _status(AppLocalizations l10n, CloudBackupState state) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final ref = state.connection!.projectRef;
    final last = state.lastSync?.toLocal();
    final step = _stepName(l10n, state.step);
    final status = state.syncing
        ? step == null
            ? l10n.cloudChecking
            : state.restoring
                ? l10n.cloudRestoring(step)
                : l10n.cloudBackingUp(step)
        : last == null
            ? l10n.cloudNotYet
            : l10n.cloudBackedUp(
                '${MaterialLocalizations.of(context).formatShortDate(last)}, '
                '${TimeOfDay.fromDateTime(last).format(context)}',
              );
    return [
      Text(
        state.connection!.email ?? '',
        style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 4),
      Text(
        state.connection!.url.host,
        style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
      ),
      const SizedBox(height: 20),
      Semantics(
        liveRegion: true,
        child: Text(status, style: text.bodyLarge),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 4,
        child: state.syncing
            ? LinearProgressIndicator(
                color: colors.onSurface,
                backgroundColor: colors.onSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2),
              )
            : null,
      ),
      const SizedBox(height: 20),
      if (state.error == CloudErrorKind.massDelete) ...[
        ..._errorLine(l10n, state.error),
        PocketActionButton(
          label: l10n.cloudBringBack,
          height: 50,
          onPressed: _cloud.restoreMissing,
        ),
        const SizedBox(height: 12),
        PocketActionButton(
          label: l10n.cloudDeleteToo,
          height: 50,
          variant: PocketButtonVariant.secondary,
          onPressed: () => _askMassDelete(state.missing),
        ),
      ] else ...[
        ..._errorLine(l10n, state.error),
        if (state.filesTooLarge > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(l10n.cloudFilesTooLarge(state.filesTooLarge)),
          ),
        if (widget.welcome) ...[
          PocketActionButton(
            label: l10n.cloudContinue,
            height: 50,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 12),
        ],
        PocketActionButton(
          label: l10n.cloudBackUpNow,
          height: 50,
          variant: widget.welcome
              ? PocketButtonVariant.secondary
              : PocketButtonVariant.primary,
          onPressed: state.syncing ? null : _cloud.syncNow,
        ),
      ],
      const SizedBox(height: 20),
      AppGroup(
        margin: EdgeInsets.zero,
        children: [
          _toggle(
            l10n.cloudAutomaticBackup,
            state.automatic,
            _cloud.setAutomatic,
            grouped: true,
          ),
          if (state.vaultLocked && !state.syncing && last != null)
            AppNavTile(
              icon: AppIcons.lock,
              title: l10n.cloudUnlockKeys,
              onTap: _unlock,
            ),
          if (ref != null)
            AppNavTile(
              icon: AppIcons.openInNew,
              title: l10n.cloudViewData,
              onTap: () =>
                  _open('https://supabase.com/dashboard/project/$ref/editor'),
            ),
          if (!widget.welcome)
            AppNavTile(
              icon: AppIcons.powerSettingsNewRounded,
              title: l10n.cloudSignOut,
              onTap: _signOut,
            ),
          AppNavTile(
            icon: AppIcons.cloudOffRounded,
            title: l10n.cloudDisconnect,
            destructive: true,
            onTap: _disconnect,
          ),
        ],
      ),
    ];
  }

  static String? _stepName(AppLocalizations l10n, String? table) =>
      switch (table) {
        null => null,
        'blorple_chats' => l10n.cloudStepChats,
        'blorple_code_sessions' => l10n.cloudStepCode,
        'blorple_documents' => l10n.cloudStepDocuments,
        'blorple_files' => l10n.cloudStepFiles,
        'blorple_settings' || 'blorple_profile' => l10n.cloudStepSettings,
        _ => l10n.cloudStepOther,
      };
}

String cloudErrorText(AppLocalizations l10n, CloudErrorKind kind) =>
    switch (kind) {
      CloudErrorKind.invalidUrl => l10n.cloudErrorUrl,
      CloudErrorKind.invalidKey => l10n.cloudErrorKey,
      CloudErrorKind.secretKey => l10n.cloudErrorSecretKey,
      CloudErrorKind.unreachable => l10n.cloudErrorUnreachable,
      CloudErrorKind.blocked => l10n.cloudErrorBlocked,
      CloudErrorKind.paused => l10n.cloudErrorPaused,
      CloudErrorKind.setupMissing => l10n.cloudErrorSetup,
      CloudErrorKind.updateNeeded => l10n.cloudErrorUpdate,
      CloudErrorKind.setupToken => l10n.cloudErrorToken,
      CloudErrorKind.wrongPassword => l10n.cloudErrorPassword,
      CloudErrorKind.emailTaken => l10n.cloudErrorEmailTaken,
      CloudErrorKind.emailInvalid => l10n.cloudErrorEmail,
      CloudErrorKind.emailNotConfirmed => l10n.cloudErrorConfirm,
      CloudErrorKind.weakPassword => l10n.cloudErrorWeak,
      CloudErrorKind.signupsOff => l10n.cloudErrorSignups,
      CloudErrorKind.sessionExpired => l10n.cloudErrorSession,
      CloudErrorKind.storageFull ||
      CloudErrorKind.tooLarge =>
        l10n.cloudErrorFull,
      CloudErrorKind.rateLimited => l10n.cloudErrorRate,
      CloudErrorKind.vaultLocked => l10n.cloudErrorVault,
      CloudErrorKind.massDelete => l10n.cloudErrorMassDelete,
      CloudErrorKind.otherAccount => l10n.cloudOtherAccountTitle,
      CloudErrorKind.cancelled ||
      CloudErrorKind.server =>
        l10n.cloudErrorServer,
    };

/// Opens API keys that were locked with an earlier account password.
class _UnlockSheet extends ConsumerStatefulWidget {
  const _UnlockSheet();

  @override
  ConsumerState<_UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends ConsumerState<_UnlockSheet> {
  final _password = TextEditingController();
  bool _busy = false;
  CloudErrorKind? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } on CloudError catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.kind;
        });
      }
    }
  }

  Future<void> _startOver() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: l10n.cloudReplaceKeys,
      message: l10n.cloudReplaceKeysMessage,
      confirmLabel: l10n.cloudReplaceKeys,
      cancelLabel: l10n.cloudCancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _run(ref.read(cloudBackupProvider.notifier).replaceVault);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cloud = ref.read(cloudBackupProvider.notifier);
    return LiquidGlassSheetBody(
      title: l10n.cloudUnlockKeys,
      footer: PocketActionButton(
        label: l10n.cloudUnlock,
        height: 50,
        loading: _busy,
        onPressed:
            _busy ? null : () => _run(() => cloud.unlockVault(_password.text)),
      ),
      children: [
        PocketMinimalField(
          label: l10n.cloudOldPassword,
          controller: _password,
          secretLabels: (show: l10n.showPassword, hide: l10n.hidePassword),
          autofocus: true,
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            cloudErrorText(l10n, _error!),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (cloud.canReplaceVault) ...[
          const SizedBox(height: 12),
          PocketActionButton(
            label: l10n.cloudReplaceKeys,
            variant: PocketButtonVariant.secondary,
            onPressed: _busy ? null : _startOver,
          ),
        ],
      ],
    );
  }
}
