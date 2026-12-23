import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/build_config.dart';
import '../../../core/design_system/pocket_design_system.dart';
import '../../../core/providers.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';

/// Longest description put in the issue link. GitHub rejects very long URLs.
const _maxIssueTextLength = 2000;

/// Builds the link to the repository's bug form with the answers filled in.
/// The names match the field ids in `.github/ISSUE_TEMPLATE/bug_report.yml`.
Uri bugReportIssueUri({
  required String description,
  required String version,
  required String device,
}) {
  final text = String.fromCharCodes(
    description.trim().runes.take(_maxIssueTextLength),
  );
  return Uri.https('github.com', '/blorpleapp/blorple/issues/new', {
    'template': 'bug_report.yml',
    'version': version,
    'device': device,
    'actual': text,
  });
}

/// Lets someone describe a problem, then file it on GitHub or share it
/// together with the error log. Nothing leaves the phone until they choose.
Future<void> showReportBugSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ReportBugSheet(),
  );
}

class _ReportBugSheet extends ConsumerStatefulWidget {
  const _ReportBugSheet();

  @override
  ConsumerState<_ReportBugSheet> createState() => _ReportBugSheetState();
}

class _ReportBugSheetState extends ConsumerState<_ReportBugSheet> {
  final _description = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<({String version, String device})> _environment() async {
    final info = await PackageInfo.fromPlatform();
    final profile =
        await ref.read(deviceSpecServiceProvider).getHardwareProfile();
    final android = profile.androidVersion;
    return (
      version: '${info.version} (${info.buildNumber})',
      device: [
        if (profile.deviceModel != null) profile.deviceModel!,
        if (android != null) 'Android $android',
        profile.cpuArchitecture,
      ].join(', '),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    final route = ModalRoute.of(context);
    try {
      await action();
      // The sheet may have been dismissed while the other app was open.
      if (mounted && (route?.isCurrent ?? false)) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openIssue() async {
    final env = await _environment();
    await ref.read(externalNavigationServiceProvider).openHttpUrl(
          bugReportIssueUri(
            description: _description.text,
            version: env.version,
            device: env.device,
          ),
          trigger: 'report_bug',
          infoSent: 'Your description, app version, phone model and Android '
              'version',
        );
  }

  Future<void> _shareWithLog() async {
    final env = await _environment();
    final log = await ref.read(errorLogServiceProvider).exportLogFile();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(log.path, mimeType: 'text/plain')],
        subject: 'Blorple bug report',
        text: [
          if (_description.text.trim().isNotEmpty) _description.text.trim(),
          'Blorple ${env.version}, ${env.device}',
        ].join('\n\n'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LiquidGlassSheetBody(
      title: l10n.reportBugTitle,
      animateItems: false,
      maxHeightFraction: 0.9,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PocketMinimalField(
                label: l10n.reportBugPrompt,
                controller: _description,
                minLines: 4,
                maxLines: 8,
              ),
              const SizedBox(height: 16),
              if (!BuildConfig.isPlayBuild) ...[
                ValueListenableBuilder(
                  valueListenable: _description,
                  builder: (context, value, _) => PocketActionButton(
                    label: l10n.reportBugOpenGithub,
                    onPressed: _busy || value.text.trim().isEmpty
                        ? null
                        : () => _run(_openIssue),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              PocketActionButton(
                label: l10n.reportBugShareLog,
                variant: BuildConfig.isPlayBuild
                    ? PocketButtonVariant.primary
                    : PocketButtonVariant.secondary,
                onPressed: _busy ? null : () => _run(_shareWithLog),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
