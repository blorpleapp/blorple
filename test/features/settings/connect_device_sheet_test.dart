import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/settings/presentation/widgets/connect_device_sheet.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/openai_server_service.dart';

class _RunningServer implements OpenAiServerService {
  @override
  int? get boundPort => 8080;

  @override
  String? get activeApiKey => 'secret-key';

  @override
  List<OpenAiServerLog> get logs => [
        OpenAiServerLog(DateTime(2026, 1, 1, 9), '192.168.1.9', '/ui', 200),
        OpenAiServerLog(DateTime(2026, 1, 1, 8), '192.168.1.9', '/ui', 200),
        OpenAiServerLog(
          DateTime(2026, 1, 1, 7),
          '192.168.1.50',
          '/v1/models',
          403,
          blockReason: 'Device not allowed',
        ),
        OpenAiServerLog(DateTime(2026, 1, 1, 6), '127.0.0.1', '/ui', 200),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  Future<void> open(WidgetTester tester, List<String> addresses) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          openAiServerServiceProvider.overrideWithValue(_RunningServer()),
          localNetworkAddressesProvider.overrideWith((_) async => addresses),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showServerConnectSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows a QR code, hides the key and copies working settings',
      (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await open(tester, ['192.168.1.4']);

    final qr = tester.widget<QrCode>(find.byType(QrCode));
    expect(qr.data, 'http://192.168.1.4:8080/ui#key=secret-key');
    expect(find.textContaining('secret-key'), findsNothing);
    expect(
        find.text('Traffic on your network isn’t encrypted'), findsOneWidget);

    await tester.tap(find.byTooltip('Copy settings'));
    await tester.pump();
    expect(
      copied,
      'OPENAI_BASE_URL=http://192.168.1.4:8080/v1\nOPENAI_API_KEY=secret-key',
    );

    // One row per device, and none for this phone.
    expect(find.text('192.168.1.9'), findsOneWidget);
    expect(find.text('192.168.1.50'), findsOneWidget);
    expect(find.text('Blocked'), findsOneWidget);
    expect(find.text('127.0.0.1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('asks for Wi-Fi when the phone has no local address',
      (tester) async {
    await open(tester, const []);
    expect(find.text('Connect to Wi-Fi first'), findsOneWidget);
    expect(find.byType(QrCode), findsNothing);
  });
}
