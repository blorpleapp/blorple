import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'phone_control_provider.dart';
import 'services/blorple_link.dart';
import 'settings.dart';

enum BlorpleStatus { off, connecting, missing, old, ready }

typedef BlorpleState = ({BlorpleStatus status, List<BlorpleModel> models});

final blorpleLinkProvider = Provider<BlorpleLink>((ref) => BlorpleLink());

/// The connection to Blorple and the models that can run a task.
class BlorpleNotifier extends Notifier<BlorpleState> {
  static const _allowedKey = 'blorple_connected';

  @override
  BlorpleState build() => (status: BlorpleStatus.off, models: const []);

  void _show(BlorpleStatus status, [List<BlorpleModel> models = const []]) {
    if (ref.mounted) state = (status: status, models: models);
  }

  /// Connects again when Blorple allowed it before, so it asks nothing.
  Future<void> resume() async {
    if (ref.read(settingsProvider).getBool(_allowedKey) == true) {
      await connect();
    }
  }

  /// Connects if needed and reads the list of models again.
  Future<void> connect() async {
    if (state.status == BlorpleStatus.connecting) return;
    final link = ref.read(blorpleLinkProvider);
    // The list stays on screen while it is only read again.
    if (!link.isConnected) _show(BlorpleStatus.connecting);
    try {
      if (link.isConnected) {
        try {
          return _show(BlorpleStatus.ready, await link.models());
        } on BlorpleException {
          if (link.isConnected) rethrow;
          _show(BlorpleStatus.connecting);
        }
      }
      final result = await link.connect();
      await ref
          .read(settingsProvider)
          .setBool(_allowedKey, result == LinkResult.ok);
      switch (result) {
        case LinkResult.ok:
          _show(BlorpleStatus.ready, await link.models());
        case LinkResult.missing:
          _show(BlorpleStatus.missing);
        case LinkResult.old:
          _show(BlorpleStatus.old);
        case LinkResult.denied:
          _show(BlorpleStatus.off);
      }
    } on BlorpleException {
      _show(BlorpleStatus.off);
    } on MissingPluginException {
      _show(BlorpleStatus.missing); // not Android
    }
  }
}

final blorpleProvider =
    NotifierProvider<BlorpleNotifier, BlorpleState>(BlorpleNotifier.new);

/// The model that runs the next task: the one picked here, or the one the chat
/// in Blorple uses.
final phoneModelProvider = Provider<BlorpleModel?>((ref) {
  final models = ref.watch(blorpleProvider.select((s) => s.models));
  final wanted = ref.watch(phoneControlProvider.select((s) => s.modelId));
  return modelFor(wanted, models);
});

BlorpleModel? modelFor(String? wanted, List<BlorpleModel> models) =>
    models.where((m) => m.id == wanted).firstOrNull ??
    models.where((m) => m.selected).firstOrNull ??
    models.firstOrNull;
