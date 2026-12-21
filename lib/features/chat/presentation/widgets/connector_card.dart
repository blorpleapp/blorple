import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/connector_presets.dart';
import '../../../../services/mcp_client_service.dart';
import '../providers/chat_provider.dart';
import '../providers/connector_provider.dart';
import 'connect_mcp_sheet.dart';

/// Offers to connect the service the last message asked about, or to sign in
/// again to one that refused a call, then answers the message again.
class ConnectorCard extends ConsumerStatefulWidget {
  const ConnectorCard({super.key});

  @override
  ConsumerState<ConnectorCard> createState() => _ConnectorCardState();
}

class _ConnectorCardState extends ConsumerState<ConnectorCard> {
  String? _error;

  Future<void> _run(McpToolServerConfig config, ConnectorPreset? preset) async {
    setState(() => _error = null);
    final chat = ref.read(chatProvider.notifier);
    try {
      if (preset?.auth == ConnectorAuth.token) {
        if (!await showConnectMcpServerSheet(context, preset: preset)) return;
      } else {
        await ref.read(connectorControllerProvider.notifier).connect(config);
      }
      await chat.answerWithConnector(config.id);
    } catch (error) {
      if (mounted) setState(() => _error = connectorErrorText(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatBusy = ref.watch(chatProvider.select((s) => s.isGenerating));
    final hint = ref.watch(chatProvider.select((s) => s.connectorHintId));
    final off = ref.watch(chatProvider.select((s) => s.offConnectors));
    final registry = ref.watch(mcpToolRegistryProvider);
    return ValueListenableBuilder(
      valueListenable: registry.signInNeeded,
      builder: (context, signInNeeded, _) {
        if (chatBusy) return const SizedBox.shrink();
        final l10n = AppLocalizations.of(context);
        final colors = Theme.of(context).colorScheme;
        final again = registry
            .listServers()
            .where((s) =>
                s.enabled && signInNeeded.contains(s.id) && !off.contains(s.id))
            .firstOrNull;
        final preset =
            ConnectorPreset.all.where((p) => p.id == hint).firstOrNull;
        final config = again ?? preset?.toConfig();
        if (config == null) return const SizedBox.shrink();
        final connecting = ref.watch(connectorControllerProvider) == config.id;
        final controller = ref.read(connectorControllerProvider.notifier);

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: GlassPanel(
              radius: 22,
              density: GlassDensity.regular,
              shadow: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                child: Row(
                  children: [
                    BrandLogo(
                      asset: ConnectorPreset.logoFor(config),
                      size: 36,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error ??
                            (again != null
                                ? l10n.connectorNeedsSignIn(config.name)
                                : l10n.connectorNotConnected(config.name)),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: _error == null ? null : colors.error,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PocketActionButton(
                      label: connecting
                          ? l10n.cancel
                          : again != null
                              ? l10n.connectorSignIn
                              : l10n.connectorConnect,
                      height: 36,
                      onPressed: connecting
                          ? controller.cancel
                          : () => _run(config, again == null ? preset : null),
                    ),
                    AppIconButton(
                      icon: AppIcons.closeRounded,
                      tooltip: l10n.connectorDismiss,
                      size: 18,
                      color: colors.onSurfaceVariant,
                      onPressed: () {
                        controller.cancel();
                        setState(() => _error = null);
                        if (again != null) {
                          registry.markSignIn(again.id, needed: false);
                        } else {
                          ref
                              .read(chatProvider.notifier)
                              .dismissConnectorHint();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
