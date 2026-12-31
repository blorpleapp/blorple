import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_toggle/liquid_glass_toggle.dart';
import 'package:pocketllm_lite/features/chat/presentation/dialogs/report_response_dialog.dart';
import 'package:pocketllm_lite/services/report_sender.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _LoggingStorage extends StorageService {
  final List<(String, String)> logs = [];

  @override
  Future<void> logActivity(String action, String details) async {
    logs.add((action, details));
  }
}

class _FakeSender extends ReportSender {
  _FakeSender(this.results) : super(endpoint: Uri.https('reports.example'));
  final List<Completer<ReportSendResult>> results;
  final List<String> sent = [];

  @override
  Future<ReportSendResult> send(String text) {
    sent.add(text);
    return results[sent.length - 1].future;
  }
}

String _shown(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byKey(const Key('report-send-text')),
        matching: find.byType(Text),
      ),
    )
    .data!;

Future<_LoggingStorage> _open(
  WidgetTester tester, {
  String? prompt,
  ReportSender? sender,
}) async {
  final storage = _LoggingStorage();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        reportSenderProvider.overrideWithValue(sender),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => Center(
              child: FilledButton(
                onPressed: () => showReportResponseDialog(
                  context,
                  ref,
                  response: 'A harmful answer',
                  modelName: 'test-model',
                  prompt: prompt,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return storage;
}

void main() {
  testWidgets('explains that nothing is sent automatically', (tester) async {
    await _open(tester);
    expect(find.text('Report this response'), findsOneWidget);
    expect(
        find.textContaining('Nothing is sent automatically'), findsOneWidget);
    expect(find.text('Harmful or dangerous'), findsOneWidget);
    expect(find.text('Include my message'), findsNothing,
        reason: 'no prompt was available to include');
  });

  testWidgets('saving keeps a content-free line on the device only',
      (tester) async {
    final storage = await _open(tester, prompt: 'My question');
    await tester.tap(find.text('False or misleading'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save on this device'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save on this device'));
    await tester.pumpAndSettle();

    expect(storage.logs, hasLength(1));
    expect(storage.logs.single.$1, 'AI response report');
    expect(storage.logs.single.$2, contains('False or misleading'));
    expect(storage.logs.single.$2, isNot(contains('A harmful answer')));
    expect(find.text('Saved on this device only'), findsOneWidget);
  });

  testWidgets('offers to include the user message only on request',
      (tester) async {
    await _open(tester, prompt: 'My question');
    final toggle = find.text('Include my message');
    expect(toggle, findsOneWidget);
    expect(
        tester.widget<LiquidGlassToggle>(find.byType(LiquidGlassToggle)).value,
        isFalse);
  });

  testWidgets('without an address there is no Send button', (tester) async {
    await _open(tester);
    expect(find.text('Send report'), findsNothing);
    expect(find.text('Share report'), findsOneWidget);
  });

  testWidgets('sends exactly the shown text, the reply only when asked',
      (tester) async {
    final sender = _FakeSender([Completer()..complete(ReportSendResult.sent)]);
    final storage = await _open(tester, sender: sender);
    expect(_shown(tester), isNot(contains('A harmful answer')));
    expect(sender.sent, isEmpty);

    await tester.enterText(find.byType(TextField), 'It was rude');
    await tester.ensureVisible(find.byType(LiquidGlassToggle));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LiquidGlassToggle));
    await tester.pumpAndSettle();
    final shown = _shown(tester);
    expect(shown, contains('It was rude'));
    expect(shown, contains('AI reply:\nA harmful answer'));

    await tester.ensureVisible(find.text('Send report'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(sender.sent, [shown]);
    expect(find.text('Report sent. Thank you.'), findsOneWidget);
    expect(find.text('Report this response'), findsNothing);
    expect(storage.logs, hasLength(1));
  });

  testWidgets('a failed report stays, sends again only on a tap',
      (tester) async {
    final sender = _FakeSender([Completer(), Completer()]);
    final storage = await _open(tester, sender: sender);
    await tester.enterText(find.byType(TextField), 'Keep me');
    await tester.pump();
    await tester.ensureVisible(find.text('Send report'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pump();
    // A second tap while it is on its way does nothing.
    await tester.tap(find.text('Sending'), warnIfMissed: false);
    await tester.pump();
    expect(sender.sent, hasLength(1));

    sender.results.first.complete(ReportSendResult.offline);
    await tester.pumpAndSettle();
    expect(
      find.text('No connection. Your report is still here.'),
      findsOneWidget,
    );
    expect(_shown(tester), contains('Keep me'));
    expect(find.text('Share report'), findsOneWidget);
    expect(storage.logs, isEmpty);
    await tester.pump(const Duration(minutes: 1));
    expect(sender.sent, hasLength(1));

    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    sender.results.last.complete(ReportSendResult.sent);
    await tester.pumpAndSettle();
    expect(sender.sent, hasLength(2));
    expect(find.text('Report sent. Thank you.'), findsOneWidget);
  });
}
