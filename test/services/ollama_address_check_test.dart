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

  test('Ollama answers, also when the address ends in a slash', () async {
    final asked = <String>[];
    Future<http.Response> reply(http.Request request) async {
      asked.add('${request.url}');
      return http.Response('{"models":[]}', 200);
    }

    expect(await ask(reply), OllamaAddressCheck.answers);
    expect(await ask(reply, '$home/ '), OllamaAddressCheck.answers);
    expect(asked, ['$home/api/tags', '$home/api/tags']);
  });

  test('a saved address with a slash is used without it', () {
    expect(OllamaService(savedBaseUrl: () => '$home/').baseUrl, home);
  });

  test('another server is not Ollama', () async {
    expect(
      await ask((_) async => http.Response('<html>', 200)),
      OllamaAddressCheck.notOllama,
    );
    expect(
      await ask((_) async => http.Response('Not found', 404)),
      OllamaAddressCheck.notOllama,
    );
  });

  test('nobody there', () async {
    expect(
      await ask((_) => throw const SocketException('refused')),
      OllamaAddressCheck.noAnswer,
    );
  });

  testWidgets('silence ends after a few seconds', (tester) async {
    OllamaAddressCheck? result;
    unawaited(
      ask((_) => Completer<http.Response>().future).then((r) => result = r),
    );
    await tester.pump(AppConstants.ollamaAddressCheckTimeout);
    await tester.pump();
    expect(result, OllamaAddressCheck.noAnswer);
  });

  test('plain http to the internet is not tried', () async {
    var sent = false;
    final result = await ask(
      (_) async {
        sent = true;
        return http.Response('{"models":[]}', 200);
      },
      'http://example.com:11434',
    );
    expect(result, OllamaAddressCheck.notAllowed);
    expect(sent, isFalse);
  });
}
