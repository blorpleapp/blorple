import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/chat_diagnostics.dart';
import '../../../../services/device_spec_service.dart';

class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({
    super.key,
    this.onShare,
  });

  final Future<void> Function(String markdown)? onShare;

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  List<ChatDiagnosticEntry> _entries = const [];
  ValueListenable<dynamic>? _settingsListenable;

  @override
  void initState() {
    super.initState();
    _reload();
    _attachListener();
  }

  void _attachListener() {
    try {
      final listenable = ref.read(storageServiceProvider).settingsBoxListenable;
      listenable.addListener(_onStorageChanged);
      _settingsListenable = listenable;
    } catch (_) {
      // Test fakes without a Hive box update via explicit actions.
    }
  }

  void _onStorageChanged() {
    if (!mounted) return;
    _reload();
  }

  @override
  void dispose() {
    _settingsListenable?.removeListener(_onStorageChanged);
    super.dispose();
  }

  void _reload() {
    final entries = ref.read(chatDiagnosticsStoreProvider).load();
    if (mounted) {
      setState(() => _entries = entries);
    } else {
      _entries = entries;
    }
  }

  Future<String> _buildReport() async {
    DeviceHardwareProfile? profile;
    try {
      profile = await ref.read(deviceSpecServiceProvider).getHardwareProfile();
    } catch (_) {
      profile = null;
    }
    String? appVersion;
    try {
      appVersion = (await PackageInfo.fromPlatform()).version;
    } catch (_) {
      appVersion = null;
    }
    return ChatDiagnosticsReport.toMarkdown(
      _entries,
      device: profile,
      appVersion: appVersion,
    );
  }

  Future<void> _copyReport() async {
    if (_entries.isEmpty) return;
    HapticFeedback.selectionClick();
    final markdown = await _buildReport();
    await Clipboard.setData(ClipboardData(text: markdown));
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.diagnosticsCopied),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _shareReport() async {
    if (_entries.isEmpty) return;
    HapticFeedback.selectionClick();
    final markdown = await _buildReport();
    if (widget.onShare != null) {
      await widget.onShare!(markdown);
      return;
    }
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    await SharePlus.instance.share(
      ShareParams(
        text: markdown,
        subject: l10n.diagnosticsShareSubject,
      ),
    );
  }

  Future<void> _confirmClear() async {
    if (_entries.isEmpty) return;
    HapticFeedback.lightImpact();
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: l10n.diagnosticsClearTitle,
      message: l10n.diagnosticsClearBody,
      confirmLabel: l10n.diagnosticsClearAction,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(chatDiagnosticsStoreProvider).clear();
    if (!mounted) return;
    _reload();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.diagnosticsCleared),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasEntries = _entries.isNotEmpty;

    return AppPage(
      title: l10n.diagnosticsTitle,
      centerTitle: false,
      actions: [
        AppIconButton(
          icon: AppIcons.copyRounded,
          size: 19,
          tooltip: l10n.diagnosticsCopyTooltip,
          onPressed: hasEntries ? _copyReport : null,
        ),
        AppIconButton(
          icon: AppIcons.iosShareRounded,
          size: 19,
          tooltip: l10n.diagnosticsShareTooltip,
          onPressed: hasEntries ? _shareReport : null,
        ),
        AppIconButton(
          icon: AppIcons.deleteOutlineRounded,
          size: 19,
          tooltip: l10n.diagnosticsClearTooltip,
          onPressed: hasEntries ? _confirmClear : null,
        ),
      ],
      body: hasEntries
          ? EdgeFade(
              top: 12,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: _entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) =>
                    _DiagnosticEntryCard(entry: _entries[index]),
              ),
            )
          : M3EmptyState(
              icon: Icons.assignment_outlined,
              title: l10n.diagnosticsEmpty,
            ),
    );
  }
}

class _DiagnosticEntryCard extends StatelessWidget {
  const _DiagnosticEntryCard({required this.entry});

  final ChatDiagnosticEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final isAlert = entry.outcome == ChatDiagnosticOutcome.error ||
        entry.outcome == ChatDiagnosticOutcome.thermalStop;

    final modelHeader = entry.quantization == null
        ? entry.modelName
        : '${entry.modelName} · ${entry.quantization}';
    final metaParts = <String>[
      _formatUtc(entry.timestampUtc),
      entry.backend,
      if (entry.contextWindowTokens != null)
        l10n.diagnosticsContextWindow(entry.contextWindowTokens!),
    ];
    final prefix = entry.tokenCountsEstimated ? '~' : '';
    final facts = <String>[
      if (entry.timeToFirstTokenMs != null)
        l10n.diagnosticsTtft(entry.timeToFirstTokenMs!),
      if (entry.tokensPerSecond != null)
        l10n.diagnosticsTokensPerSecond(
          entry.tokensPerSecond!.toStringAsFixed(1),
        ),
      l10n.diagnosticsDurationSeconds(
        (entry.totalTimeMs / 1000.0).toStringAsFixed(2),
      ),
      l10n.diagnosticsTokensInOut(
        '$prefix${entry.promptTokens}',
        '$prefix${entry.completionTokens}',
      ),
      l10n.diagnosticsMessages(entry.historyMessageCount),
      if (entry.turnsCompactedOrDropped > 0 ||
          entry.compactionDurationMs != null)
        _formatCompactionBadge(entry, l10n),
      if (entry.toolsRan) l10n.diagnosticsTools(entry.toolCallsCount),
      if (entry.chatTemplate != null)
        l10n.diagnosticsTemplate(entry.chatTemplate!),
      if (entry.thermalState != null)
        l10n.diagnosticsThermal(entry.thermalState!),
    ];

    return GlassPanel(
      radius: 20,
      density: GlassDensity.regular,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LiquidGlassIconBadge(
                  icon: _outcomeIcon(entry.outcome),
                  tone: isAlert
                      ? GlassIconTone.destructive
                      : GlassIconTone.neutral,
                  size: 36,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        modelHeader,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        metaParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _FlatPill(
                  label: _outcomeLabel(entry.outcome, l10n),
                  destructive: isAlert,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final fact in facts) _FlatPill(label: fact),
                for (final (i, step) in entry.toolSteps.indexed)
                  _FlatPill(label: '${i + 1}. $step'),
                if (entry.outcome == ChatDiagnosticOutcome.error &&
                    entry.errorType != null)
                  _FlatPill(label: entry.errorType!, destructive: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _outcomeLabel(
    ChatDiagnosticOutcome outcome,
    AppLocalizations l10n,
  ) =>
      switch (outcome) {
        ChatDiagnosticOutcome.completed => l10n.diagnosticsOutcomeCompleted,
        ChatDiagnosticOutcome.cancelled => l10n.diagnosticsOutcomeCancelled,
        ChatDiagnosticOutcome.thermalStop => l10n.diagnosticsOutcomeThermalStop,
        ChatDiagnosticOutcome.budgetStop => l10n.diagnosticsOutcomeBudgetStop,
        ChatDiagnosticOutcome.error => l10n.diagnosticsOutcomeError,
      };

  static IconData _outcomeIcon(ChatDiagnosticOutcome outcome) =>
      switch (outcome) {
        ChatDiagnosticOutcome.completed => Icons.check_circle_outline_rounded,
        ChatDiagnosticOutcome.cancelled => Icons.cancel_outlined,
        ChatDiagnosticOutcome.thermalStop => Icons.thermostat_outlined,
        ChatDiagnosticOutcome.budgetStop => Icons.timer_outlined,
        ChatDiagnosticOutcome.error => Icons.error_outline_rounded,
      };

  static String _formatUtc(DateTime utc) {
    final t = utc.toUtc();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)} UTC';
  }

  static String _formatCompactionBadge(
    ChatDiagnosticEntry entry,
    AppLocalizations l10n,
  ) {
    final isDropped = entry.compactionMode == 'truncated';
    final count = entry.turnsCompactedOrDropped;
    final String countPart;
    if (count > 0) {
      countPart = isDropped
          ? l10n.diagnosticsDroppedCount(count)
          : l10n.diagnosticsCompactedCount(count);
    } else {
      countPart =
          isDropped ? l10n.diagnosticsDropped : l10n.diagnosticsCompacted;
    }
    if (entry.compactionDurationMs != null) {
      return l10n.diagnosticsCompactionDuration(
        countPart,
        entry.compactionDurationMs!,
      );
    }
    return countPart;
  }
}

class _FlatPill extends StatelessWidget {
  const _FlatPill({
    required this.label,
    this.destructive = false,
  });

  final String label;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bg = destructive
        ? colors.error.withValues(alpha: 0.12)
        : colors.onSurface.withValues(alpha: 0.07);
    final fg = destructive ? colors.error : colors.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
