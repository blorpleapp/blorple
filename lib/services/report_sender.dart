import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/build_config.dart';
import 'network_gateway.dart';
import 'network_policy_service.dart';

/// How sending a report ended. [message] is shown as it is, and never names an
/// address or a server error.
enum ReportSendResult {
  sent('Report sent. Thank you.'),
  strictOffline('Strict Offline is on, so nothing was sent.'),
  offline('No connection. Your report is still here.'),
  tooMany('Too many reports right now. Try again in a few minutes.'),
  failed('Could not send. Your report is still here.');

  const ReportSendResult(this.message);
  final String message;
}

/// Sends the text of a report to the Blorple developer, once per tap.
///
/// The body is that text and nothing else: no device or account id, no app
/// data and no headers of our own. Never retries by itself.
class ReportSender {
  ReportSender({
    required this.endpoint,
    http.Client? client,
    NetworkPolicyService? policy,
    this.timeout = const Duration(seconds: 15),
  }) : _gateway = NetworkGateway(client: client, policy: policy);

  /// Null while no address is built in; the app then only offers sharing.
  /// [NetworkGateway] refuses plain http outside the local network.
  static ReportSender? fromBuild() {
    final uri = Uri.tryParse(BuildConfig.reportEndpoint);
    if (uri == null || uri.host.isEmpty) return null;
    return ReportSender(endpoint: uri);
  }

  final Uri endpoint;
  final Duration timeout;
  final NetworkGateway _gateway;

  Future<ReportSendResult> send(String text) async {
    try {
      final response = await _gateway
          .post(
            endpoint,
            purpose: ConnectionPurpose.responseReport,
            trigger: 'report_send_button',
            infoSent: 'The report text shown before sending',
            headers: const {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode({'report': text}),
          )
          .timeout(timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ReportSendResult.sent;
      }
      return response.statusCode == 429
          ? ReportSendResult.tooMany
          : ReportSendResult.failed;
    } on StrictOfflineError {
      return ReportSendResult.strictOffline;
    } on TimeoutException {
      return ReportSendResult.failed;
    } on http.ClientException {
      return ReportSendResult.offline;
    } catch (_) {
      return ReportSendResult.failed;
    }
  }

  void close() => _gateway.close();
}
