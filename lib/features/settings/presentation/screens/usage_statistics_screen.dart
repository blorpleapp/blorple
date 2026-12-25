import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/providers.dart';
import '../../../../services/chat_diagnostics.dart';
import '../../../../services/remote_provider_registry.dart';
import '../../../../services/remote_usage.dart';
import '../../../../services/storage_service.dart';
import '../widgets/activity_chart.dart';

class _RemoteUsageSnapshot {
  final RemoteUsageLedger ledger;
  final List<RemoteProviderConfig> providers;

  const _RemoteUsageSnapshot({
    required this.ledger,
    required this.providers,
  });
}

final usageStatisticsProvider = FutureProvider.autoDispose<UsageStatistics>((
  ref,
) async {
  final storage = ref.watch(storageServiceProvider);
  return storage.getUsageStatistics();
});

final _remoteUsageSnapshotProvider =
    FutureProvider.autoDispose<_RemoteUsageSnapshot>((ref) async {
  final ledger = ref.watch(remoteUsageLedgerStoreProvider).load();
  List<RemoteProviderConfig> providers;
  try {
    providers = await ref.watch(remoteProviderRegistryProvider).load();
  } catch (_) {
    providers = const [];
  }
  return _RemoteUsageSnapshot(ledger: ledger, providers: providers);
});

class UsageStatisticsScreen extends ConsumerStatefulWidget {
  const UsageStatisticsScreen({super.key});

  @override
  ConsumerState<UsageStatisticsScreen> createState() =>
      _UsageStatisticsScreenState();
}

class _UsageStatisticsScreenState extends ConsumerState<UsageStatisticsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  String? _selectedRemoteMonth;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _formatMonthLabel(BuildContext context, String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length == 2) {
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      if (year != null && month != null) {
        final locale = Localizations.localeOf(context).toLanguageTag();
        try {
          return DateFormat.yMMMM(locale).format(DateTime(year, month));
        } catch (_) {
          return DateFormat.yMMMM().format(DateTime(year, month));
        }
      }
    }
    return monthKey;
  }

  Future<void> _clearRemoteUsage() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppConfirm(
      context: context,
      title: l10n.usageClearTitle,
      message: l10n.usageClearBody,
      confirmLabel: l10n.usageClearAction,
      cancelLabel: l10n.cancel,
      destructive: true,
      icon: AppIcons.deleteOutlineRounded,
    );
    if (!confirmed || !mounted) return;
    await ref.read(remoteUsageLedgerStoreProvider).clear();
    if (!mounted) return;
    setState(() => _selectedRemoteMonth = null);
    ref.invalidate(_remoteUsageSnapshotProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final statsAsync = ref.watch(usageStatisticsProvider);
    final remoteAsync = ref.watch(_remoteUsageSnapshotProvider);
    final theme = Theme.of(context);

    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.settingsUsageStatistics,
        onBack: () => Navigator.pop(context),
        actions: [
          IconButton(
            tooltip: l10n.settingsRefresh,
            icon: const AppIcon(AppIcons.refresh),
            onPressed: () {
              ref.invalidate(usageStatisticsProvider);
              ref.invalidate(_remoteUsageSnapshotProvider);
            },
          ),
        ],
      ),
      body: AppBarFade(
          child: statsAsync.when(
        data: (stats) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, topInset + 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AnimatedItem(
                controller: _animController,
                index: 0,
                child: _buildSummaryCards(context, stats),
              ),
              const SizedBox(height: 24),
              _AnimatedItem(
                controller: _animController,
                index: 1,
                child: _buildTrendSection(context, stats),
              ),
              const SizedBox(height: 24),
              _AnimatedItem(
                controller: _animController,
                index: 2,
                child: _buildActivitySection(context, stats),
              ),
              const SizedBox(height: 24),
              _AnimatedItem(
                controller: _animController,
                index: 3,
                child: _buildModelUsageSection(context, stats),
              ),
              if (remoteAsync.asData?.value case final remote?
                  when !remote.ledger.isEmpty) ...[
                const SizedBox(height: 24),
                _AnimatedItem(
                  controller: _animController,
                  index: 4,
                  child: _buildRemoteProvidersSection(context, remote),
                ),
              ],
            ],
          ),
        ),
        loading: () => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: const Center(child: CircularProgressIndicator()),
        ),
        error: (err, stack) => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: Center(
            child: Text(
              l10n.settingsStatsLoadError('$err'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        ),
      )),
    );
  }

  Widget _buildSummaryCards(BuildContext context, UsageStatistics stats) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 600 ? 4 : 2;
        return GridView.count(
          padding: EdgeInsets.zero,
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.1,
          children: [
            _buildStatCard(
              context,
              l10n.settingsStatsTotalChats,
              stats.totalChats.toString(),
              Icons.chat_bubble_outline_rounded,
              theme.colorScheme.primary,
              theme.colorScheme.primaryContainer,
              AppShape.softBurst,
            ),
            _buildStatCard(
              context,
              l10n.settingsStatsMessages,
              stats.totalMessages.toString(),
              Icons.message_outlined,
              theme.colorScheme.secondary,
              theme.colorScheme.secondaryContainer,
              AppShape.circle,
            ),
            _buildStatCard(
              context,
              l10n.settingsStatsThisWeek,
              stats.chatsLast7Days.toString(),
              Icons.calendar_today_rounded,
              theme.colorScheme.error,
              theme.colorScheme.errorContainer,
              AppShape.flower,
            ),
          ],
        );
      },
    );
  }

  Widget _buildTrendSection(BuildContext context, UsageStatistics stats) {
    return ActivityChart(activity: stats.dailyActivity);
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color contentColor,
    Color containerColor,
    AppShape shape,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: containerColor.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: contentColor.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppShapeContainer(
            shape,
            width: 40,
            height: 40,
            color: containerColor,
            child: Center(child: Icon(icon, color: contentColor, size: 20)),
          ),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: contentColor,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitySection(BuildContext context, UsageStatistics stats) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lastActive = stats.lastActiveDate != null
        ? DateFormat.yMMMd().add_jm().format(stats.lastActiveDate!)
        : l10n.settingsStatsNever;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsStatsLastActivity,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  shape: BoxShape.circle,
                ),
                child: AppIcon(
                  AppIcons.accessTimeFilledRounded,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsStatsLastActiveSession,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lastActive,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModelUsageSection(BuildContext context, UsageStatistics stats) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final usage = <String, int>{};
    for (final entry in stats.modelUsage.entries) {
      usage.update(
        ChatDiagnosticEntry.sanitizeModelName(entry.key),
        (count) => count + entry.value,
        ifAbsent: () => entry.value,
      );
    }
    final sortedModels = usage.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsStatsModelPreference,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
          ),
          child: sortedModels.isEmpty
              ? Center(child: Text(l10n.settingsStatsNoModelUsage))
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: sortedModels.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final entry = sortedModels[index];
                    final count = entry.value;
                    final total = stats.totalChats > 0 ? stats.totalChats : 1;
                    final percentage = count / total;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${(percentage * 100).toStringAsFixed(0)}%',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Stack(
                          children: [
                            Container(
                              height: 12,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: percentage,
                              child: Container(
                                height: 12,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRemoteProvidersSection(
    BuildContext context,
    _RemoteUsageSnapshot snapshot,
  ) {
    final months = snapshot.ledger.sortedMonths;
    if (months.isEmpty) return const SizedBox.shrink();

    final selectedMonth =
        (_selectedRemoteMonth != null && months.contains(_selectedRemoteMonth))
            ? _selectedRemoteMonth!
            : months.first;
    final summaries = RemoteUsageCalculator.summarizeMonth(
      snapshot.ledger,
      selectedMonth,
      providers: snapshot.providers,
    );
    if (summaries.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.usageRemoteProviders,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            PocketActionButton(
              label: l10n.usageClearAction,
              variant: PocketButtonVariant.secondary,
              height: 48,
              onPressed: _clearRemoteUsage,
            ),
          ],
        ),
        const SizedBox(height: 12),
        PocketGlassSelectRow(
          value: _formatMonthLabel(context, selectedMonth),
          onTap: () async {
            HapticFeedback.selectionClick();
            final picked = await PocketGlassPickerSheet.show<String>(
              context: context,
              title: l10n.usageMonthLabel,
              selectedValue: selectedMonth,
              items: [
                for (final month in months)
                  PocketPickerItem<String>(
                    value: month,
                    title: _formatMonthLabel(context, month),
                  ),
              ],
            );
            if (picked != null && mounted) {
              setState(() => _selectedRemoteMonth = picked);
            }
          },
        ),
        const SizedBox(height: 12),
        GlassPanel(
          radius: 22,
          shadow: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < summaries.length; i++) ...[
                  _RemoteProviderUsageRow(summary: summaries[i]),
                  if (i < summaries.length - 1) const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RemoteProviderUsageRow extends StatelessWidget {
  const _RemoteProviderUsageRow({required this.summary});

  final RemoteProviderMonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    final inText = RemoteUsageCalculator.formatTokens(summary.promptTokens);
    final outText =
        RemoteUsageCalculator.formatTokens(summary.completionTokens);
    final String? costLabel = switch (summary.costKind) {
      RemoteCostKind.reported =>
        RemoteUsageCalculator.formatUsd(summary.costUsd ?? 0),
      RemoteCostKind.estimated => l10n.usageAboutCost(
          RemoteUsageCalculator.formatUsd(summary.costUsd ?? 0),
        ),
      RemoteCostKind.none => null,
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                summary.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.usageTokensInOut(inText, outText),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (summary.requestsWithoutUsage > 0) ...[
                const SizedBox(height: 2),
                Text(
                  l10n.usageRepliesWithoutCount(summary.requestsWithoutUsage),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (costLabel != null) ...[
          const SizedBox(width: 12),
          Text(
            costLabel,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class _AnimatedItem extends StatelessWidget {
  final AnimationController controller;
  final int index;
  final Widget child;

  const _AnimatedItem({
    required this.controller,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final start = index * 0.1;
        final end = start + 0.4;

        final fade = CurvedAnimation(
          parent: controller,
          curve: Interval(start, end, curve: AppMotion.curveEnter),
        );

        final slide = Tween<Offset>(
          begin: const Offset(0, 0.2),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: controller,
            curve: Interval(start, end, curve: AppMotion.curveOvershoot),
          ),
        );

        return FadeTransition(
          opacity: fade,
          child: SlideTransition(position: slide, child: child!),
        );
      },
      child: child,
    );
  }
}
