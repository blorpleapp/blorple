import 'package:flutter/services.dart';

/// Opens another app's own screen for something the model asked for. Every
/// method only opens that screen with the values filled in; the person still
/// finishes the action there (presses call, saves the alarm).
abstract class IntentActionService {
  /// Opens the clock app's timer screen. Returns false when no app handles it.
  Future<bool> setTimer({required int seconds, String label = ''});

  Future<bool> setAlarm({
    required int hour,
    required int minute,
    String label = '',
  });

  Future<bool> openMap(String query);

  /// Opens the dialer with [number] typed in. It never places the call.
  Future<bool> dial(String number);

  /// Every app with a launcher icon: package to name. Stays on the phone.
  Future<Map<String, String>> apps();

  /// Opens the app, on the results for [search] if it takes searches.
  Future<AppOpened> openApp(
    String package, {
    String search = '',
  });
}

/// What an app did when it was opened. [opened] with a search asked for means
/// the app takes no searches from other apps.
enum AppOpened { searched, opened, none }

String _plain(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[\s\-_.]+'), '');

/// Whether [label] and [name] may mean the same app.
bool appNameIsNear(String label, String name) {
  final a = _plain(label);
  final b = _plain(name);
  return b.isNotEmpty && a.isNotEmpty && (a.contains(b) || b.contains(a));
}

/// The one app [name] can mean, or null when there is none or several.
String? findApp(String name, Map<String, String> apps) {
  final wanted = _plain(name);
  if (wanted.isEmpty) return null;
  for (final matches in <bool Function(String label)>[
    (label) => _plain(label) == wanted,
    (label) => _plain(label).contains(wanted),
    // "Google Maps" is the app called Maps, not the one called Google.
    (label) => _plain(label).isNotEmpty && wanted.endsWith(_plain(label)),
    (label) => appNameIsNear(label, name),
  ]) {
    final found = [
      for (final app in apps.entries)
        if (matches(app.value)) app.key,
    ];
    if (found.isNotEmpty) return found.length == 1 ? found.single : null;
  }
  return null;
}

class PlatformIntentActionService implements IntentActionService {
  static const _channel = MethodChannel('pocketllm_lite/intents');

  Future<bool> _call(String method, Map<String, Object?> args) async {
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } on MissingPluginException {
      return false; // not Android
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> setTimer({required int seconds, String label = ''}) =>
      _call('setTimer', {'seconds': seconds, 'label': label});

  @override
  Future<bool> setAlarm({
    required int hour,
    required int minute,
    String label = '',
  }) =>
      _call('setAlarm', {'hour': hour, 'minute': minute, 'label': label});

  @override
  Future<bool> openMap(String query) => _call('openMap', {'query': query});

  @override
  Future<bool> dial(String number) => _call('dial', {'number': number});

  @override
  Future<Map<String, String>> apps() async {
    try {
      final list = await _channel.invokeListMethod<Object?>('apps') ?? const [];
      return {
        for (final app in list.cast<Map<Object?, Object?>>())
          app['package']! as String: app['label']! as String,
      };
    } on MissingPluginException {
      return const {}; // not Android
    }
  }

  @override
  Future<AppOpened> openApp(
    String package, {
    String search = '',
  }) async {
    final outcome = await _channel.invokeMethod<String>('openApp', {
      'package': package,
      'search': search,
    });
    return AppOpened.values.asNameMap()[outcome] ?? AppOpened.none;
  }
}

/// Which model-callable tools open other apps. They are off until the person
/// turns each one on in Settings, and each use still asks for confirmation.
class IntentToolCatalog {
  static const setTimer = 'set_timer';
  static const setAlarm = 'set_alarm';
  static const searchMaps = 'search_maps';
  static const dialNumber = 'dial_number';
  static const openApp = 'open_app';

  static const names = {setTimer, setAlarm, searchMaps, dialNumber, openApp};

  static const descriptions = {
    setTimer: 'Open the clock app with a timer ready to start.',
    setAlarm: 'Open the clock app with an alarm ready to save.',
    searchMaps: 'Open your maps app searching for a place.',
    dialNumber: 'Open the phone dialer with a number typed in. It never '
        'places the call.',
    openApp: 'Open an app and search for something in it.',
  };

  static const titles = {
    setTimer: 'Set a timer',
    setAlarm: 'Set an alarm',
    searchMaps: 'Search maps',
    dialNumber: 'Dial a number',
    openApp: 'Open an app',
  };
}
