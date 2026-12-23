import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/local_model.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../services/network_policy_service.dart';
import '../../../../services/paired_host.dart';
import '../../../../services/paired_host_finder.dart';
import '../../../../services/qr_photo_reader.dart';
import '../../../../services/remote_provider_registry.dart';
import '../providers/paired_computers_provider.dart';
import '../widgets/connect_device_sheet.dart';
import '../widgets/pair_computer_sheet.dart';

/// Pairs computers on the same network and lists the paired ones.
class ComputersScreen extends ConsumerStatefulWidget {
  const ComputersScreen({super.key, this.link});

  /// A code opened from outside the app; the person still has to agree.
  final PairedHostLink? link;

  @override
  ConsumerState<ComputersScreen> createState() => _ComputersScreenState();
}

class _ComputersScreenState extends ConsumerState<ComputersScreen> {
  PairedHostFinder? _finder;
  StreamSubscription<FoundHost>? _search;
  double _progress = 0;

  /// Null until the first search.
  List<FoundHost>? _found;

  @override
  void initState() {
    super.initState();
    final link = widget.link;
    if (link != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_confirmLink(link));
      });
    }
  }

  @override
  void dispose() {
    _finder?.cancel();
    unawaited(_search?.cancel());
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
      );

  Future<void> _confirmLink(PairedHostLink link) => showPairComputerSheet(
        context,
        ref.read(pairedComputersControllerProvider).candidate(
              baseUrl: link.baseUrl,
              name: link.name,
              key: link.key,
              fingerprint: link.fingerprint,
            ),
      );

  /// Reads a code; [expected] is the computer it has to belong to.
  Future<void> _useCode(String? raw, {FoundHost? expected}) async {
    final l10n = AppLocalizations.of(context);
    if (raw == null) return _say(l10n.computersNoCode);
    final link = PairedHostLink.tryParse(raw);
    if (link == null) return _say(l10n.computersWrongCode);
    if (expected != null && link.fingerprint != expected.fingerprint) {
      return _say(l10n.computersOtherCode);
    }
    await _confirmLink(link);
  }

  Future<void> _scan({FoundHost? expected}) async {
    final XFile? photo;
    try {
      photo = await ImagePicker().pickImage(source: ImageSource.camera);
    } on PlatformException catch (error) {
      if (mounted) _say(error.message ?? error.code);
      return;
    }
    if (photo == null) return;
    String? code;
    try {
      code = await readQrPhoto(photo.path);
    } finally {
      // It shows a key, so it must not stay on the phone.
      await File(photo.path).delete().catchError((_) => File(photo!.path));
    }
    if (mounted) await _useCode(code, expected: expected);
  }

  Future<void> _paste({FoundHost? expected}) async {
    final l10n = AppLocalizations.of(context);
    final text = TextEditingController();
    final raw = await showLiquidGlassSheet<String>(
      context: context,
      title: l10n.computersPaste,
      builder: (sheetContext) => [
        PocketMinimalField(
          label: l10n.computersLink,
          controller: text,
          autofocus: true,
          keyboardType: TextInputType.url,
          onSubmitted: (value) => Navigator.pop(sheetContext, value),
        ),
      ],
      footerBuilder: (sheetContext) => LiquidGlassPrimaryButton(
        label: l10n.computersPair,
        onPressed: () => Navigator.pop(sheetContext, text.text),
      ),
    );
    if (raw != null && raw.trim().isNotEmpty && mounted) {
      await _useCode(raw, expected: expected);
    }
  }

  Future<void> _toggleSearch() async {
    if (_search != null) return _endSearch();
    final l10n = AppLocalizations.of(context);
    final addresses = await ref.read(localNetworkAddressesProvider.future);
    if (!mounted) return;
    final own = addresses.where(
      (address) => PairedHostFinder.neighbours(address).isNotEmpty,
    );
    if (own.isEmpty) return _say(l10n.connectDeviceNoNetwork);
    final finder = ref.read(pairedHostFinderProvider)();
    final found = <FoundHost>[];
    setState(() {
      _finder = finder;
      _found = found;
      _progress = 0;
      _search = finder.find(
        own.first,
        onProgress: (value) {
          // 1500 steps; the bar needs a hundred.
          if (mounted && value - _progress >= 0.01) {
            setState(() => _progress = value);
          }
        },
      ).listen(
        (host) {
          setState(() => found.add(host));
          unawaited(_followMovedComputer(host));
        },
        onError: (Object error) => _say('$error'),
        onDone: _endSearch,
      );
    });
  }

  void _endSearch() {
    _finder?.cancel();
    unawaited(_search?.cancel());
    if (mounted) setState(() => _search = _finder = null);
  }

  RemoteProviderConfig? _pairedWith(FoundHost host) {
    final id = PairedComputersController.idFor(host.baseUrl, host.fingerprint);
    final paired = ref.read(pairedComputersProvider).value ?? const [];
    for (final config in paired) {
      if (config.id == id) return config;
    }
    return null;
  }

  /// Routers hand out new addresses. The certificate tells it is the same
  /// computer, so it does not have to be paired again.
  Future<void> _followMovedComputer(FoundHost host) async {
    final paired = _pairedWith(host);
    if (paired == null ||
        host.fingerprint == null ||
        paired.certificateSha256 != host.fingerprint ||
        paired.baseUrl == '${host.baseUrl}') {
      return;
    }
    await ref
        .read(pairedComputersControllerProvider)
        .save(paired.copyWith(baseUrl: '${host.baseUrl}'));
  }

  Future<void> _pairFound(FoundHost host) async {
    if (host.fingerprint == null) {
      await showPairComputerSheet(
        context,
        ref
            .read(pairedComputersControllerProvider)
            .candidate(baseUrl: host.baseUrl, name: host.name),
      );
      return;
    }
    // Its key is only in the code on its screen.
    final l10n = AppLocalizations.of(context);
    final scan = await PocketGlassPickerSheet.show<bool>(
      context: context,
      title: host.baseUrl.host,
      items: [
        PocketPickerItem(
          value: true,
          title: l10n.computersScan,
          icon: LucideIcons.scanQrCode,
        ),
        PocketPickerItem(
          value: false,
          title: l10n.computersPaste,
          icon: LucideIcons.clipboardPaste,
        ),
      ],
    );
    if (scan == null || !mounted) return;
    await (scan ? _scan(expected: host) : _paste(expected: host));
  }

  Future<void> _edit(RemoteProviderConfig config) async {
    final l10n = AppLocalizations.of(context);
    var edited = config;
    var remove = false;
    final name = TextEditingController(text: config.name);
    final installed = {
      for (final model in ref.read(modelManagerProvider).models.values)
        if (model.status == DownloadStatus.downloaded) model.id: model.name,
    };
    await showLiquidGlassSheet<void>(
      context: context,
      title: config.name,
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;
        final toggle = LiquidGlassToggleStyle.compact.copyWith(
          activeColor: colors.onSurface,
          thumbColor: colors.surface,
          glyphOnColor: colors.surface,
        );
        return [
          _ComputerModels(id: config.id),
          const SizedBox(height: 14),
          PocketMinimalField(
            label: l10n.computersName,
            controller: name,
            maxLines: 1,
          ),
          const SizedBox(height: 14),
          StatefulBuilder(
            builder: (context, setState) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PocketGlassSelectRow(
                  label: l10n.computersFallback,
                  value: installed[edited.fallbackModelId] ??
                      l10n.computersFallbackNone,
                  onTap: () async {
                    final picked = await PocketGlassPickerSheet.show<String>(
                      context: context,
                      title: l10n.computersFallback,
                      selectedValue: installed.containsKey(
                        edited.fallbackModelId,
                      )
                          ? edited.fallbackModelId
                          : '',
                      items: [
                        PocketPickerItem(
                          value: '',
                          title: l10n.computersFallbackNone,
                        ),
                        for (final MapEntry(:key, :value) in installed.entries)
                          PocketPickerItem(value: key, title: value),
                      ],
                    );
                    if (picked == null) return;
                    setState(
                      () => edited = edited.copyWith(
                        fallbackModelId: () => picked.isEmpty ? null : picked,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                LiquidGlassToggleListTile(
                  contentPadding: EdgeInsets.zero,
                  style: toggle,
                  title: Text(l10n.computersVision),
                  value: edited.supportsVision,
                  onChanged: (value) => setState(
                    () => edited = edited.copyWith(supportsVision: value),
                  ),
                ),
                LiquidGlassToggleListTile(
                  contentPadding: EdgeInsets.zero,
                  style: toggle,
                  title: Text(l10n.computersTools),
                  value: edited.supportsTools,
                  onChanged: (value) => setState(
                    () => edited = edited.copyWith(supportsTools: value),
                  ),
                ),
              ],
            ),
          ),
        ];
      },
      footerBuilder: (sheetContext) => LiquidGlassPrimaryButton(
        label: l10n.computersRemove,
        secondary: true,
        onPressed: () {
          remove = true;
          Navigator.pop(sheetContext);
        },
      ),
    );
    if (!mounted) return;
    final controller = ref.read(pairedComputersControllerProvider);
    if (remove) {
      final confirmed = await showAppConfirm(
        context: context,
        title: l10n.computersRemoveTitle(config.name),
        message: l10n.computersRemoveBody,
        confirmLabel: l10n.computersRemove,
        cancelLabel: l10n.cancel,
        destructive: true,
        icon: AppIcons.deleteOutlineRounded,
      );
      if (confirmed) await controller.remove(config.id);
      return;
    }
    final newName = PairedHostLink.cleanName(name.text);
    if (newName.isNotEmpty) edited = edited.copyWith(name: newName);
    final models = ref.read(computerStatusProvider(config.id)).value?.models;
    if (models != null && models.isNotEmpty) {
      edited = edited.copyWith(pairedModels: models);
    }
    if ('${edited.toJson()}' != '${config.toJson()}') {
      await controller.save(edited);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final computers = ref.watch(pairedComputersProvider).value ?? const [];
    final offline = NetworkPolicyService().isStrictOfflineMode;
    final found = _found;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.computersTitle,
        onBack: () => context.pop(),
        actions: [
          AppIconButton(
            icon: AppIcons.refresh,
            size: 19,
            tooltip:
                MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
            onPressed: () => ref.invalidate(computerStatusProvider),
          ),
        ],
      ),
      body: EdgeFade(
        top: topInset,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 36),
          children: [
            if (computers.isEmpty)
              M3EmptyState(
                icon: LucideIcons.monitor,
                title: l10n.computersEmpty,
                description: l10n.computersEmptyHint,
              ),
            for (final computer in computers)
              _HostRow(
                key: ValueKey(computer.id),
                name: computer.name,
                address: Uri.parse(computer.baseUrl).authority,
                trailing: _StatusText(id: computer.id),
                onTap: () => _edit(computer),
              ),
            const SizedBox(height: 8),
            PocketActionButton(
              label: l10n.computersScan,
              icon: LucideIcons.scanQrCode,
              onPressed: offline ? null : _scan,
            ),
            const SizedBox(height: 10),
            PocketActionButton(
              label: l10n.computersPaste,
              icon: LucideIcons.clipboardPaste,
              variant: PocketButtonVariant.secondary,
              onPressed: offline ? null : _paste,
            ),
            const SizedBox(height: 10),
            PocketActionButton(
              label: _search == null ? l10n.computersFind : l10n.computersStop,
              icon: _search == null ? LucideIcons.radar : LucideIcons.x,
              variant: PocketButtonVariant.secondary,
              onPressed: offline ? null : _toggleSearch,
            ),
            if (found != null) ...[
              const SizedBox(height: 18),
              M3SectionHeader(title: l10n.computersFound),
              if (_search != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: LinearProgressIndicator(
                    value: _progress,
                    color: Theme.of(context).colorScheme.onSurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                )
              else if (found.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(l10n.computersNoneFound),
                ),
              for (final host in found)
                _HostRow(
                  name: host.name,
                  address: host.baseUrl.authority,
                  trailing: Text(
                    _pairedWith(host) == null
                        ? l10n.computersPair
                        : l10n.computersPaired,
                  ),
                  onTap: () => _pairFound(host),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HostRow extends StatelessWidget {
  const _HostRow({
    super.key,
    required this.name,
    required this.address,
    required this.trailing,
    required this.onTap,
  });

  final String name;
  final String address;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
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
            leading: const LiquidGlassIconBadge(
              icon: LucideIcons.monitor,
              tone: GlassIconTone.neutral,
              size: 36,
            ),
            title: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(address, style: muted),
            trailing: DefaultTextStyle.merge(style: muted, child: trailing),
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

class _StatusText extends ConsumerWidget {
  const _StatusText({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(computerStatusProvider(id)).value;
    return switch (status?.state) {
      null => const SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ComputerState.connected => Text(l10n.computersConnected),
      ComputerState.unreachable => Text(l10n.computersUnreachable),
      ComputerState.blocked => Text(l10n.settingsStrictOfflineShort),
      ComputerState.refused => Text(
          l10n.computersPairAgain,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    };
  }
}

class _ComputerModels extends ConsumerWidget {
  const _ComputerModels({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(computerStatusProvider(id)).value;
    if (status == null || status.state != ComputerState.connected) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: _StatusText(id: id),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context)
              .computersModelCount(status.models.length),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        for (final model in status.models)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(model),
          ),
      ],
    );
  }
}
