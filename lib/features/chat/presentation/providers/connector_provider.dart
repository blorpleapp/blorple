import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../services/mcp_client_service.dart';
import '../../../../services/mcp_oauth_service.dart';

/// Connects MCP servers, sending the user to the service's sign-in page when
/// it asks for one. The state is the id of the server being connected.
class ConnectorController extends Notifier<String?> {
  Completer<void>? _cancel;

  @override
  String? build() {
    ref.onDispose(cancel);
    return null;
  }

  void cancel() {
    final pending = _cancel;
    if (pending != null && !pending.isCompleted) pending.complete();
  }

  /// Saves [config] with its tools. A typed [token] replaces the sign-in.
  Future<McpToolServerConfig> connect(
    McpToolServerConfig config, {
    String? token,
  }) async {
    cancel();
    final cancelled = _cancel = Completer<void>();
    state = config.id;
    final registry = ref.read(mcpToolRegistryProvider);
    Future<McpToolServerConfig> discover() => registry.discoverAndSync(
          config,
          authToken: token,
          toolService: ref.read(toolCallingServiceProvider),
        );
    try {
      try {
        return await discover();
      } on McpClientException catch (error) {
        if (!error.needsSignIn || token != null) rethrow;
      }
      final browser = ref.read(externalNavigationServiceProvider);
      final grant = await registry.oauth.signIn(
        config.url,
        openBrowser: (page) => browser.openHttpUrl(
          page,
          trigger: 'mcp_sign_in',
          preferInAppBrowser: true,
        ),
        waitForForeground: _appInFront,
        cancel: cancelled.future,
      );
      await registry.oauth.save(config.id, grant);
      return await discover();
    } finally {
      if (identical(_cancel, cancelled)) {
        _cancel = null;
        if (ref.mounted) state = null;
      }
    }
  }

  /// Starts an approved program on its device and saves its tools.
  Future<McpToolServerConfig> connectProgram(
    McpToolServerConfig config, {
    Map<String, String>? environment,
  }) async {
    cancel();
    state = config.id;
    try {
      return await ref.read(mcpToolRegistryProvider).connectProgram(
            config,
            environment: environment,
            toolService: ref.read(toolCallingServiceProvider),
          );
    } finally {
      if (ref.mounted && state == config.id) state = null;
    }
  }

  static Future<void> _appInFront() async {
    final now = WidgetsBinding.instance.lifecycleState;
    if (now == null || now == AppLifecycleState.resumed) return;
    final resumed = Completer<void>();
    final listener = AppLifecycleListener(
      onResume: () {
        if (!resumed.isCompleted) resumed.complete();
      },
    );
    try {
      await resumed.future.timeout(const Duration(seconds: 90));
    } on TimeoutException {
      // Try anyway: the exchange reports its own error.
    } finally {
      listener.dispose();
    }
    // Android opens the network again a moment after the app is back.
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }
}

final connectorControllerProvider =
    NotifierProvider<ConnectorController, String?>(ConnectorController.new);

/// One plain sentence for a failed connection.
String connectorErrorText(Object error) {
  if (error is TimeoutException) return 'Connection timed out.';
  var text = switch (error) {
    McpClientException(:final message) => message,
    McpOAuthException(:final message) => message,
    _ => '$error',
  };
  for (final prefix in const [
    'Exception: ',
    'ClientException: ',
    'SocketException: ',
  ]) {
    if (text.startsWith(prefix)) text = text.substring(prefix.length);
  }
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty) return 'Could not connect to server.';
  return text.length <= 140 ? text : '${text.substring(0, 137)}…';
}
