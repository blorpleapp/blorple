import 'package:flutter/services.dart';

/// Requests and releases platform audio focus during TTS playback and notifies
/// callers when another app takes audio focus away (for example an incoming
/// phone call or media player).
abstract class AudioFocusBridge {
  /// Registers [onFocusLost] to run whenever audio focus is lost.
  void setFocusLostHandler(void Function() onFocusLost);

  /// Requests transient speech audio focus. Best-effort; never throws on
  /// platforms without the channel.
  Future<bool> requestFocus();

  /// Releases audio focus when speech finishes or stops.
  Future<void> abandonFocus();

  void dispose();
}

class MethodChannelAudioFocusBridge implements AudioFocusBridge {
  static const MethodChannel _channel =
      MethodChannel('pocketllm_lite/audio_focus');

  void Function()? _onFocusLost;
  bool _handlerRegistered = false;

  @override
  void setFocusLostHandler(void Function() onFocusLost) {
    _onFocusLost = onFocusLost;
    if (!_handlerRegistered) {
      _handlerRegistered = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onFocusLost') {
          _onFocusLost?.call();
        }
      });
    }
  }

  @override
  Future<bool> requestFocus() async {
    try {
      final granted = await _channel.invokeMethod<bool>('request');
      return granted ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    } catch (_) {
      return true;
    }
  }

  @override
  Future<void> abandonFocus() async {
    try {
      await _channel.invokeMethod<void>('abandon');
    } on MissingPluginException {
      // Non-Android / unit tests.
    } on PlatformException {
      // Ignore release failures.
    } catch (_) {
      // Ignore release failures.
    }
  }

  @override
  void dispose() {
    _onFocusLost = null;
    if (_handlerRegistered) {
      _channel.setMethodCallHandler(null);
      _handlerRegistered = false;
    }
  }
}
