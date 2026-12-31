import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/services/ollama_service.dart';

void main() {
  const home = 'http://192.168.1.20:11434';

  Future<OllamaAddressCheck> ask(
    Future<http.Response> Function(http.Request) reply, [
    String url = home,
  ]) =>
      OllamaService(client: MockClient(reply)).checkAddress(url);

  Future<OllamaAddressProblem?> problemOf(int status, String body) async =>
      (await ask((_) async => http.Response(body, status))).problem;

  test('Ollama answers, also when the address ends in a slash', () async {
    final asked = <String>[];
    for (final url in [home, '$home/ ']) {
      final check = await ask(
        (request) async {
          asked.add('${request.url}');
          return http.Response('{"models":[{},{}]}', 200);
        },
        url,
      );
      expect(check.problem, isNull);
      expect(check.models, 2);
    }
    expect(asked, ['$home/api/tags', '$home/api/tags']);
  });

  test('a saved address with a slash is used without it', () {
    expect(OllamaService(savedBaseUrl: () => '$home/').baseUrl, home);
  });

  test('another server is not Ollama', () async {
    expect(await problemOf(200, '<html>'), OllamaAddressProblem.notOllama);
    expect(await problemOf(200, '[]'), OllamaAddressProblem.notOllama);
    expect(await problemOf(404, 'Not found'), OllamaAddressProblem.notOllama);
  });

  test('a server behind a key says so', () async {
    expect(await problemOf(401, ''), OllamaAddressProblem.needsKey);
    expect(await problemOf(403, ''), OllamaAddressProblem.needsKey);
  });

  test('nobody there', () async {
    final check = await ask((_) => throw const SocketException('refused'));
    expect(check.problem, OllamaAddressProblem.noAnswer);
    expect(check.mayAnswerLater, isTrue);
    expect(await problemOf(502, ''), OllamaAddressProblem.noAnswer);
  });

  testWidgets('silence ends after a few seconds', (tester) async {
    OllamaAddressCheck? check;
    unawaited(
      ask((_) => Completer<http.Response>().future).then((c) => check = c),
    );
    await tester.pump(AppConstants.ollamaAddressCheckTimeout);
    await tester.pump();
    expect(check?.problem, OllamaAddressProblem.noAnswer);
  });

  test('plain http to the internet is not tried', () async {
    var sent = false;
    final check = await ask(
      (_) async {
        sent = true;
        return http.Response('{"models":[]}', 200);
      },
      'http://example.com:11434',
    );
    expect(check.problem, OllamaAddressProblem.notAllowed);
    expect(check.mayAnswerLater, isFalse);
    expect(sent, isFalse);
  });
}
