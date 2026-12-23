import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/tiny_tool_router_service.dart';

/// Liquid Glass section inside Connectors letting the user assign a dedicated
/// tiny function-calling model (e.g. FunctionGemma 270M GGUF / `.litertlm`) for
/// fast, deterministic first-pass tool routing.
class TinyToolRouterSection extends ConsumerStatefulWidget {
  const TinyToolRouterSection({super.key, required this.onChanged});

  final VoidCallback onChanged;

  @override
  ConsumerState<TinyToolRouterSection> createState() =>
      _TinyToolRouterSectionState();
}

class _TinyToolRouterSectionState extends ConsumerState<TinyToolRouterSection> {
  Future<void> _openPicker() async {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.selectionClick();
    final routerService = ref.read(tinyToolRouterServiceProvider);
    final current = routerService.configuredModelId;

    var installedIds = <String>[];
    try {
      final localModels = await ref
          .read(inferenceServiceFactoryProvider)
          .llamaCpp()
          .listModels();
      installedIds = localModels.map((m) => m.id).toList()..sort();
    } catch (_) {
      installedIds = const [];
    }
    if (!mounted) return;

    final chosen = await showGlassSheet<String?>(
      context: context,
      builder: (sheetCtx) => LiquidGlassSheetBody(
        title: l10n.settingsTinyRouterSheetTitle,
        children: [
          LiquidGlassSheetTile(
            title: l10n.settingsTinyRouterUseActive,
            icon: LucideIcons.sparkles,
            selected: current == null || current.isEmpty,
            onTap: () => Navigator.of(sheetCtx).pop(''),
          ),
          if (installedIds.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text(
                l10n.settingsTinyRouterNoModels,
                style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(sheetCtx).colorScheme.onSurfaceVariant,
                    ),
              ),
            )
          else
            for (final id in installedIds)
              LiquidGlassSheetTile(
                title: id,
                subtitle: id.toLowerCase().contains('function') ||
                        id.toLowerCase().contains('270m') ||
                        id.toLowerCase().contains('360m')
                    ? l10n.settingsTinyRouterRecommended
                    : null,
                icon: LucideIcons.cpu,
                selected: current == id,
                onTap: () => Navigator.of(sheetCtx).pop(id),
              ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    await routerService.setConfiguredModelId(chosen.isEmpty ? null : chosen);
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final storage = ref.watch(storageServiceProvider);
    final router = TinyToolRouterService(storage: storage);
    final configured = router.configuredModelId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        M3SectionHeader(
          title: l10n.settingsTinyRouterSectionTitle,
          icon: LucideIcons.route,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        ),
        AppGroup(
          children: [
            ListTile(
              leading: const LiquidGlassIconBadge(
                icon: LucideIcons.zap,
                size: 36,
              ),
              title: Text(
                configured ?? l10n.settingsTinyRouterUseActive,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(LucideIcons.chevronRight, size: 18),
              onTap: _openPicker,
            ),
          ],
        ),
      ],
    );
  }
}
