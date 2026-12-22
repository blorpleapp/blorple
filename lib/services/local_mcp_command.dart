import 'dart:convert';

/// How to start an MCP server that runs as a program on a paired device.
class LocalMcpCommand {
  const LocalMcpCommand({
    required this.program,
    this.arguments = const [],
    this.environment = const {},
    this.name,
  });

  final String program;
  final List<String> arguments;
  final Map<String, String> environment;

  /// The name given in a pasted `mcpServers` config.
  final String? name;

  List<String> get parts => [program, ...arguments];

  /// Reads a command line, or the `mcpServers` JSON most servers print in
  /// their README. Throws a [FormatException] that can be shown as it is.
  factory LocalMcpCommand.parse(String text) {
    final trimmed = text.trim();
    if (trimmed.startsWith('{')) return _fromJson(trimmed);
    final parts = splitCommandLine(trimmed);
    if (parts.isEmpty) throw const FormatException('Enter a command.');
    return LocalMcpCommand(program: parts.first, arguments: parts.sublist(1));
  }

  static LocalMcpCommand _fromJson(String text) {
    Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const FormatException('This JSON is not complete.');
    }
    String? name;
    if (json case {'mcpServers': final Map servers}) json = servers;
    if (json is Map && json['command'] == null) {
      if (json.length != 1) {
        throw const FormatException('Paste one server at a time.');
      }
      name = '${json.keys.single}';
      json = json.values.single;
    }
    if (json is! Map || json['command'] is! String) {
      throw const FormatException('This JSON has no command.');
    }
    final arguments = json['args'] ?? const [];
    final environment = json['env'] ?? const {};
    if (arguments is! List || environment is! Map) {
      throw const FormatException('This JSON is not a server config.');
    }
    return LocalMcpCommand(
      name: name,
      program: (json['command'] as String).trim(),
      arguments: [for (final value in arguments) '$value'],
      environment: {
        for (final entry in environment.entries)
          '${entry.key}': '${entry.value}',
      },
    );
  }

  /// `NAME=value` on each line.
  static Map<String, String> parseEnvironment(String text) {
    final out = <String, String>{};
    for (final raw in const LineSplitter().convert(text)) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final equals = line.indexOf('=');
      if (equals < 1) {
        throw const FormatException('Write each variable as NAME=value.');
      }
      out[line.substring(0, equals).trim()] = line.substring(equals + 1).trim();
    }
    return out;
  }

  /// Splits like a shell does, but runs nothing: no variables, no pipes.
  static List<String> splitCommandLine(String text) {
    final parts = <String>[];
    var current = StringBuffer();
    var started = false;
    String? quote;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (quote != null) {
        if (char == quote) {
          quote = null;
        } else if (char == r'\' &&
            quote == '"' &&
            i + 1 < text.length &&
            (text[i + 1] == '"' || text[i + 1] == r'\')) {
          current.write(text[++i]);
        } else {
          current.write(char);
        }
      } else if (char == '"' || char == "'") {
        quote = char;
        started = true;
      } else if (char.trim().isEmpty) {
        if (started) parts.add(current.toString());
        current = StringBuffer();
        started = false;
      } else {
        current.write(char);
        started = true;
      }
    }
    if (quote != null) throw const FormatException('A quote is not closed.');
    if (started) parts.add(current.toString());
    return parts;
  }

  /// The inverse of [splitCommandLine].
  static String joinCommandLine(List<String> parts) => [
        for (final part in parts)
          part.isNotEmpty && !part.contains(RegExp(r'''[\s"'\\]'''))
              ? part
              : '"${part.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"',
      ].join(' ');
}
