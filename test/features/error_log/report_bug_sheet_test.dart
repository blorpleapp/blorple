import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/features/error_log/presentation/report_bug_sheet.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/external_navigation_service.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';

void main() {
  test('fills in the fields of the GitHub bug form', () {
    final uri = bugReportIssueUri(
      description: '  + does nothing & no error  ',
      version: '1.0.68 (6068)',
      device: 'samsung SM-A556B, Android 16',
    );
    expect(uri.host, 'github.com');
    expect(uri.path, '/blorpleapp/blorple/issues/new');
    expect(uri.queryParameters, {
      'template': 'bug_report.yml',
      'version': '1.0.68 (6068)',
      'device': 'samsung SM-A556B, Android 16',
      'actual': '+ does nothing & no error',
    });
  });

  test('keeps a long description within a link GitHub accepts', () {
    final uri = bugReportIssueUri(
      description: '🙂' * 5000,
      version: '1',
      device: 'd',
    );
    expect(uri.queryParameters['actual']!.runes.length, 2000);
  });

  testWidgets('opens the issue only after something was written',
      (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Blorple',
      packageName: 'app.blorple.android',
      version: '1.0.68',
      buildNumber: '6068',
      buildSignature: '',
    );
    final opened = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          externalNavigationServiceProvider.overrideWithValue(
            ExternalNavigationService(
              policy: NetworkPolicyService.test(),
              launcher: (uri) async {
                opened.add(uri);
                return true;
              },
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showReportBugSheet(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open GitHub issue'));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);

    await tester.enterText(find.byType(EditableText), 'The + does nothing');
    await tester.pump();
    await tester.tap(find.text('Open GitHub issue'));
    await tester.pumpAndSettle();

    expect(opened.single.queryParameters['actual'], 'The + does nothing');
    expect(opened.single.queryParameters['version'], '1.0.68 (6068)');
    expect(find.text('What happened?'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
