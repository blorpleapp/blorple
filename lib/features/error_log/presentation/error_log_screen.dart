import '../../../core/design_system/pocket_design_system.dart';
import '../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/error_entry.dart';

String _severityLabel(AppLocalizations l10n, ErrorSeverity severity) =>
    switch (severity) {
      ErrorSeverity.info => l10n.errorLogInfo,
      ErrorSeverity.warning => l10n.errorLogWarning,
      ErrorSeverity.error => l10n.errorLogError,
      ErrorSeverity.critical => l10n.errorLogCritical,
    };

String _categoryLabel(AppLocalizations l10n, ErrorCategory category) =>
    {
      ErrorCategory.connection: l10n.errorLogConnection,
      ErrorCategory.modelLoading: l10n.errorLogModelLoading,
      ErrorCategory.inference: l10n.errorLogInference,
      ErrorCategory.storage: l10n.errorLogStorage,
      ErrorCategory.network: l10n.errorLogNetwork,
      ErrorCategory.permission: l10n.errorLogPermission,
    }[category] ??
    l10n.setupUnknown;

class ErrorLogScreen extends ConsumerStatefulWidget {
  const ErrorLogScreen({super.key});

  @override
  ConsumerState<ErrorLogScreen> createState() => _ErrorLogScreenState();
}

class _ErrorLogScreenState extends ConsumerState<ErrorLogScreen> {
  ErrorSeverity? _severityFilter;
  ErrorCategory? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final errorLog = ref.watch(errorLogServiceProvider);
    final listenable = errorLog.listenable;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.errorLogTitle,
        actions: [
          AppIconButton(
            icon: AppIcons.iosShareRounded,
            tooltip: l10n.errorLogExport,
            onPressed: _exportLog,
          ),
          AppIconButton(
            icon: AppIcons.deleteOutlineRounded,
            tooltip: l10n.errorLogClearTooltip,
            onPressed: _confirmClear,
          ),
        ],
      ),
      body: AppBarFade(
          child: listenable == null
              ? const _ErrorLogList()
              : ValueListenableBuilder(
                  valueListenable: listenable,
                  builder: (context, _, __) => _ErrorLogList(
                    severityFilter: _severityFilter,
                    categoryFilter: _categoryFilter,
                    onSeverityChanged: (value) {
                      setState(() => _severityFilter = value);
                    },
                    onCategoryChanged: (value) {
                      setState(() => _categoryFilter = value);
                    },
                  ),
                )),
    );
  }

  Future<void> _exportLog() async {
    try {
      final file = await ref.read(errorLogServiceProvider).exportLogFile();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/plain')],
          subject: 'Blorple Error Log',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> _confirmClear() async {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.lightImpact();
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (context) => GlassDialog.alert(
        icon: AppIcon(
          AppIcons.deleteOutlineRounded,
          color: Theme.of(context).colorScheme.error,
        ),
        title: Text(l10n.errorLogClearTitle),
        content: Text(l10n.errorLogClearDescription),
        actions: [
          PocketActionButton(
            label: l10n.cancel,
            variant: PocketButtonVariant.secondary,
            onPressed: () => Navigator.pop(context, false),
          ),
          PocketActionButton(
            label: l10n.errorLogClear,
            variant: PocketButtonVariant.danger,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(errorLogServiceProvider).clearEntries();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.errorLogCleared)));
    }
  }
}

class _ErrorLogList extends ConsumerWidget {
  final ErrorSeverity? severityFilter;
  final ErrorCategory? categoryFilter;
  final ValueChanged<ErrorSeverity?>? onSeverityChanged;
  final ValueChanged<ErrorCategory?>? onCategoryChanged;

  const _ErrorLogList({
    this.severityFilter,
    this.categoryFilter,
    this.onSeverityChanged,
    this.onCategoryChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return FutureBuilder<List<ErrorEntry>>(
      future: ref
          .read(errorLogServiceProvider)
          .getEntries(severity: severityFilter, category: categoryFilter),
      builder: (context, snapshot) {
        final entries = snapshot.data ?? [];
        final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

        return ListView(
          padding: EdgeInsets.fromLTRB(16, topInset + 16, 16, 16),
          children: [
            Row(
              children: [
                Expanded(
                  child: PocketGlassSelectRow(
                    label: l10n.errorLogSeverity,
                    value: severityFilter == null
                        ? l10n.errorLogAllSeverities
                        : _severityLabel(l10n, severityFilter!),
                    onTap: () => _showSeverityMenu(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PocketGlassSelectRow(
                    label: l10n.errorLogCategory,
                    value: categoryFilter == null
                        ? l10n.errorLogAllCategories
                        : _categoryLabel(l10n, categoryFilter!),
                    onTap: () => _showCategoryMenu(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (snapshot.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator()
            else if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 96),
                child: Column(
                  children: [
                    AppIcon(
                      AppIcons.checkCircleOutlineRounded,
                      size: 56,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 16),
                    Text(l10n.errorLogEmpty, style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      l10n.errorLogEmptyHint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...entries.map((entry) => _ErrorEntryTile(entry: entry)),
          ],
        );
      },
    );
  }

  Future<void> _showSeverityMenu(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    const allSentinel = '__all__';
    final picked = await PocketGlassPickerSheet.show<String>(
      context: context,
      title: l10n.errorLogSeverity,
      selectedValue: severityFilter?.name ?? allSentinel,
      items: [
        PocketPickerItem<String>(
          value: allSentinel,
          title: l10n.errorLogAll,
          icon: AppIcons.filterList.material,
          iconTone: GlassIconTone.neutral,
        ),
        for (final value in ErrorSeverity.values)
          PocketPickerItem<String>(
            value: value.name,
            title: _severityLabel(l10n, value),
            icon: AppIcons.errorOutlineRounded.material,
            iconTone: GlassIconTone.neutral,
          ),
      ],
    );
    if (picked == null) return;
    if (picked == allSentinel) {
      onSeverityChanged?.call(null);
    } else {
      ErrorSeverity? match;
      for (final v in ErrorSeverity.values) {
        if (v.name == picked) {
          match = v;
          break;
        }
      }
      onSeverityChanged?.call(match);
    }
  }

  Future<void> _showCategoryMenu(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    const allSentinel = '__all__';
    final picked = await PocketGlassPickerSheet.show<String>(
      context: context,
      title: l10n.errorLogCategory,
      selectedValue: categoryFilter?.name ?? allSentinel,
      items: [
        PocketPickerItem<String>(
          value: allSentinel,
          title: l10n.errorLogAll,
          icon: AppIcons.filterList.material,
          iconTone: GlassIconTone.neutral,
        ),
        for (final value in ErrorCategory.values)
          PocketPickerItem<String>(
            value: value.name,
            title: _categoryLabel(l10n, value),
            icon: AppIcons.labelOutline.material,
            iconTone: GlassIconTone.neutral,
          ),
      ],
    );
    if (picked == null) return;
    if (picked == allSentinel) {
      onCategoryChanged?.call(null);
    } else {
      ErrorCategory? match;
      for (final v in ErrorCategory.values) {
        if (v.name == picked) {
          match = v;
          break;
        }
      }
      onCategoryChanged?.call(match);
    }
  }
}

class _ErrorEntryTile extends StatelessWidget {
  final ErrorEntry entry;

  const _ErrorEntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = _severityColor(theme.colorScheme, entry.severity);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassPanel(
        radius: 22,
        density: GlassDensity.regular,
        shadow: false,
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            leading: Icon(_severityIcon(entry.severity), color: color),
            title: Text(
              entry.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${entry.timestamp.toLocal()} - ${_categoryLabel(l10n, entry.category)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const AppIcon(AppIcons.chevronRightRounded),
            onTap: () => _showDetails(context),
          ),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        icon: Icon(
          _severityIcon(entry.severity),
          color: _severityColor(theme.colorScheme, entry.severity),
        ),
        title: Text(entry.message),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DetailRow(
                  label: l10n.errorLogSeverity,
                  value: _severityLabel(l10n, entry.severity)),
              _DetailRow(
                  label: l10n.errorLogCategory,
                  value: _categoryLabel(l10n, entry.category)),
              _DetailRow(
                label: l10n.errorLogTime,
                value: entry.timestamp.toLocal().toString(),
              ),
              if (entry.details?.isNotEmpty ?? false)
                _DetailRow(label: l10n.errorLogDetails, value: entry.details!),
              if (entry.suggestedFix?.isNotEmpty ?? false)
                _DetailRow(
                    label: l10n.errorLogSuggestedFix,
                    value: entry.suggestedFix!),
              if (entry.stackTrace?.isNotEmpty ?? false)
                _DetailRow(
                    label: l10n.errorLogStackTrace, value: entry.stackTrace!),
            ],
          ),
        ),
        actions: [
          PocketActionButton(
            label: l10n.errorLogClose,
            variant: PocketButtonVariant.secondary,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Color _severityColor(ColorScheme colorScheme, ErrorSeverity severity) {
    return switch (severity) {
      ErrorSeverity.info => colorScheme.onSurfaceVariant,
      ErrorSeverity.warning => colorScheme.tertiary,
      ErrorSeverity.error => colorScheme.error,
      ErrorSeverity.critical => colorScheme.error,
    };
  }

  IconData _severityIcon(ErrorSeverity severity) {
    return switch (severity) {
      ErrorSeverity.info => Icons.info_outline_rounded,
      ErrorSeverity.warning => Icons.warning_amber_rounded,
      ErrorSeverity.error => Icons.error_outline_rounded,
      ErrorSeverity.critical => Icons.report_gmailerrorred_rounded,
    };
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(value, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
