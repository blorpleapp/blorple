import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/providers.dart';

class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.body,
    this.when,
  });

  final int id;
  final String title;
  final String body;

  /// Null for a reminder made before 1.0.70, which did not keep its time.
  final DateTime? when;
}

/// Reminders are notifications Android has scheduled. Android's list is the
/// only one, so one that was shown is gone from it by itself.
class ReminderService {
  ReminderService({
    required Future<bool> Function() initialize,
    required Future<bool> Function() allow,
    FlutterLocalNotificationsPlugin? notifications,
  })  : _initialize = initialize,
        _allow = allow,
        _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  /// Shared with the automations: a second set-up would replace theirs, and a
  /// tap on their notification would no longer open them.
  final Future<bool> Function() _initialize;
  final Future<bool> Function() _allow;
  final FlutterLocalNotificationsPlugin _notifications;

  static const _channel = 'pocketllm_reminders';
  static const _timePrefix = 'reminder:';

  /// The ones still to come, the next one first.
  Future<List<Reminder>> all() async {
    if (!await _initialize()) return const [];
    final pending = await _notifications.pendingNotificationRequests();
    return [
      for (final one in pending)
        Reminder(
          id: one.id,
          title: one.title ?? '',
          body: one.body ?? '',
          when: switch (one.payload) {
            final text? when text.startsWith(_timePrefix) =>
              DateTime.tryParse(text.substring(_timePrefix.length))?.toLocal(),
            _ => null,
          },
        ),
    ]..sort((a, b) {
        final (left, right) = (a.when, b.when);
        if (left == null || right == null) return left == null ? 1 : -1;
        return left.compareTo(right);
      });
  }

  /// Schedules a reminder, in place of the one with the same [id].
  Future<int> schedule(
    String title,
    String body,
    DateTime when, {
    int? id,
  }) async {
    if (!when.isAfter(DateTime.now())) {
      throw ArgumentError('Reminder time must be in the future.');
    }
    if (!await _initialize()) {
      throw StateError('Local notifications could not be initialized.');
    }
    if (!await _allow()) {
      throw StateError('Notification permission was not granted.');
    }
    tz.initializeTimeZones();
    final number =
        id ?? DateTime.now().microsecondsSinceEpoch.remainder(0x7fffffff);
    await _notifications.zonedSchedule(
      number,
      title.trim(),
      body.trim(),
      tz.TZDateTime.from(when.toUtc(), tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channel,
          'Blorple reminders',
          channelDescription: 'User-confirmed reminders created in chat',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: '$_timePrefix${when.toUtc().toIso8601String()}',
    );
    return number;
  }

  Future<void> delete(int id) => _notifications.cancel(id);
}

final reminderServiceProvider = Provider<ReminderService>((ref) {
  final notifier = ref.watch(automationNotifierProvider);
  return ReminderService(
    initialize: notifier.ensureInitialized,
    allow: notifier.requestPermission,
  );
});
