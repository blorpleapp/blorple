import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'external_navigation_service.dart';
import 'network_policy_service.dart';
import 'reminder_service.dart';
import 'storage_service.dart';

abstract class DeviceToolActionService {
  Future<void> copyToClipboard(String text);
  Future<Map<String, dynamic>> createNote(String title, String content);
  Future<int> scheduleReminder(String title, String body, DateTime when);
  Future<void> openWebUrl(Uri uri);
  Future<void> openEmailDraft({
    required String recipient,
    required String subject,
    required String body,
  });
}

class PlatformDeviceToolActionService implements DeviceToolActionService {
  final StorageService? _storage;
  final ExternalNavigationService _externalNavigation;
  final ReminderService? _reminders;

  PlatformDeviceToolActionService({
    StorageService? storage,
    NetworkPolicyService? networkPolicy,
    ReminderService? reminders,
  })  : _storage = storage,
        _externalNavigation = ExternalNavigationService(
          policy: networkPolicy ?? NetworkPolicyService(),
        ),
        _reminders = reminders;

  @override
  Future<void> copyToClipboard(String text) async {
    if (text.trim().isEmpty) throw ArgumentError('Clipboard text is empty.');
    await Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Future<Map<String, dynamic>> createNote(
    String title,
    String content,
  ) async {
    final storage = _storage;
    if (storage == null) {
      throw StateError('Local note storage is unavailable.');
    }
    return storage.createLocalNote(title: title, content: content);
  }

  @override
  Future<int> scheduleReminder(String title, String body, DateTime when) {
    final reminders = _reminders;
    if (reminders == null) throw StateError('Reminders are unavailable.');
    return reminders.schedule(title, body, when);
  }

  @override
  Future<void> openWebUrl(Uri uri) async {
    await _externalNavigation.openHttpUrl(
      uri,
      trigger: 'tool_open_url',
      infoSent: 'No app data; URL opened in the system browser',
    );
  }

  @override
  Future<void> openEmailDraft({
    required String recipient,
    required String subject,
    required String body,
  }) async {
    final email = recipient.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      throw ArgumentError('Recipient must be a valid email address.');
    }
    final query = <String, String>{'subject': subject, 'body': body}
        .entries
        .map(
          (entry) =>
              '${Uri.encodeComponent(entry.key)}=${Uri.encodeComponent(entry.value)}',
        )
        .join('&');
    final uri = Uri.parse('mailto:${Uri.encodeComponent(email)}?$query');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('No email composer is available.');
    }
  }
}
