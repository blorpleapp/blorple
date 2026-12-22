import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/device_model_fit_service.dart';

/// Compact monochrome pill showing an estimated pre-download fit verdict.
///
/// Always labels fit verdicts as estimates and shows "Unknown" whenever
/// model size or device RAM is unavailable.
class ModelFitBadge extends StatelessWidget {
  const ModelFitBadge({
    super.key,
    required this.fit,
    this.compact = true,
  });

  final PreDownloadFitResult fit;
  final bool compact;

  static String labelFor(AppLocalizations l10n, PreDownloadFitStatus status) =>
      switch (status) {
        PreDownloadFitStatus.fits => l10n.modelFitBadgeFits,
        PreDownloadFitStatus.tight => l10n.modelFitBadgeTight,
        PreDownloadFitStatus.tooLarge => l10n.modelFitBadgeTooLarge,
        PreDownloadFitStatus.unknown => l10n.modelFitBadgeUnknown,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final label = labelFor(l10n, fit.status);

    final (Color bg, Color fg, Color? border) = switch (fit.status) {
      PreDownloadFitStatus.fits => (
          colors.onSurface.withValues(alpha: 0.10),
          colors.onSurface,
          null,
        ),
      PreDownloadFitStatus.tight => (
          colors.onSurface.withValues(alpha: 0.06),
          colors.onSurfaceVariant,
          colors.outlineVariant.withValues(alpha: 0.45),
        ),
      PreDownloadFitStatus.tooLarge => (
          colors.error.withValues(alpha: 0.12),
          colors.error,
          null,
        ),
      PreDownloadFitStatus.unknown => (
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
          null,
        ),
    };

    return Tooltip(
      message: l10n.modelFitEstimateNote,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: border == null ? null : Border.all(color: border),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: compact ? 10 : 11,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Clear pre-download notice shown only on ABIs where the required on-device
/// runtime is missing (`armeabi-v7a` / `x86` with no runtime, or `x86_64`
/// without Cactus). Renders nothing on phones that work today.
class UnsupportedAbiBanner extends StatelessWidget {
  const UnsupportedAbiBanner({
    super.key,
    required this.support,
    required this.onOpenProviders,
    this.cactusOnly = false,
  });

  final DeviceAbiRuntimeSupport support;
  final VoidCallback onOpenProviders;
  final bool cactusOnly;

  @override
  Widget build(BuildContext context) {
    final blocked =
        cactusOnly ? !support.supportsCactus : !support.supportsAnyLocalRuntime;
    if (!blocked) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final title = cactusOnly && support.supportsLlamaCpp
        ? l10n.abiCactusUnsupportedTitle
        : l10n.abiUnsupportedTitle;
    final body = cactusOnly && support.supportsLlamaCpp
        ? l10n.abiCactusUnsupportedBody(support.primaryAbi)
        : l10n.abiUnsupportedBody(support.primaryAbi);

    return GlassPanel(
      radius: 22,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LiquidGlassIconBadge(
                  icon: LucideIcons.triangleAlert,
                  tone: GlassIconTone.destructive,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LiquidGlassPrimaryButton(
              label: l10n.abiOpenProvidersAction,
              icon: LucideIcons.cpu,
              height: 42,
              onPressed: onOpenProviders,
            ),
          ],
        ),
      ),
    );
  }
}
