import '../../../../design_system/design_system.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/storage_service.dart';

enum LogFilter { all, chats, prompts, settings, system }

class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  String _searchQuery = '';
  LogFilter _selectedFilter = LogFilter.all;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filterLogs(List<Map<String, dynamic>> logs) {
    return logs.where((log) {
      final action = log['action'] as String? ?? '';
      final details = log['details'] as String? ?? '';

      // 1. Apply Search
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!action.toLowerCase().contains(query) &&
            !details.toLowerCase().contains(query)) {
          return false;
        }
      }

      // 2. Apply Category Filter
      if (_selectedFilter == LogFilter.all) return true;

      switch (_selectedFilter) {
        case LogFilter.chats:
          return action.contains('Chat') || action.contains('History');
        case LogFilter.prompts:
          return action.contains('System Prompt');
        case LogFilter.settings:
          return action.contains('Settings');
        case LogFilter.system:
          return action.contains('Data') || action.contains('Logs');
        default:
          return true;
      }
    }).toList();
  }

  Future<void> _handleExport(StorageService storage) async {
    // Show format selection dialog
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final format = await showGlassDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.activityLogExportTitle),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'csv'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  AppIcon(
                    AppIcons.tableChartOutlined,
                    color: theme.colorScheme.secondary,
                  ),
                  const SizedBox(width: 12),
                  Text(l10n.activityLogExportCsv),
                ],
              ),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'json'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  AppIcon(AppIcons.code, color: theme.colorScheme.tertiary),
                  const SizedBox(width: 12),
                  Text(l10n.activityLogExportJson),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    if (format == null) return;

    try {
      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      File file;
      String subject;

      if (format == 'csv') {
        final csvString = storage.exportActivityLogsToCsv();
        file = File('${directory.path}/blorple_logs_$timestamp.csv');
        await file.writeAsString(csvString);
        subject = l10n.activityLogExportCsvSubject;
      } else {
        final jsonString = storage.exportActivityLogsToJson();
        file = File('${directory.path}/blorple_logs_$timestamp.json');
        await file.writeAsString(jsonString);
        subject = l10n.activityLogExportJsonSubject;
      }

      if (mounted) {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path)],
            text: l10n.activityLogExportText,
            subject: subject,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.activityLogExportFailed('$e')),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageServiceProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.activityLogTitle,
        onBack: () {
          if (GoRouter.of(context).canPop()) {
            context.pop();
          } else {
            context.go('/settings');
          }
        },
        actions: [
          IconButton(
            icon: const AppIcon(AppIcons.uploadFile),
            tooltip: l10n.activityLogExportTooltip,
            onPressed: () => _handleExport(storage),
          ),
          IconButton(
            icon: const AppIcon(AppIcons.deleteSweepOutlined),
            tooltip: l10n.activityLogClearTooltip,
            onPressed: () => _confirmClearLogs(context, storage),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Bar
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              LiquidGlassDetachedAppBar.bodyInset(context) + 8,
              16,
              16,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: l10n.activityLogSearchHint,
                    prefixIcon: const AppIcon(AppIcons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const AppIcon(AppIcons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip(
                          LogFilter.all, l10n.activityLogFilterAll),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        LogFilter.chats,
                        l10n.activityLogFilterChats,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        LogFilter.prompts,
                        l10n.activityLogFilterPrompts,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        LogFilter.settings,
                        l10n.settings,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        LogFilter.system,
                        l10n.activityLogFilterSystem,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Log List
          Expanded(
            child: ValueListenableBuilder<Box>(
              valueListenable: storage.activityLogBoxListenable,
              builder: (context, box, _) {
                final allLogs = storage.getActivityLogs();
                final filteredLogs = _filterLogs(allLogs);

                if (filteredLogs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(
                          AppIcons.historyToggleOff,
                          size: 64,
                          color: theme.colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? l10n.activityLogEmpty
                              : l10n.activityLogNoMatches,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    final timestamp = DateTime.parse(log['timestamp']);
                    final action =
                        log['action'] ?? l10n.activityLogUnknownAction;
                    final details = log['details'] ?? '';

                    // Date header logic could be added here, but keep it simple for now
                    // Just show the list tile
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (index == 0 ||
                            !_isSameDay(
                              DateTime.parse(
                                filteredLogs[index - 1]['timestamp'],
                              ),
                              timestamp,
                            ))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                            child: Text(
                              _formatDateHeader(timestamp, l10n),
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ListTile(
                          leading: _buildIconForAction(action),
                          title: Text(
                            action,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                details,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('HH:mm:ss').format(timestamp),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          isThreeLine: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          onLongPress: () {
                            Clipboard.setData(
                              ClipboardData(text: '$action: $details'),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.activityLogCopied),
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 1),
                              ),
                            );
                            HapticFeedback.selectionClick();
                          },
                        ),
                        if (index < filteredLogs.length - 1)
                          Divider(
                            height: 1,
                            indent: 72,
                            endIndent: 16,
                            color: theme.dividerColor.withValues(alpha: 0.1),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(LogFilter filter, String label) {
    final isSelected = _selectedFilter == filter;
    final theme = Theme.of(context);
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedFilter = filter);
        HapticFeedback.selectionClick();
      },
      checkmarkColor: isSelected ? theme.colorScheme.onPrimary : null,
      labelStyle: TextStyle(
        color: isSelected ? theme.colorScheme.onPrimary : null,
        fontWeight: isSelected ? FontWeight.w600 : null,
      ),
      selectedColor: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surfaceContainerHighest.withValues(
        alpha: 0.5,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDateHeader(DateTime date, AppLocalizations l10n) {
    final now = DateTime.now();
    if (_isSameDay(date, now)) return l10n.activityLogToday;
    if (_isSameDay(date, now.subtract(const Duration(days: 1)))) {
      return l10n.activityLogYesterday;
    }
    return DateFormat('EEEE, MMMM d, y').format(date);
  }

  Widget _buildIconForAction(String action) {
    IconData icon;
    Color? color;
    final theme = Theme.of(context);

    if (action.contains('Chat Created')) {
      icon = Icons.chat_bubble_outline;
      color = theme.colorScheme.primary;
    } else if (action.contains('Chat Deleted') ||
        action.contains('History Cleared')) {
      icon = Icons.delete_outline;
      color = theme.colorScheme.error;
    } else if (action.contains('Prompt')) {
      if (action.contains('Deleted')) {
        icon = Icons.delete_outline;
        color = theme.colorScheme.error;
      } else {
        icon = Icons.edit_note;
        color = theme.colorScheme.tertiary;
      }
    } else if (action.contains('Settings')) {
      icon = Icons.settings;
      color = theme.colorScheme.outline;
    } else if (action.contains('Export')) {
      icon = Icons.download;
      color = theme.colorScheme.secondary;
    } else if (action.contains('Import')) {
      icon = Icons.upload;
      color = theme.colorScheme.secondary;
    } else if (action.contains('Logs Cleared')) {
      icon = Icons.cleaning_services;
      color = theme.colorScheme.tertiary;
    } else if (action.contains('Pinned')) {
      icon = Icons.push_pin_outlined;
      color = theme.colorScheme.tertiary;
    } else {
      icon = Icons.info_outline;
      color = theme.colorScheme.onSurfaceVariant;
    }

    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.1),
      child: Icon(icon, color: color, size: 20),
    );
  }

  void _confirmClearLogs(BuildContext context, StorageService storage) {
    final l10n = AppLocalizations.of(context);
    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        title: Text(l10n.activityLogClearTitle),
        content: Text(l10n.activityLogClearBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () async {
              HapticFeedback.mediumImpact();
              await storage.clearActivityLogs();
              if (context.mounted) Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(
              l10n.activityLogClear,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
