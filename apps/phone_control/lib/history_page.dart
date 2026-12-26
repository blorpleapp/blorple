import 'dart:async';

import 'package:blorple_shared/app_group.dart';
import 'package:blorple_shared/app_icons.dart';
import 'package:blorple_shared/app_list_tile.dart';
import 'package:blorple_shared/app_overlays.dart';
import 'package:blorple_shared/app_section_label.dart';
import 'package:blorple_shared/edge_fade.dart';
import 'package:blorple_shared/glass.dart';
import 'package:blorple_shared/glass_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'domain/phone_record.dart';
import 'l10n/app_localizations.dart';
import 'services/phone_history.dart';

/// The sign and words for how a task ended.
class TaskResult extends StatelessWidget {
  const TaskResult(this.result, {super.key, this.live = false});

  final PhoneTaskResult result;

  /// Read out by a screen reader when it appears.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, color) = switch (result.end) {
      PhoneTaskEnd.done => (LucideIcons.circleCheck, colors.onSurface),
      PhoneTaskEnd.stopped => (LucideIcons.circleStop, colors.onSurface),
      PhoneTaskEnd.failed => (LucideIcons.circleAlert, colors.error),
    };
    return GlassPanel(
      radius: 22,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                liveRegion: live,
                child: SelectableText(
                  result.text,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600, color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A page with a title, a trash button and a list that fades under the title.
class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.children,
    this.deleteLabel = '',
    this.onDelete,
  });

  final String title;
  final List<Widget> children;
  final String deleteLabel;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: title,
        actions: [
          if (onDelete != null)
            IconButton(
              tooltip: deleteLabel,
              icon: const Icon(LucideIcons.trash2),
              onPressed: onDelete,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: EdgeFade(
          top: topInset,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 36),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// The tasks of the past. Closes with a task to do again, if one was chosen.
class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  static Future<String?> open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute<String>(builder: (_) => const HistoryPage()),
      );

  Future<void> _open(BuildContext context, PhoneRecord record) async {
    final task = await Navigator.push(
      context,
      MaterialPageRoute<String>(builder: (_) => _RecordPage(record)),
    );
    if (task != null && context.mounted) Navigator.pop(context, task);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dates = MaterialLocalizations.of(context);
    final records = ref.watch(phoneHistoryProvider).asData?.value;
    final today = DateUtils.dateOnly(DateTime.now());
    final days = <DateTime, List<PhoneRecord>>{};
    for (final record in records ?? const <PhoneRecord>[]) {
      days.putIfAbsent(DateUtils.dateOnly(record.at), () => []).add(record);
    }
    return _Page(
      title: l10n.historyTitle,
      deleteLabel: l10n.historyClear,
      onDelete: days.isEmpty
          ? null
          : () async {
              if (await showAppConfirm(
                context: context,
                title: l10n.historyClear,
                message: l10n.historyClearConfirm,
                confirmLabel: l10n.historyDelete,
                cancelLabel: l10n.cancel,
                destructive: true,
              )) {
                await ref.read(phoneHistoryProvider.notifier).clear();
              }
            },
      children: [
        if (records != null && records.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 120),
            child: Text(
              l10n.historyEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        for (final MapEntry(key: day, value: tasks) in days.entries) ...[
          AppSectionLabel(
            switch (today.difference(day).inHours / 24) {
              < .5 => l10n.historyToday,
              < 1.5 => l10n.historyYesterday,
              _ => dates.formatFullDate(day),
            },
          ),
          AppGroup(
            margin: EdgeInsets.zero,
            children: [
              for (final record in tasks)
                AppListTile(
                  icon: switch (record.result?.end) {
                    PhoneTaskEnd.done => AppIcons.check,
                    PhoneTaskEnd.failed => AppIcons.errorOutlineRounded,
                    _ => AppIcons.stop,
                  },
                  title: record.task,
                  subtitle: [
                    dates.formatTimeOfDay(
                      TimeOfDay.fromDateTime(record.at),
                      alwaysUse24HourFormat:
                          MediaQuery.alwaysUse24HourFormatOf(context),
                    ),
                    if (record.result?.end != PhoneTaskEnd.done)
                      record.result?.text ?? l10n.phoneStopped,
                  ].join(' · '),
                  onTap: () => unawaited(_open(context, record)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// One task, as the chat it was: the user's words at the right, the rest at
/// the left with what was done on the phone.
class _RecordPage extends ConsumerWidget {
  const _RecordPage(this.record);

  final PhoneRecord record;

  static (IconData, String) _deed(PhoneEntry entry, AppLocalizations l10n) =>
      switch (entry.kind) {
        PhoneEntryKind.opened => (
            LucideIcons.layoutGrid,
            l10n.didOpen(entry.text),
          ),
        PhoneEntryKind.held => (LucideIcons.pointer, l10n.didHold(entry.text)),
        PhoneEntryKind.typed => (
            LucideIcons.keyboard,
            l10n.didType(entry.text),
          ),
        PhoneEntryKind.scrolled => (
            LucideIcons.chevronsUpDown,
            l10n.didScroll,
          ),
        PhoneEntryKind.back => (LucideIcons.arrowLeft, l10n.didBack),
        PhoneEntryKind.home => (LucideIcons.house, l10n.didHome),
        _ => (LucideIcons.pointer, l10n.didTap(entry.text)),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget mine(String words) => Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Container(
            margin: const EdgeInsetsDirectional.fromSTEB(48, 8, 0, 12),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(22),
            ),
            child: SelectableText(words, style: text.bodyLarge),
          ),
        );

    Widget line(PhoneEntry entry) {
      if (entry.kind == PhoneEntryKind.answered) return mine(entry.text);
      if (entry.kind == PhoneEntryKind.said ||
          entry.kind == PhoneEntryKind.asked) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
          child: Text(entry.text, style: text.bodyLarge),
        );
      }
      final (icon, words) = _deed(entry, l10n);
      return MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 18, color: colors.onSurfaceVariant),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  words,
                  style:
                      text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _Page(
      title: MaterialLocalizations.of(context).formatMediumDate(record.at),
      deleteLabel: l10n.historyDelete,
      onDelete: () async {
        if (!await showAppConfirm(
          context: context,
          title: l10n.historyDelete,
          message: l10n.historyDeleteConfirm,
          confirmLabel: l10n.historyDelete,
          cancelLabel: l10n.cancel,
          destructive: true,
        )) {
          return;
        }
        unawaited(ref.read(phoneHistoryProvider.notifier).remove(record));
        if (context.mounted) Navigator.pop(context);
      },
      children: [
        mine(record.task),
        for (final entry in record.entries) line(entry),
        const SizedBox(height: 18),
        TaskResult(
          record.result ??
              PhoneTaskResult(PhoneTaskEnd.stopped, l10n.phoneStopped),
        ),
        const SizedBox(height: 14),
        LiquidGlassPrimaryButton(
          height: 56,
          secondary: true,
          icon: LucideIcons.rotateCcw,
          label: l10n.historyAgain,
          onPressed: () => Navigator.pop(context, record.task),
        ),
      ],
    );
  }
}
