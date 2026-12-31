import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/core/constants/app_constants.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/report_sender.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _Settings extends StorageService {
  _Settings({this.strictOffline = false});
  final bool strictOffline;

  @override
  dynamic getSetting(String key, {dynamic defaultValue}) =>
      key == AppConstants.strictOfflineModeKey ? strictOffline : defaultValue;

  @override
  Future<void> saveSetting(String key, dynamic value) async {}
}

void main() {
  ReportSender sender(
    MockClientHandler handler, {
    bool strictOffline = false,
    Duration timeout = const Duration(seconds: 5),
  }) =>
      ReportSender(
        endpoint: Uri.parse('https://reports.example/api'),
        client: MockClient(handler),
        policy: NetworkPolicyService.test()
          ..init(_Settings(strictOffline: strictOffline)),
        timeout: timeout,
      );

  test('sends the shown text and nothing else', () async {
    http.Request? seen;
    final result = await sender((request) async {
      seen = request;
      return http.Response('', 204);
    }).send('Reason: Something else\nModel: m');
    expect(result, ReportSendResult.sent);
    expect(jsonDecode(seen!.body), {
      'report': 'Reason: Something else\nModel: m',
    });
    expect(seen!.headers.keys.map((k) => k.toLowerCase()), ['content-type']);
    expect(seen!.url.hasQuery, isFalse);
  });

  test('Strict Offline sends nothing', () async {
    var calls = 0;
    final result = await sender(
      (_) async {
        calls++;
        return http.Response('', 204);
      },
      strictOffline: true,
    ).send('x');
    expect(result, ReportSendResult.strictOffline);
    expect(calls, 0);
  });

  test('says why it failed, once per tap', () async {
    var calls = 0;
    Future<ReportSendResult> status(int code) => sender((_) async {
          calls++;
          return http.Response('internal address 10.0.0.1', code);
        }).send('x');
    expect(await status(500), ReportSendResult.failed);
    expect(await status(302), ReportSendResult.failed);
    expect(await status(429), ReportSendResult.tooMany);
    expect(calls, 3);
    expect(
      await sender((_) => throw http.ClientException('no route')).send('x'),
      ReportSendResult.offline,
    );
    expect(
      await sender(
        (_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 20),
      ).send('x'),
      ReportSendResult.failed,
    );
  });

  test('without an address in the build there is no sender', () {
    expect(ReportSender.fromBuild(), isNull);
  });
}
