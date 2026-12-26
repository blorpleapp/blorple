import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/remote_provider_registry.dart';
import '../providers/paired_computers_provider.dart';

/// Shows who [candidate] is and whether the connection is encrypted. Nothing
/// is saved until the person taps Pair.
Future<void> showPairComputerSheet(
  BuildContext context,
  RemoteProviderConfig candidate,
) =>
    showLiquidGlassSheet<void>(
      context: context,
      title: candidate.name,
      builder: (_) => [PairComputerContent(candidate: candidate)],
    );

class PairComputerContent extends ConsumerStatefulWidget {
  const PairComputerContent({super.key, required this.candidate});

  final RemoteProviderConfig candidate;

  @override
  ConsumerState<PairComputerContent> createState() =>
      _PairComputerContentState();
}

class _PairComputerContentState extends ConsumerState<PairComputerContent> {
  late RemoteProviderConfig _candidate = widget.candidate;
  final _key = TextEditingController();
  ComputerStatus? _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_ask());
  }

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    setState(() => _status = null);
    final status =
        await askComputer(ref.read(pairedHostServiceProvider)(_candidate));
    if (mounted) setState(() => _status = status);
  }

  void _useKey() {
    _candidate = ref.read(pairedComputersControllerProvider).candidate(
          baseUrl: Uri.parse(_candidate.baseUrl),
          name: _candidate.name,
          key: _key.text.trim(),
          fingerprint: _candidate.certificateSha256,
        );
    unawaited(_ask());
  }

  Future<void> _pair() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(pairedComputersControllerProvider)
          .pair(_candidate, _status!.models);
      unawaited(HapticFeedback.mediumImpact());
      if (mounted) Navigator.pop(context);
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message ?? error.code)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final status = _status;
    final fingerprint = _candidate.certificateSha256;
    // A server found by searching may want a key that no code gave us.
    final asksKey =
        status?.state == ComputerState.refused && fingerprint == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Uri.parse(_candidate.baseUrl).authority,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 6),
        Text(
          fingerprint == null
              ? l10n.computersNotEncrypted
              : l10n.computersEncrypted(fingerprint.substring(0, 16)),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 6),
        if (status == null)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          Text(
            switch (status.state) {
              ComputerState.connected =>
                l10n.computersModelCount(status.models.length),
              ComputerState.unreachable => l10n.computersUnreachable,
              ComputerState.blocked => l10n.settingsStrictOfflineShort,
              ComputerState.refused =>
                asksKey ? l10n.connectDeviceKey : l10n.computersRefused,
            },
            style: theme.textTheme.bodyMedium,
          ),
        if (asksKey) ...[
          const SizedBox(height: 12),
          PocketMinimalField(
            label: l10n.connectDeviceKey,
            controller: _key,
            secretLabels: (show: l10n.showPassword, hide: l10n.hidePassword),
            maxLines: 1,
            onSubmitted: (_) => _useKey(),
          ),
        ],
        const SizedBox(height: 18),
        if (asksKey)
          LiquidGlassPrimaryButton(
            label: l10n.computersConnect,
            onPressed: _useKey,
          )
        else if (status?.state == ComputerState.unreachable)
          LiquidGlassPrimaryButton(
            label: l10n.computersRetry,
            onPressed: _ask,
          )
        else
          LiquidGlassPrimaryButton(
            label: l10n.computersPair,
            onPressed: status?.state == ComputerState.connected &&
                    status!.models.isNotEmpty &&
                    !_saving
                ? _pair
                : null,
          ),
      ],
    );
  }
}
