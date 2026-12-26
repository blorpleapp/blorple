import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/reminder_service.dart';

final _remindersProvider = FutureProvider.autoDispose<List<Reminder>>(
  (ref) => ref.watch(reminderServiceProvider).all(),
);

String _dateAndTime(BuildContext context, DateTime when) {
  final words = MaterialLocalizations.of(context);
  final time = words.formatTimeOfDay(
    TimeOfDay.fromDateTime(when),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${words.formatMediumDate(when)} · $time';
}

/// The reminders still to come, made in chat or here: read, edit and delete.
class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  /// A reminder that was shown leaves the list when the user comes back.
  late final _return = AppLifecycleListener(
    onResume: () => ref.invalidate(_remindersProvider),
  );

  @override
  void initState() {
    super.initState();
    _return;
  }

  @override
  void dispose() {
    _return.dispose();
    super.dispose();
  }

  Future<void> _edit([Reminder? reminder]) async {
    final saved = await showGlassSheet<bool>(
      context: context,
      isScrollControlled: true,
      density: GlassDensity.thick,
      builder: (_) => _ReminderEditor(reminder),
    );
    if (saved == true && mounted) ref.invalidate(_remindersProvider);
  }

  Future<void> _delete(Reminder reminder) async {
    final l10n = AppLocalizations.of(context);
    if (!await showAppConfirm(
      context: context,
      title: l10n.reminderDeleteTitle,
      message: reminder.title,
      confirmLabel: l10n.historyDelete,
      cancelLabel: l10n.cancel,
      destructive: true,
    )) {
      return;
    }
    await ref.read(reminderServiceProvider).delete(reminder.id);
    if (mounted) ref.invalidate(_remindersProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final reminders = ref.watch(_remindersProvider).asData?.value;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.remindersTitle,
        actions: [
          AppIconButton(
            icon: AppIcons.add,
            tooltip: l10n.reminderNew,
            onPressed: _edit,
          ),
        ],
      ),
      body: AppBarFade(
        child: reminders == null
            ? const SizedBox.shrink()
            : reminders.isEmpty
                ? Padding(
                    padding: EdgeInsets.only(top: topInset),
                    child: M3EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: l10n.remindersEmpty,
                    ),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 32),
                    children: [
                      for (final reminder in reminders)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassPanel(
                            radius: 22,
                            shadow: false,
                            child: Material(
                              type: MaterialType.transparency,
                              child: ListTile(
                                minVerticalPadding: 14,
                                contentPadding:
                                    const EdgeInsetsDirectional.only(
                                  start: 18,
                                  end: 8,
                                ),
                                title: Text(reminder.title),
                                subtitle: Text(
                                  [
                                    if (reminder.when case final time?)
                                      _dateAndTime(context, time),
                                    if (reminder.body.isNotEmpty) reminder.body,
                                  ].join('\n'),
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                                onTap: () => _edit(reminder),
                                trailing: AppIconButton(
                                  icon: AppIcons.delete,
                                  tooltip: l10n.historyDelete,
                                  onPressed: () => unawaited(_delete(reminder)),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }
}

/// Changes [reminder], or makes a new one without it.
class _ReminderEditor extends ConsumerStatefulWidget {
  const _ReminderEditor(this.reminder);

  final Reminder? reminder;

  @override
  ConsumerState<_ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends ConsumerState<_ReminderEditor> {
  late final _title = TextEditingController(text: widget.reminder?.title);
  late final _body = TextEditingController(text: widget.reminder?.body);
  late DateTime _when = widget.reminder?.when ?? _nextHour();
  String? _error;
  var _saving = false;

  static DateTime _nextHour() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _when.isBefore(now) ? now : _when,
      firstDate: now,
      lastDate: DateTime(now.year + 5, now.month, now.day),
    );
    if (day == null || !mounted) return;
    setState(
      () => _when =
          DateTime(day.year, day.month, day.day, _when.hour, _when.minute),
    );
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    if (time == null || !mounted) return;
    setState(
      () => _when = DateTime(
        _when.year,
        _when.month,
        _when.day,
        time.hour,
        time.minute,
      ),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final problem = _title.text.trim().isEmpty
        ? l10n.reminderNeedsTitle
        : _when.isAfter(DateTime.now())
            ? null
            : l10n.reminderPast;
    setState(() => _error = problem);
    if (problem != null) return;
    setState(() => _saving = true);
    try {
      await ref.read(reminderServiceProvider).schedule(
            _title.text,
            _body.text,
            _when,
            id: widget.reminder?.id,
          );
      if (mounted) Navigator.pop(context, true);
    } on StateError {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.reminderNotAllowed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final words = MaterialLocalizations.of(context);
    return LiquidGlassSheetBody(
      title: widget.reminder == null ? l10n.reminderNew : l10n.reminderEdit,
      footer: LiquidGlassPrimaryButton(
        label: l10n.projectSave,
        onPressed: _saving ? null : _save,
      ),
      children: [
        PocketMinimalField(
          label: l10n.lorebooksEntryTitle,
          controller: _title,
          maxLines: 2,
        ),
        const SizedBox(height: 14),
        PocketMinimalField(
          label: l10n.errorLogDetails,
          controller: _body,
          maxLines: 4,
        ),
        const SizedBox(height: 14),
        PocketGlassSelectRow(
          label: l10n.reminderDate,
          value: words.formatFullDate(_when),
          onTap: _pickDate,
        ),
        const SizedBox(height: 14),
        PocketGlassSelectRow(
          label: l10n.errorLogTime,
          value: words.formatTimeOfDay(
            TimeOfDay.fromDateTime(_when),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          ),
          onTap: _pickTime,
        ),
        if (_error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ),
          ),
      ],
    );
  }
}
