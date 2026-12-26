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
