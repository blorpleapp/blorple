import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pocketllm_lite/core/build_config.dart';
import 'package:pocketllm_lite/core/constants/legal_constants.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/core/router.dart';
import 'package:pocketllm_lite/core/theme/app_theme.dart';
import 'package:pocketllm_lite/features/error_log/presentation/report_bug_sheet.dart';
import 'package:pocketllm_lite/features/settings/presentation/screens/settings_category_screens.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/network_policy_service.dart';
import 'package:pocketllm_lite/services/storage_service.dart';
import 'package:pocketllm_lite/services/update_service.dart';

class _Storage extends StorageService {
  @override
  dynamic getSetting(String key, {dynamic defaultValue}) => defaultValue;
}

/// Runs in both kinds of build. CI runs it a second time with
/// `--dart-define=STORE=play`.
void main() {
  const updater = BuildConfig.updaterAvailable;
  final shown = updater ? findsOneWidget : findsNothing;

  testWidgets('update rows appear only outside Google Play', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Blorple',
      packageName: 'app.blorple.android',
      version: '1.0.68',
      buildNumber: '68',
      buildSignature: '',
    );
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storageServiceProvider.overrideWithValue(_Storage())],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.lightTheme,
          home: const SystemToolsSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Auto-check for Updates'), shown);
    expect(find.text('Check for Updates Now'), shown);
    expect(find.text('View Releases on GitHub'), shown);
    expect(find.text('System & Updates'), shown);
    expect(find.text('v1.0.68 (68)'), findsOneWidget);
  });

  test('the privacy policy describes the updater only where there is one', () {
    expect(
      LegalConstants.privacyPolicy.contains('api.github.com'),
      updater,
    );
    expect(
      LegalConstants.privacyPolicy.toLowerCase().contains('update check'),
      updater,
    );
  });

  test('the legal texts link to GitHub only outside Google Play', () {
    for (final text in [
      LegalConstants.privacyPolicy,
      LegalConstants.aboutApp,
      LegalConstants.termsOfService,
    ]) {
      if (!updater) expect(text.toLowerCase(), isNot(contains('github')));
      expect(text, isNot(contains(r'$_')));
    }
    expect(
      LegalConstants.aboutApp.contains('github.com/blorpleapp/blorple'),
      updater,
    );
    expect(LegalConstants.aboutApp, contains('Prashant Choudhary'));
  });

  testWidgets('a bug report goes to GitHub only outside Google Play',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.lightTheme,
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
    expect(find.text('Open GitHub issue'), shown);
    expect(find.text('Share with error log'), findsOneWidget);
  });

  test('skills install from GitHub only outside Google Play', () {
    expect(NetworkPolicyService.test().isGithubSkillsEnabled, updater);
  });

  test('a Google Play build never asks GitHub for a release', () async {
    final result = await UpdateService().checkForUpdates(force: true);
    expect(result.updateAvailable, isFalse);
    expect(result.error, isNull);
  }, skip: updater);

  test('phone control exists only outside Google Play', () {
    final container = ProviderContainer(
      overrides: [storageServiceProvider.overrideWithValue(_Storage())],
    );
    addTearDown(container.dispose);
    final paths = [
      for (final route in container.read(routerProvider).configuration.routes)
        if (route is GoRoute) route.path,
    ];
    expect(paths.contains('/phone-control'), updater);
  });

  test('the Play sources hold no accessibility service', () {
    final files = [
      File('android/app/src/main/AndroidManifest.xml'),
      ...Directory('android/app/src/play')
          .listSync(recursive: true)
          .whereType<File>(),
      ...Directory('android/app/src/main/kotlin')
          .listSync(recursive: true)
          .whereType<File>(),
    ];
    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(anyOf(
          contains('BIND_ACCESSIBILITY_SERVICE'),
          contains('AccessibilityService'),
        )),
        reason: file.path,
      );
    }
  });
}
