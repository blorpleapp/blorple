import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/reminders_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/reminder_service.dart';
import 'package:timezone/timezone.dart' as tz;

/// Android's own list of scheduled notifications.
class _Notifications implements FlutterLocalNotificationsPlugin {
  final pending = <int, PendingNotificationRequest>{};

  @override
  Future<void> zonedSchedule(
    int id,
    String? title,
    String? body,
    tz.TZDateTime scheduledDate,
    NotificationDetails notificationDetails, {
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    pending[id] = PendingNotificationRequest(id, title, body, payload);
  }

  @override
  Future<List<PendingNotificationRequest>>
      pendingNotificationRequests() async => [...pending.values];

  @override
  Future<void> cancel(int id, {String? tag}) async => pending.remove(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Notifications android;
  late bool allowed;
  late ReminderService service;
  final tomorrow = DateTime.now().add(const Duration(days: 1));

  setUp(() {
    android = _Notifications();
    allowed = true;
    service = ReminderService(
      initialize: () async => true,
      allow: () async => allowed,
      notifications: android,
    );
  });

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [reminderServiceProvider.overrideWithValue(service)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const RemindersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('keeps the time, and lists the next one first', () async {
    await service.schedule('Later', '', tomorrow.add(const Duration(hours: 1)));
    await service.schedule('Sooner', 'Bring milk', tomorrow, id: 7);
    // Made by an earlier version, which did not keep the time.
    android.pending[9] = const PendingNotificationRequest(9, 'Old', '', null);

    final all = await service.all();
    expect([for (final one in all) one.title], ['Sooner', 'Later', 'Old']);
    expect(all.first.when!.isAtSameMomentAs(tomorrow), isTrue);
    expect(all.last.when, isNull);
  });

  test('refuses a past time, and says when it may not notify', () async {
    expect(
      () => service.schedule('Late', '', DateTime(2020)),
      throwsArgumentError,
    );
    allowed = false;
    await expectLater(
      service.schedule('Quiet', '', tomorrow),
      throwsStateError,
    );
    expect(android.pending, isEmpty);
  });

  testWidgets('a reminder can be changed and keeps its place', (tester) async {
    await service.schedule('Call mum', 'About Sunday', tomorrow, id: 7);
    await open(tester);

    await tester.tap(find.text('Call mum'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Call dad');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Call dad'), findsOneWidget);
    expect(android.pending.keys, [7]);
    expect(android.pending[7]!.body, 'About Sunday');
  });

  testWidgets('a reminder is deleted only after a second yes', (tester) async {
    await service.schedule('Call mum', '', tomorrow, id: 7);
    await open(tester);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(android.pending, isNotEmpty);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(android.pending, isEmpty);
    expect(find.text('No reminders'), findsOneWidget);
  });

  testWidgets('a new reminder needs a title', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('New reminder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a title.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Water plants');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Water plants'), findsOneWidget);
  });

  testWidgets('fits double text and meets the guidelines', (tester) async {
    final semantics = tester.ensureSemantics();
    await service.schedule('Call mum', 'About Sunday', tomorrow, id: 7);
    await open(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.text('Call mum'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    semantics.dispose();
  });
}
