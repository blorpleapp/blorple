import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/usage_statistics_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/storage_service.dart';

class _Storage extends StorageService {
  @override
  dynamic getSetting(String key, {dynamic defaultValue}) => defaultValue;
}

void main() {
  testWidgets('model names are readable and fit a narrow phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(_Storage()),
          usageStatisticsProvider.overrideWith(
            (ref) async => UsageStatistics(
              totalChats: 4,
              totalMessages: 9,
              totalTokensUsed: 0,
              chatsLast7Days: 4,
              dailyActivity: const [],
              modelUsage: {
                'remote::computer-22e45af30852::a-very-long-model-name'
                    '%3Awith-a-long-quantisation-tag-q4_k_m': 2,
                'remote::one::shared': 1,
                'remote::two::shared': 1,
              },
            ),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: UsageStatisticsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('remote::'), findsNothing);
    expect(find.textContaining('a-very-long-model-name:with'), findsOneWidget);
    expect(find.text('shared'), findsOneWidget);
    expect(find.text('50%'), findsNWidgets(2));
  });
}
