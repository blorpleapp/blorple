import 'dart:io';

import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/network_policy_service.dart';
import '../../../../services/openai_server_service.dart';

/// This phone's addresses on the local network, Wi-Fi first.
final localNetworkAddressesProvider =
    FutureProvider.autoDispose<List<String>>((ref) async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  );
  bool isWifi(NetworkInterface i) =>
      i.name.startsWith('wlan') || i.name.startsWith('ap');
  interfaces.sort((a, b) => (isWifi(a) ? 0 : 1) - (isWifi(b) ? 0 : 1));
  final policy = NetworkPolicyService();
  return [
    for (final interface in interfaces)
      for (final address in interface.addresses)
        if (policy.isLocalNetwork(Uri(scheme: 'http', host: address.address)))
          address.address,
  ];
});

/// Shows how another device reaches the running local API server.
Future<void> showServerConnectSheet(BuildContext context) =>
    showLiquidGlassSheet<void>(
      context: context,
      title: AppLocalizations.of(context).connectDeviceTitle,
      builder: (_) => const [ConnectDeviceContent()],
    );

enum _ClientKind { environment, python, curl }

class ConnectDeviceContent extends ConsumerStatefulWidget {
  const ConnectDeviceContent({super.key});

  @override
  ConsumerState<ConnectDeviceContent> createState() =>
      _ConnectDeviceContentState();
}

class _ConnectDeviceContentState extends ConsumerState<ConnectDeviceContent> {
  String? _picked;
  _ClientKind _client = _ClientKind.environment;

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).connectDeviceCopied)),
    );
  }

  Future<void> _pickAddress(List<String> addresses, String current) async {
    final picked = await PocketGlassPickerSheet.show<String>(
      context: context,
      title: AppLocalizations.of(context).connectDeviceAddress,
      selectedValue: current,
      items: [
        for (final address in addresses)
          PocketPickerItem<String>(
            value: address,
            title: address,
            icon: LucideIcons.wifi,
          ),
      ],
    );
    if (picked != null && mounted) setState(() => _picked = picked);
  }

  static String _settingsFor(_ClientKind kind, String origin, String key) =>
      switch (kind) {
        _ClientKind.environment => 'OPENAI_BASE_URL=$origin/v1\n'
            'OPENAI_API_KEY=$key',
        _ClientKind.python => 'from openai import OpenAI\n\n'
            'client = OpenAI(\n'
            '    base_url="$origin/v1",\n'
            '    api_key="$key",\n'
            ')',
        _ClientKind.curl => 'curl $origin/v1/models \\\n'
            '  -H "Authorization: Bearer $key"',
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final server = ref.watch(openAiServerServiceProvider);
    final addresses = ref.watch(localNetworkAddressesProvider);
    final key = server.activeApiKey;
    final port = server.boundPort;

    if (addresses.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final found = addresses.value ?? const <String>[];
    if (found.isEmpty || key == null || port == null) {
      return M3EmptyState(
        icon: LucideIcons.wifiOff,
        title: l10n.connectDeviceNoNetwork,
      );
    }

    final address = found.contains(_picked) ? _picked! : found.first;
    final origin = 'http://$address:$port';
    final clients = _recentClients(server.logs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: QrCode(
            data: '$origin/ui#key=${Uri.encodeQueryComponent(key)}',
            semanticLabel: l10n.connectDeviceQrLabel,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.connectDeviceScanHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          l10n.connectDeviceNotEncrypted,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        if (found.length > 1) ...[
          PocketGlassSelectRow(
            label: l10n.connectDeviceAddress,
            value: address,
            onTap: () => _pickAddress(found, address),
          ),
          const SizedBox(height: 8),
        ],
        LiquidGlassSheetTile(
          title: origin,
          icon: LucideIcons.link,
          iconTone: GlassIconTone.neutral,
          showChevron: false,
          trailing: const Icon(LucideIcons.copy, size: 18),
          onTap: () => _copy('$origin/v1'),
        ),
        LiquidGlassSheetTile(
          title: l10n.connectDeviceKey,
          icon: LucideIcons.keyRound,
          iconTone: GlassIconTone.neutral,
          showChevron: false,
          trailing: const Icon(LucideIcons.copy, size: 18),
          onTap: () => _copy(key),
        ),
        const SizedBox(height: 16),
        PocketGlassSegmentedControl<_ClientKind>(
          selected: _client,
          onChanged: (value) => setState(() => _client = value),
          options: [
            PocketSegmentOption(
              value: _ClientKind.environment,
              label: l10n.connectDeviceVariables,
            ),
            const PocketSegmentOption(
              value: _ClientKind.python,
              label: 'Python',
            ),
            const PocketSegmentOption(value: _ClientKind.curl, label: 'curl'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                child: Text(
                  // The key stays hidden here; the copy has the real one.
                  _settingsFor(_client, origin, '••••••••'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'CascadiaMono',
                    height: 1.5,
                  ),
                ),
              ),
            ),
            AppIconButton(
              icon: AppIcons.copyRounded,
              size: 18,
              tooltip: l10n.connectDeviceCopySettings,
              onPressed: () => _copy(_settingsFor(_client, origin, key)),
            ),
          ],
        ),
        if (clients.isNotEmpty) ...[
          const SizedBox(height: 16),
          M3SectionHeader(title: l10n.connectDeviceRecent),
          for (final log in clients)
            LiquidGlassSheetTile(
              title: log.clientIp,
              subtitle: log.blockReason == null
                  ? TimeOfDay.fromDateTime(log.timestamp).format(context)
                  : l10n.connectDeviceBlocked,
              icon: log.blockReason == null
                  ? LucideIcons.monitorSmartphone
                  : LucideIcons.ban,
              iconTone: GlassIconTone.neutral,
              showChevron: false,
            ),
        ],
      ],
    );
  }

  /// The latest request of each device, newest first.
  static List<OpenAiServerLog> _recentClients(List<OpenAiServerLog> logs) {
    final seen = <String>{};
    return [
      for (final log in logs)
        if (InternetAddress.tryParse(log.clientIp)?.isLoopback != true &&
            seen.add(log.clientIp))
          log,
    ].take(5).toList();
  }
}

/// A QR code in dark-on-light, whatever the theme, so every camera reads it.
class QrCode extends StatelessWidget {
  const QrCode({
    super.key,
    required this.data,
    required this.semanticLabel,
    this.size = 208,
  });

  final String data;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;
    return Semantics(
      image: true,
      label: semanticLabel,
      child: Container(
        width: size,
        height: size,
        // The quiet zone that scanners need around the code.
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? colors.onSurface : colors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: CustomPaint(
          painter: _QrPainter(data, isDark ? colors.surface : colors.onSurface),
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.data, this.color);

  final String data;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (final element in Barcode.qrCode().make(
      data,
      width: size.width,
      height: size.height,
    )) {
      if (element is BarcodeBar && element.black) {
        canvas.drawRect(
          Rect.fromLTWH(
            element.left,
            element.top,
            element.width,
            element.height,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data || old.color != color;
}
