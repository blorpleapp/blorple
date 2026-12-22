import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/model_browser/presentation/widgets/abi_support_guard.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/device_model_fit_service.dart';
import 'package:pocketllm_lite/services/device_spec_service.dart';

class _FakeDeviceSpecService implements DeviceSpecService {
  _FakeDeviceSpecService(this.abi);

  final String abi;

  @override
  Future<DeviceHardwareProfile> getHardwareProfile({
    bool refresh = false,
  }) async =>
      DeviceHardwareProfile(
        totalRamGB: 4,
        availableRamGB: 2,
        cpuArchitecture: abi,
        cpuCores: 8,
        hasGpuAcceleration: false,
        availableStorageGB: 16,
        thermalState: null,
        batteryLevel: null,
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<bool?> _tapImport(WidgetTester tester, String abi) async {
  bool? allowed;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deviceSpecServiceProvider
            .overrideWithValue(_FakeDeviceSpecService(abi)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () async {
                allowed = await guardAbiSupport(
                  context,
                  ref,
                  LocalModelRuntimeKind.gguf,
                );
              },
              child: const Text('Import'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Import'));
  await tester.pumpAndSettle();
  if (find.text('Cancel').evaluate().isNotEmpty) {
    expect(find.textContaining(abi), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  }
  return allowed;
}

void main() {
  testWidgets('a 32-bit phone is told before the file picker opens',
      (tester) async {
    expect(await _tapImport(tester, 'armeabi-v7a'), isFalse);
  });

  testWidgets('a 64-bit phone goes straight on', (tester) async {
    expect(await _tapImport(tester, 'arm64-v8a'), isTrue);
  });
}
