import 'dart:convert';

enum PhoneActionType {
  tap,
  hold,
  type,
  scroll,
  open,
  back,
  home,
  wait,
  ask,
  done;

  /// Needs a control on the screen.
  bool get needsElement =>
      this == PhoneActionType.tap ||
      this == PhoneActionType.hold ||
      this == PhoneActionType.type;
}

/// One thing the model wants to do.
class PhoneAction {
  const PhoneAction(
    this.type, {
    this.element,
    this.text = '',
    this.enter = false,
    this.direction = 'down',
    this.search = '',
    this.play = false,
  });

  final PhoneActionType type;
  final int? element;

  /// Text to type, the app to open, a question, or the final answer.
  final String text;
  final bool enter;
  final String direction;

  /// With `open`: what to search for in the app, or to play.
  final String search;
  final bool play;

  @override
  String toString() => [
        type.name,
        if (element != null) '[$element]',
        if (type == PhoneActionType.scroll) direction,
        if (text.isNotEmpty) '"$text"',
        if (search.isNotEmpty) play ? 'play "$search"' : 'search "$search"',
        if (enter) '+ enter',
      ].join(' ');
}

/// A model's reply: a short line for the user and the next actions.
class PhonePlan {
  const PhonePlan(this.say, this.actions);

  final String say;
  final List<PhoneAction> actions;

  /// More than this and the plan outruns what the model has seen.
  static const maxActions = 4;

  static const jsonSchema = {
    'type': 'json_schema',
    'json_schema': {
      'name': 'phone_plan',
      'strict': true,
      'schema': {
        'type': 'object',
        'properties': {
          'say': {'type': 'string'},
          'actions': {
            'type': 'array',
            'minItems': 1,
            'maxItems': maxActions,
            'items': {
              'type': 'object',
              'properties': {
                'do': {
                  'type': 'string',
                  'enum': [
                    'tap',
                    'hold',
                    'type',
                    'scroll',
                    'open',
                    'back',
                    'home',
                    'wait',
                    'ask',
                    'done',
                  ],
                },
                'on': {'type': 'integer'},
                'text': {'type': 'string'},
                'enter': {'type': 'boolean'},
                'search': {'type': 'string'},
                'play': {'type': 'boolean'},
                'direction': {
                  'type': 'string',
                  'enum': ['up', 'down', 'left', 'right'],
                },
              },
              'required': ['do'],
            },
          },
        },
        'required': ['say', 'actions'],
      },
    },
  };

  /// Reads a reply. Throws [FormatException] with a reason the model can use.
  static PhonePlan parse(String reply) {
    final text = reply.replaceAll(
      RegExp(r'<think>.*?(</think>|$)', dotAll: true),
      '',
    );
    for (final candidate in _objects(text)) {
      final Object? json;
      try {
        json = jsonDecode(candidate);
      } on FormatException {
        continue;
      }
      if (json is! Map<String, dynamic>) continue;
      final list = json['actions'];
      final raw = list is List
          ? list
          : json['do'] is String
              ? [json]
              : null;
      if (raw == null) continue;
      if (raw.isEmpty) throw const FormatException('"actions" was empty.');
      return PhonePlan(
        json['say'] is String ? (json['say'] as String).trim() : '',
        [for (final item in raw.take(maxActions)) _action(item)],
      );
    }
    throw const FormatException('The reply was not the JSON object asked for.');
  }

  static PhoneAction _action(Object? item) {
    if (item is! Map) {
      throw const FormatException('An action was not an object.');
    }
    final type = PhoneActionType.values
        .where((t) => t.name == item['do'].toString().toLowerCase())
        .firstOrNull;
    if (type == null) throw FormatException('Unknown action "${item['do']}".');
    final on = item['on'];
    final element = on is num ? on.toInt() : int.tryParse('$on');
    if (type.needsElement && element == null) {
      throw FormatException('"${type.name}" needs "on", the control number.');
    }
    final text = item['text']?.toString() ?? item['app']?.toString() ?? '';
    if (type == PhoneActionType.open && text.trim().isEmpty) {
      throw const FormatException('"open" needs "text", the app name.');
    }
    final direction = item['direction'];
    return PhoneAction(
      type,
      element: element,
      text: type == PhoneActionType.type ? text : text.trim(),
      enter: item['enter'] == true,
      search: item['search']?.toString().trim() ?? '',
      play: item['play'] == true,
      direction: const {'up', 'down', 'left', 'right'}.contains(direction)
          ? direction as String
          : 'down',
    );
  }

  /// Every top-level `{...}` in [text], ignoring braces inside strings.
  static Iterable<String> _objects(String text) sync* {
    var depth = 0;
    var start = 0;
    var inString = false;
    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (inString) {
        if (c == r'\') {
          i++;
        } else if (c == '"') {
          inString = false;
        }
      } else if (c == '"' && depth > 0) {
        inString = true;
      } else if (c == '{') {
        if (depth++ == 0) start = i;
      } else if (c == '}' && depth > 0 && --depth == 0) {
        yield text.substring(start, i + 1);
      }
    }
  }
}
