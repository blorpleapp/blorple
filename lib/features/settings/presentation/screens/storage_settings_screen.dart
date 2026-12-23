import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../models/model_manifest.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../services/model_storage_service.dart';
import '../../../chat/presentation/providers/models_provider.dart';
import '../../../model_browser/providers/model_store_provider.dart';

/// Settings → Storage screen: installed models (size, quantisation, verified
/// state), free space, leftover partial downloads, confirmation-protected
/// deletion, and off-UI-isolate SHA-256 verification.
class StorageSettingsScreen extends ConsumerStatefulWidget {
  const StorageSettingsScreen({super.key});

  @override
  ConsumerState<StorageSettingsScreen> createState() =>
      _StorageSettingsScreenState();
}

class _StorageSettingsScreenState extends ConsumerState<StorageSettingsScreen> {
  StorageOverview? _overview;
  bool _loading = true;
  String? _error;
  final Set<String> _verifyingIds = <String>{};
  final Map<String, ModelVerifiedState> _sessionVerified =
      <String, ModelVerifiedState>{};

  @override
  void initState() {
    super.initState();
    Future.microtask(_refresh);
  }

  Future<void> _refresh() async {
    if (mounted) {
      setState(() {
        _loading = _overview == null;
        _error = null;
      });
    }
    try {
      final storage = ref.read(modelStorageServiceProvider);
      final managerState = ref.read(modelManagerProvider);
      final manifests = <String, ModelManifest>{
        for (final entry in managerState.models.entries)
          if (entry.value.manifest != null) entry.key: entry.value.manifest!,
      };
      final tasks = ref.read(backgroundTaskServiceProvider).snapshot;
      final activePaths =
          ref.read(modelDownloadServiceProvider).activePartialPaths;
      final overview = await storage.inspectStorage(
        manifests: manifests,
        tasks: tasks,
        activePartialPaths: activePaths,
        activeLoadedModelId: managerState.activeLoadedId,
        sessionVerificationOverrides: _sessionVerified,
      );
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  static String formatBytes(int bytes) {
    if (bytes < 0) return '0 B';
    const kib = 1024;
    const mib = 1024 * 1024;
    const gib = 1024 * 1024 * 1024;
    if (bytes >= gib) {
      return '${(bytes / gib).toStringAsFixed(2)} GB';
    }
    if (bytes >= mib) {
      return '${(bytes / mib).toStringAsFixed(1)} MB';
    }
    if (bytes >= kib) {
      return '${(bytes / kib).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  Future<void> _verifyModel(StoredModelItem item) async {
    if (_verifyingIds.contains(item.id)) return;
    HapticFeedback.selectionClick();
    setState(() => _verifyingIds.add(item.id));
    try {
      final result =
          await ref.read(modelStorageServiceProvider).verifyModelFile(item);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final colors = Theme.of(context).colorScheme;
      switch (result.status) {
        case ModelFileVerificationStatus.verified:
          _sessionVerified[item.id] = ModelVerifiedState.verified;
          _updateItemVerification(item.id, ModelVerifiedState.verified);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.storageVerifyPassed),
              behavior: SnackBarBehavior.floating,
            ),
          );
        case ModelFileVerificationStatus.mismatch:
          _sessionVerified[item.id] = ModelVerifiedState.mismatch;
          _updateItemVerification(item.id, ModelVerifiedState.mismatch);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.storageVerifyFailed),
              backgroundColor: colors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        case ModelFileVerificationStatus.noHashKnown:
          _sessionVerified[item.id] = ModelVerifiedState.noHashKnown;
          _updateItemVerification(item.id, ModelVerifiedState.noHashKnown);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.storageVerifyNoHash),
              behavior: SnackBarBehavior.floating,
            ),
          );
        case ModelFileVerificationStatus.error:
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.storageVerifyError(result.errorMessage ?? ''),
              ),
              backgroundColor: colors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _verifyingIds.remove(item.id));
      }
    }
  }

  void _updateItemVerification(String id, ModelVerifiedState next) {
    final current = _overview;
    if (current == null) return;
    setState(() {
      _overview = StorageOverview(
        models: [
          for (final model in current.models)
            model.id == id ? model.copyWith(verifiedState: next) : model,
        ],
        leftoverPartials: current.leftoverPartials,
        freeSpaceBytes: current.freeSpaceBytes,
      );
    });
  }

  Future<void> _deleteModel(StoredModelItem item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppConfirm(
      context: context,
      title: l10n.storageDeleteModelTitle(item.name),
      message: l10n.storageDeleteModelBody(formatBytes(item.sizeBytes)),
      confirmLabel: l10n.storageDeleteAction,
      cancelLabel: l10n.cancel,
      destructive: true,
      icon: AppIcons.deleteOutlineRounded,
    );
    if (!confirmed || !mounted) return;

    final manager = ref.read(modelManagerProvider.notifier);
    if (ref.read(modelManagerProvider).models.containsKey(item.id)) {
      await manager.purgeModel(item.id);
    } else {
      await ref
          .read(modelStorageServiceProvider)
          .deleteRegisteredModel(item.localPath);
      await manager.scanLocalModels();
    }
    _sessionVerified.remove(item.id);
    ref.invalidate(installedStoreModelIdsProvider);
    ref.invalidate(unifiedModelsProvider);
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.storageDeletedMessage(item.name)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _deleteLeftover(LeftoverPartialItem item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppConfirm(
      context: context,
      title: l10n.storageDeleteLeftoverTitle,
      message: l10n.storageDeleteLeftoverBody(
        item.filename,
        formatBytes(item.sizeBytes),
      ),
      confirmLabel: l10n.storageDeleteAction,
      cancelLabel: l10n.cancel,
      destructive: true,
      icon: AppIcons.deleteOutlineRounded,
    );
    if (!confirmed || !mounted) return;

    await ref
        .read(modelStorageServiceProvider)
        .deleteLeftoverPartial(item.path);
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.storageDeletedMessage(item.filename)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _deleteAllLeftovers(List<LeftoverPartialItem> items) async {
    final l10n = AppLocalizations.of(context);
    final totalBytes = items.fold<int>(0, (sum, item) => sum + item.sizeBytes);
    final confirmed = await showAppConfirm(
      context: context,
      title: l10n.storageDeleteAllLeftoversTitle,
      message: l10n.storageDeleteAllLeftoversBody(
        items.length,
        formatBytes(totalBytes),
      ),
      confirmLabel: l10n.storageDeleteAction,
      cancelLabel: l10n.cancel,
      destructive: true,
      icon: AppIcons.deleteOutlineRounded,
    );
    if (!confirmed || !mounted) return;

    final storage = ref.read(modelStorageServiceProvider);
    for (final item in items) {
      await storage.deleteLeftoverPartial(item.path);
    }
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.storageTitle,
        onBack: () {
          final router = GoRouter.maybeOf(context);
          if (router != null && router.canPop()) {
            router.pop();
          } else {
            Navigator.of(context).maybePop();
          }
        },
        actions: [
          AppIconButton(
            icon: AppIcons.refresh,
            size: 19,
            tooltip: l10n.storageTitle,
            onPressed: _refresh,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: EdgeFade(
          top: topInset,
          child: RefreshIndicator(
            onRefresh: _refresh,
            edgeOffset: topInset,
            child: _buildBody(context, topInset, theme, colors, l10n),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    double topInset,
    ThemeData theme,
    ColorScheme colors,
    AppLocalizations l10n,
  ) {
    if (_loading) {
      return Padding(
        padding: EdgeInsets.only(top: topInset),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, topInset + 24, 16, 36),
        children: [
          M3EmptyState(
            icon: LucideIcons.triangleAlert,
            title: _error!,
          ),
        ],
      );
    }

    final overview = _overview ??
        const StorageOverview(
          models: [],
          leftoverPartials: [],
          freeSpaceBytes: null,
        );

    final freeSpaceText = overview.freeSpaceBytes != null
        ? formatBytes(overview.freeSpaceBytes!)
        : l10n.storageFreeSpaceUnknown;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 36),
      children: [
        // Compact summary card: Free space + Models used
        GlassPanel(
          radius: 22,
          shadow: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryMetric(
                    icon: LucideIcons.hardDrive,
                    label: l10n.storageFreeSpace,
                    value: freeSpaceText,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryMetric(
                    icon: LucideIcons.database,
                    label: l10n.storageModelsUsed,
                    value: formatBytes(overview.totalModelBytes),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (overview.leftoverPartials.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: M3SectionHeader(title: l10n.storageLeftoversSection),
              ),
              if (overview.leftoverPartials.length > 1)
                PocketActionButton(
                  label: l10n.storageDeleteAllLeftovers,
                  variant: PocketButtonVariant.secondary,
                  height: 34,
                  onPressed: () =>
                      _deleteAllLeftovers(overview.leftoverPartials),
                ),
            ],
          ),
          for (final leftover in overview.leftoverPartials)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassPanel(
                radius: 22,
                shadow: false,
                child: Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    leading: const LiquidGlassIconBadge(
                      icon: LucideIcons.triangleAlert,
                      tone: GlassIconTone.neutral,
                      size: 36,
                    ),
                    title: Text(
                      leftover.filename,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      formatBytes(leftover.sizeBytes),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    trailing: AppIconButton(
                      icon: AppIcons.deleteOutlineRounded,
                      color: colors.error,
                      size: 19,
                      tooltip: l10n.storageDeleteAction,
                      onPressed: () => _deleteLeftover(leftover),
                    ),
                  ),
                ),
              ),
            ),
        ],

        const SizedBox(height: 18),
        M3SectionHeader(title: l10n.storageInstalledSection),
        if (overview.models.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: M3EmptyState(
              icon: LucideIcons.packageOpen,
              title: l10n.storageNoModels,
            ),
          )
        else
          for (final model in overview.models)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StoredModelCard(
                model: model,
                verifying: _verifyingIds.contains(model.id),
                onVerify: () => _verifyModel(model),
                onDelete: () => _deleteModel(model),
              ),
            ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        LiquidGlassIconBadge(
          icon: icon,
          tone: GlassIconTone.neutral,
          size: 36,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StoredModelCard extends StatelessWidget {
  const _StoredModelCard({
    required this.model,
    required this.verifying,
    required this.onVerify,
    required this.onDelete,
  });

  final StoredModelItem model;
  final bool verifying;
  final VoidCallback onVerify;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final quant = model.quantization ?? l10n.storageQuantUnknown;
    final retired = model.format == StoredModelItem.retiredFormat;

    final (String verifiedLabel, Color badgeBg, Color badgeFg) =
        switch (model.verifiedState) {
      ModelVerifiedState.verified => (
          l10n.storageVerified,
          colors.onSurface.withValues(alpha: 0.10),
          colors.onSurface,
        ),
      ModelVerifiedState.hashAvailable => (
          l10n.storageHashAvailable,
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
        ),
      ModelVerifiedState.noHashKnown => (
          l10n.storageNoHashKnown,
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
        ),
      ModelVerifiedState.mismatch => (
          l10n.storageChecksumMismatch,
          colors.error.withValues(alpha: 0.14),
          colors.error,
        ),
    };

    return GlassPanel(
      radius: 22,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const LiquidGlassIconBadge(
                  icon: LucideIcons.cpu,
                  tone: GlassIconTone.neutral,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        retired
                            ? '${_StorageSettingsScreenState.formatBytes(model.sizeBytes)} · ${l10n.modelRetiredFormat}'
                            : '${_StorageSettingsScreenState.formatBytes(model.sizeBytes)} · $quant · ${model.format}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!retired) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      verifiedLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeFg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: retired
                      ? Text(l10n.modelRetiredBody,
                          style: theme.textTheme.bodySmall)
                      : LiquidGlassPrimaryButton(
                          height: 38,
                          secondary: true,
                          label: verifying
                              ? l10n.storageVerifying
                              : l10n.storageVerifyFile,
                          icon: LucideIcons.shieldCheck,
                          onPressed: verifying ? null : onVerify,
                        ),
                ),
                const SizedBox(width: 8),
                AppIconButton(
                  icon: AppIcons.deleteOutlineRounded,
                  color: colors.error,
                  size: 19,
                  tooltip: l10n.storageDeleteAction,
                  onPressed: verifying ? null : onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
