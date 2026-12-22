import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers.dart';
import '../domain/usage_models.dart';
import '../services/bridge_client.dart';
import 'code_providers.dart';

enum CodeUsageProblem { bridgeTooOld, unreachable }

class CodeUsageState {
  const CodeUsageState({
    this.snapshot,
    this.loading = false,
    this.problem,
    this.offline = false,
  });

  /// The last reading, kept on screen while a new one loads or fails.
  final CodeUsageSnapshot? snapshot;
  final bool loading;
  final CodeUsageProblem? problem;

  /// Strict Offline Mode is on, so plan limits were not asked for.
  final bool offline;
}

/// Usage of the coding agents on one device, saved on the phone so the page
/// opens with the last reading.
class CodeUsageNotifier extends Notifier<CodeUsageState> {
  CodeUsageNotifier(this.deviceId);

  final String deviceId;

  Map<String, dynamic>? _limits;
  Map<String, dynamic>? _tokens;

  String get _key => '${AppConstants.codeUsagePrefixKey}$deviceId';

  bool get _strictOffline =>
      ref.read(storageServiceProvider).getSetting(
            AppConstants.strictOfflineModeKey,
            defaultValue: false,
          ) ==
      true;

  @override
  CodeUsageState build() {
    final raw = ref.read(storageServiceProvider).getSetting(_key);
    if (raw is String) {
      try {
        final saved = jsonDecode(raw) as Map<String, dynamic>;
        _limits = saved['limits'] as Map<String, dynamic>?;
        _tokens = saved['tokens'] as Map<String, dynamic>?;
      } catch (_) {
        // An unreadable save is the same as none: the next reading replaces it.
      }
    }
    return CodeUsageState(snapshot: _snapshot, offline: _strictOffline);
  }

  CodeUsageSnapshot? get _snapshot => _limits == null && _tokens == null
      ? null
      : CodeUsageSnapshot.fromReplies(limits: _limits, tokens: _tokens);

  Future<void> refresh({bool force = false}) async {
    if (state.loading) return;
    final offline = _strictOffline;
    final device = ref
        .read(codeDevicesProvider)
        .devices
        .where((d) => d.id == deviceId)
        .firstOrNull;
    if (device == null) return;
    state = CodeUsageState(
      snapshot: state.snapshot,
      loading: true,
      offline: offline,
    );

    CodeUsageProblem? problem;
    void failed(Object error) {
      problem = error is BridgeException && error.statusCode == 404
          ? CodeUsageProblem.bridgeTooOld
          : problem ?? CodeUsageProblem.unreachable;
    }

    // Each half shows as soon as it arrives.
    void show() {
      if (!ref.mounted) return;
      state = CodeUsageState(
        snapshot: _snapshot,
        loading: true,
        offline: offline,
      );
    }

    try {
      final token =
          await ref.read(codeDevicesProvider.notifier).tokenForDevice(deviceId);
      if (token == null || token.isEmpty) {
        throw const BridgeException('Device token missing.');
      }
      final client = ref.read(localBridgeClientProvider);
      Future<void> read(
        Future<Map<String, dynamic>> reply,
        void Function(Map<String, dynamic>) keep,
      ) async {
        try {
          keep(await reply);
          show();
        } catch (error) {
          failed(error);
        }
      }

      await Future.wait([
        if (!offline)
          read(
            client.getUsageLimits(device: device, token: token, refresh: force),
            (reply) => _limits = reply,
          ),
        read(
          client.getUsageTokens(
            device: device,
            token: token,
            utcOffset: DateTime.now().timeZoneOffset,
          ),
          (reply) => _tokens = reply,
        ),
      ]);
    } catch (error) {
      failed(error);
    }
    if (!ref.mounted) return;
    state = CodeUsageState(
      snapshot: _snapshot,
      problem: problem,
      offline: offline,
    );
    if (_limits != null || _tokens != null) {
      await ref.read(storageServiceProvider).saveSetting(
            _key,
            jsonEncode({'limits': _limits, 'tokens': _tokens}),
          );
    }
  }
}

final codeUsageProvider =
    NotifierProvider.family<CodeUsageNotifier, CodeUsageState, String>(
  CodeUsageNotifier.new,
);
