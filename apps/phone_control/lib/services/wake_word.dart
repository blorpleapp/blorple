import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How a recording for the wake word went.
enum WakeRecording { ok, quiet, short, different, busy }

typedef WakeState = ({
  bool on,
  bool trained,
  String words,

  /// How readily it reacts: -1, 0 or 1.
  int ease,
  bool whenLocked,
});

/// The wake word. Listening and comparing happen on the Android side, so that
/// they go on while this app is closed.
class WakeWord extends AsyncNotifier<WakeState> {
  static const _channel = MethodChannel('blorple_control/wake');

  /// How often the user says it during the setup.
  static const recordings = 5;

  @override
  Future<WakeState> build() => _ask('state');

  Future<WakeState> _ask(String method, [Map<String, Object?>? what]) async {
    final Map<String, Object?>? state;
    try {
      state = await _channel.invokeMapMethod<String, Object?>(method, what);
    } on MissingPluginException {
      return _read(const {}); // not Android
    }
    return _read(state ?? const {});
  }

  static WakeState _read(Map<String, Object?> state) => (
        on: state['on'] as bool? ?? false,
        trained: state['trained'] as bool? ?? false,
        words: state['words'] as String? ?? 'Hello Blorple',
        ease: state['ease'] as int? ?? 0,
        whenLocked: state['whenLocked'] as bool? ?? true,
      );

  Future<void> change({bool? on, int? ease, bool? whenLocked}) async =>
      state = AsyncData(
        await _ask('set', {
          if (on != null) 'on': on,
          if (ease != null) 'ease': ease,
          if (whenLocked != null) 'whenLocked': whenLocked,
        }),
      );

  /// Asks for the microphone, if Android has not allowed it yet.
  Future<bool> allow() async =>
      await _channel.invokeMethod<bool>('allow') ?? false;

  Future<void> begin() => _channel.invokeMethod('begin');

  /// Waits for the user to say it once. [count] recordings are good so far.
  Future<({WakeRecording outcome, int count})> record() async {
    final answer =
        await _channel.invokeMapMethod<String, Object?>('record') ?? const {};
    return (
      outcome: WakeRecording.values.asNameMap()[answer['outcome']] ??
          WakeRecording.busy,
      count: answer['count'] as int? ?? 0,
    );
  }

  Future<void> learn(String words) async =>
      state = AsyncData(await _ask('learn', {'words': words}));

  /// Ends the setup without learning anything.
  Future<void> leave() => _channel.invokeMethod('leave');
}

final wakeWordProvider =
    AsyncNotifierProvider<WakeWord, WakeState>(WakeWord.new);
