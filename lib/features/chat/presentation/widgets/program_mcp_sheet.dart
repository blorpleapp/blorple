import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/local_mcp_command.dart';
import '../../../../services/mcp_client_service.dart';
import '../../../code/domain/code_models.dart';
import '../../../code/presentation/widgets/device_setup_sheet.dart';
import '../../../code/providers/code_providers.dart';
import '../providers/connector_provider.dart';

/// Adds or edits an MCP server that runs as a program on a paired device. The
/// exact command is shown for approval before anything starts. Completes with
/// true when something changed.
Future<bool> showProgramMcpSheet(
  BuildContext context, {
  McpToolServerConfig? existing,
}) async {
  final changed = await showGlassSheet<bool>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.regular,
    builder: (_) => ProgramMcpSheet(existing: existing),
  );
  return changed == true;
}

class ProgramMcpSheet extends ConsumerStatefulWidget {
  const ProgramMcpSheet({super.key, this.existing});

  final McpToolServerConfig? existing;

  @override
  ConsumerState<ProgramMcpSheet> createState() => _ProgramMcpSheetState();
}

class _ProgramMcpSheetState extends ConsumerState<ProgramMcpSheet> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _command = TextEditingController(
    text: LocalMcpCommand.joinCommandLine(widget.existing?.command ?? const []),
  );
  final _environment = TextEditingController();

  late String? _deviceId = widget.existing?.deviceId;
  LocalMcpCommand? _review;
  McpToolServerConfig? _connected;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _command.dispose();
    _environment.dispose();
    super.dispose();
  }

  BridgeDevice? _device(CodeDevicesState state) => _deviceId == null
      ? state.activeDevice
      : state.devices.where((device) => device.id == _deviceId).firstOrNull;

  Future<void> _pickDevice(BridgeDevice current) async {
    final id = await showDevicePickerSheet(
      context,
      ref,
      selectedDeviceId: current.id,
    );
    if (id != null && mounted) setState(() => _deviceId = id);
  }

  void _toReview() {
    FocusScope.of(context).unfocus();
    try {
      final parsed = LocalMcpCommand.parse(_command.text);
      setState(() {
        _error = null;
        _review = LocalMcpCommand(
          name: parsed.name,
          program: parsed.program,
          arguments: parsed.arguments,
          environment: {
            ...parsed.environment,
            ...LocalMcpCommand.parseEnvironment(_environment.text),
          },
        );
      });
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  Future<void> _run(LocalMcpCommand command, BridgeDevice device) async {
    HapticFeedback.selectionClick();
    setState(() {
      _busy = true;
      _error = null;
    });
    final typed = _name.text.trim();
    final existing = widget.existing;
    final keepValues = command.environment.isEmpty && existing != null;
    final config = McpToolServerConfig(
      id: existing?.id ?? const Uuid().v4().substring(0, 8),
      name: typed.isNotEmpty
          ? typed
          : command.name ?? command.program.split(RegExp(r'[/\\]')).last,
      url: '',
      transport: McpTransportMode.stdio,
      deviceId: device.id,
      command: command.parts,
      environmentNames: keepValues
          ? existing.environmentNames
          : (command.environment.keys.toList()..sort()),
      pinnedTools: existing?.pinnedTools ?? const [],
    );
    try {
      final connected =
          await ref.read(connectorControllerProvider.notifier).connectProgram(
                config,
                environment: keepValues ? null : command.environment,
              );
      if (mounted) setState(() => _connected = connected);
    } catch (error) {
      if (mounted) setState(() => _error = connectorErrorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(mcpToolRegistryProvider).deleteServer(
            widget.existing!.id,
            toolService: ref.read(toolCallingServiceProvider),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = connectorErrorText(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final device = _device(ref.watch(codeDevicesProvider));
    final review = _review;
    final connected = _connected;

    final error = [
      if (_error != null) ...[
        const SizedBox(height: 12),
        AppBanner(
          kind: AppBannerKind.error,
          message: _error!,
          liveRegion: true,
        ),
      ],
    ];

    if (connected != null) {
      return LiquidGlassSheetBody(
        title: connected.name,
        footer: LiquidGlassPrimaryButton(
          label: l10n.mcpProgramDone,
          icon: LucideIcons.check,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        children: [
          for (final tool in connected.cachedTools)
            LiquidGlassSheetTile(
              title: tool.toolName,
              icon: LucideIcons.wrench,
              iconTone: GlassIconTone.neutral,
              showChevron: false,
            ),
        ],
      );
    }

    if (device == null) {
      return LiquidGlassSheetBody(
        title: l10n.mcpProgramTitle,
        footer: LiquidGlassPrimaryButton(
          label: l10n.mcpProgramPair,
          icon: LucideIcons.plus,
          onPressed: () => showConnectDeviceSheet(context, ref),
        ),
        children: [Text(l10n.mcpProgramNeedsDevice), ...error],
      );
    }

    if (review != null) {
      final names = review.environment.isEmpty
          ? widget.existing?.environmentNames ?? const <String>[]
          : review.environment.keys.toList();
      return LiquidGlassSheetBody(
        title: l10n.mcpProgramRunTitle(device.name),
        footer: Row(
          children: [
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: l10n.mcpProgramBack,
                secondary: true,
                onPressed: _busy ? null : () => setState(() => _review = null),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: LiquidGlassPrimaryButton(
                key: const ValueKey('mcp-program-run'),
                label: _busy ? l10n.mcpProgramStarting : l10n.mcpProgramRun,
                icon: _busy ? null : LucideIcons.play,
                onPressed: _busy ? null : () => _run(review, device),
              ),
            ),
          ],
        ),
        children: [
          _CommandParts(parts: review.parts, names: names),
          const SizedBox(height: 12),
          AppBanner(message: l10n.mcpProgramWarning(device.name)),
          ...error,
        ],
      );
    }

    return LiquidGlassSheetBody(
      title: widget.existing?.name ?? l10n.mcpProgramTitle,
      footer: Row(
        children: [
          if (widget.existing != null) ...[
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: l10n.mcpProgramRemove,
                secondary: true,
                onPressed: _busy ? null : _remove,
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 2,
            child: LiquidGlassPrimaryButton(
              key: const ValueKey('mcp-program-review'),
              label: l10n.mcpProgramReview,
              onPressed: _busy ? null : _toReview,
            ),
          ),
        ],
      ),
      children: [
        PocketMinimalField(
          key: const ValueKey('mcp-program-command'),
          label: l10n.mcpProgramCommand,
          hintText: 'npx -y @modelcontextprotocol/server-memory',
          controller: _command,
          maxLines: 8,
        ),
        const SizedBox(height: 12),
        PocketMinimalField(
          key: const ValueKey('mcp-program-name'),
          label: l10n.mcpProgramName,
          controller: _name,
          maxLines: 1,
        ),
        const SizedBox(height: 12),
        PocketMinimalField(
          key: const ValueKey('mcp-program-environment'),
          label: l10n.mcpProgramVariables,
          hintText: widget.existing?.environmentNames.isNotEmpty == true
              ? widget.existing!.environmentNames.join(', ')
              : 'API_KEY=…',
          controller: _environment,
          maxLines: 4,
        ),
        const SizedBox(height: 12),
        PocketGlassSelectRow(
          label: l10n.mcpProgramDevice,
          value: device.name,
          onTap: widget.existing != null || _busy
              ? null
              : () => _pickDevice(device),
        ),
        ...error,
      ],
    );
  }
}

/// Each argument on its own line, so spaces and quotes hide nothing.
class _CommandParts extends StatelessWidget {
  const _CommandParts({required this.parts, required this.names});

  final List<String> parts;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontFamily: 'monospace',
          color: colors.onSurface,
        );
    return GlassPanel(
      radius: 18,
      shadow: false,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, part) in parts.indexed)
              Padding(
                padding: EdgeInsets.only(left: index == 0 ? 0 : 14, bottom: 4),
                child: SelectableText(
                  part.isEmpty ? '""' : part,
                  style: index == 0
                      ? style?.copyWith(fontWeight: FontWeight.w700)
                      : style,
                ),
              ),
            for (final name in names)
              Text(
                '$name=••••',
                style: style?.copyWith(color: colors.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}
