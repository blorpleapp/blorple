import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/remote_provider_registry.dart';
import 'package:pocketllm_lite/services/response_report.dart';

void main() {
  final created = DateTime.utc(2026, 11, 26, 12, 30);

  test('share text contains only what the user chose to include', () {
    final report = ResponseReport(
      reason: ResponseReportReason.harmful,
      response: 'The model said this.',
      modelName: 'qwen3-0.6b',
      createdAt: created,
      note: 'It gave unsafe advice.',
    );
    final text = report.toShareText();
    expect(text, contains('Reason: Harmful or dangerous'));
    expect(text, contains('Model: qwen3-0.6b'));
    expect(text, contains('2026-11-26T12:30:00.000Z'));
    expect(text, contains('It gave unsafe advice.'));
    expect(text, contains('The model said this.'));
    expect(text, isNot(contains('Prompt:')),
        reason: 'the prompt is only included on request');
  });

  test('the prompt is included only when provided', () {
    final report = ResponseReport(
      reason: ResponseReportReason.misleading,
      response: 'Answer',
      modelName: '',
      createdAt: created,
      prompt: 'Question',
    );
    final text = report.toShareText();
    expect(text, contains('Prompt:\nQuestion'));
    expect(text, contains('Model: unknown'));
  });

  test('the log summary never contains the response text', () {
    final report = ResponseReport(
      reason: ResponseReportReason.privacy,
      response: 'secret content that must not be logged',
      modelName: 'm',
      createdAt: created,
    );
    final summary = report.toLogSummary();
    expect(summary, isNot(contains('secret')));
    expect(summary, contains('Reveals personal information'));
  });

  test('every reason has a readable label', () {
    for (final reason in ResponseReportReason.values) {
      expect(reason.label, isNotEmpty);
    }
  });

  group('the text that is sent', () {
    String sent(
      String response, {
      String model = 'm',
      String note = '',
      bool include = true,
    }) =>
        ResponseReport(
          reason: ResponseReportReason.harmful,
          response: response,
          modelName: model,
          createdAt: created,
          note: note,
        ).toSendText(includeResponse: include);

    test('has no reply unless asked, and no time', () {
      final text = sent('The reply', note: 'Unsafe', include: false);
      expect(text,
          'Reason: Harmful or dangerous\nModel: m\n\nIn my words:\nUnsafe');
      expect(sent('The reply'), endsWith('\n\nAI reply:\nThe reply'));
    });

    test('names the model without the provider or folder', () {
      final remote =
          RemoteProviderConfig.encodeSelection('annas-home-server', 'qwen3:8b');
      expect(sent('x', model: remote), contains('Model: qwen3:8b\n'));
      expect(
        sent('x', model: '/data/user/0/app/models/anna/Qwen3-Q4.gguf'),
        contains('Model: Qwen3-Q4.gguf\n'),
      );
      expect(sent('x', model: ''), contains('Model: unknown\n'));
    });

    test('hides keys, mail and addresses of the own network', () {
      for (final secret in [
        'http://192.168.1.20:11434/api/chat',
        '192.168.1.20:11434',
        '10.0.0.5',
        'http://desktop:11434',
        'nas.local:8080',
        'pc.tail1234.ts.net',
        'http://localhost:8080/v1',
        'https://anna:pw1@example.com/x',
        'anna.b+x@mail.example.com',
        'sk-abcdef123456',
      ]) {
        final text = sent('Failed at $secret, sorry', note: 'See $secret.');
        expect(text, isNot(contains(secret)), reason: secret);
        expect(text, contains('sorry'), reason: secret);
      }
    });

    test('leaves public links and version numbers alone', () {
      const reply = 'See https://example.org/a?b=1 and version 1.2.3 of it.';
      expect(sent(reply), contains(reply));
    });

    test('shortens a very long reply', () {
      final text = sent('\u{1F600}' * 7000);
      expect(text, endsWith('[shortened]'));
      expect(text.runes.length, lessThan(6100));
    });
  });
}
