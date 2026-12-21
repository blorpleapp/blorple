import 'mcp_client_service.dart';

enum ConnectorAuth { none, signIn, token }

/// A service with its own MCP server that Blorple can connect to directly.
/// Addresses and sign-in support were read from each server on 2026-12-21.
/// Services that only accept apps they approved, or that do not let an app
/// register itself, are left out because the sign-in could not finish.
class ConnectorPreset {
  const ConnectorPreset({
    required this.id,
    required this.name,
    required this.url,
    this.auth = ConnectorAuth.signIn,
    this.tokenPage,
    this.aliases = const [],
  });

  final String id;
  final String name;
  final String url;
  final ConnectorAuth auth;

  /// Where the user creates an access token, for [ConnectorAuth.token].
  final String? tokenPage;

  /// Other names people use for it in a message.
  final List<String> aliases;

  String get logo => 'assets/connector_logos/$id.svg';

  /// The logo for a connected server, by its address so a server the user
  /// added by hand gets it too.
  static String logoFor(McpToolServerConfig? server) {
    final host = Uri.tryParse(server?.url.trim() ?? '')?.host;
    for (final preset in all) {
      if (Uri.parse(preset.url).host == host) return preset.logo;
    }
    return 'assets/search_logos/mcp.png';
  }

  /// The logo for a tool registered as `mcp__<server>__<tool>`.
  static String logoForTool(String toolName) {
    for (final preset in all) {
      if (toolName.startsWith('mcp__${preset.id}__')) return preset.logo;
    }
    return 'assets/search_logos/mcp.png';
  }

  McpToolServerConfig toConfig() => McpToolServerConfig(
        id: id,
        name: name,
        url: url,
        transport: McpTransportMode.streamableHttp,
      );

  static const all = [
    ConnectorPreset(
      id: 'notion',
      name: 'Notion',
      url: 'https://mcp.notion.com/mcp',
    ),
    ConnectorPreset(
      id: 'linear',
      name: 'Linear',
      url: 'https://mcp.linear.app/mcp',
    ),
    ConnectorPreset(
      id: 'github',
      name: 'GitHub',
      url: 'https://api.githubcopilot.com/mcp/',
      auth: ConnectorAuth.token,
      tokenPage: 'https://github.com/settings/personal-access-tokens/new',
    ),
    ConnectorPreset(
      id: 'atlassian',
      name: 'Jira & Confluence',
      url: 'https://mcp.atlassian.com/v1/mcp',
      aliases: ['jira', 'confluence', 'atlassian'],
    ),
    ConnectorPreset(
      id: 'todoist',
      name: 'Todoist',
      url: 'https://ai.todoist.net/mcp',
    ),
    ConnectorPreset(
      id: 'sentry',
      name: 'Sentry',
      url: 'https://mcp.sentry.dev/mcp',
    ),
    ConnectorPreset(
      id: 'airtable',
      name: 'Airtable',
      url: 'https://mcp.airtable.com/mcp',
    ),
    ConnectorPreset(
      id: 'supabase',
      name: 'Supabase',
      url: 'https://mcp.supabase.com/mcp',
    ),
    ConnectorPreset(
      id: 'huggingface',
      name: 'Hugging Face',
      url: 'https://huggingface.co/mcp',
      aliases: ['huggingface'],
    ),
    ConnectorPreset(
      id: 'context7',
      name: 'Context7',
      url: 'https://mcp.context7.com/mcp',
      auth: ConnectorAuth.none,
    ),
  ];

  static const _things = 'issues?|tickets?|tasks?|projects?|pages?|databases?|'
      'docs?|notes?|repos?|repositor(?:y|ies)|pull requests?|prs?|errors?|'
      'bases?|boards?|sprints?|workspace|account';

  /// The service [message] asks to use, if any. Needs more than the name
  /// alone: "linear regression" is not about Linear.
  static ConnectorPreset? namedIn(String message) {
    for (final preset in all) {
      for (final name in [preset.name, ...preset.aliases]) {
        final word = RegExp.escape(name);
        if (RegExp(
          '\\b(?:in|on|from|to|my|using|via|with|check|search|open)\\s+'
          '(?:my\\s+)?$word(?=\\s*(?:[.,;:?!]|\$))'
          '|\\b$word\\s+(?:$_things)\\b',
          caseSensitive: false,
        ).hasMatch(message)) {
          return preset;
        }
      }
    }
    return null;
  }
}
