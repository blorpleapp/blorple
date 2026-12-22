import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/device_model_fit_service.dart';
import '../../../settings/presentation/screens/providers_settings_screen.dart';

/// Stops a model download or import on a phone that cannot run it.
///
/// Returns true when [runtime] exists for this phone's processor (or the
/// processor is unknown). Otherwise explains why and offers Providers.
Future<bool> guardAbiSupport(
  BuildContext context,
  WidgetRef ref,
  LocalModelRuntimeKind runtime,
) async {
  final DeviceAbiRuntimeSupport support;
  try {
    final profile =
        await ref.read(deviceSpecServiceProvider).getHardwareProfile();
    support = const DeviceModelFitService().abiRuntimeSupport(profile);
  } catch (_) {
    return true;
  }
  if (support.supportsRuntime(runtime)) return true;
  if (!context.mounted) return false;
  final l10n = AppLocalizations.of(context);
  final cactusOnly =
      runtime == LocalModelRuntimeKind.cactus && support.supportsLlamaCpp;
  await showGlassDialog<void>(
    context: context,
    builder: (dialogContext) => GlassDialog.alert(
      title: Text(
        cactusOnly ? l10n.abiCactusUnsupportedTitle : l10n.abiUnsupportedTitle,
      ),
      content: Text(
        cactusOnly
            ? l10n.abiCactusUnsupportedBody(support.primaryAbi)
            : l10n.abiUnsupportedBody(support.primaryAbi),
      ),
      actions: [
        PocketActionButton(
          label: l10n.cancel,
          variant: PocketButtonVariant.secondary,
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        PocketActionButton(
          label: l10n.abiOpenProvidersAction,
          onPressed: () {
            Navigator.of(dialogContext).pop();
            if (!context.mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProvidersSettingsScreen(),
              ),
            );
          },
        ),
      ],
    ),
  );
  return false;
}
