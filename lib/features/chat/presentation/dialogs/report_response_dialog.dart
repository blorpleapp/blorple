import 'package:flutter/material.dart';
import 'package:pocketllm_lite/core/design_system/pocket_design_system.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_toggle/liquid_glass_toggle.dart';
import 'package:pocketllm_lite/design_system/components/glass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers.dart';
import '../../../../services/report_sender.dart';
import '../../../../services/response_report.dart';

/// Sends reports to the developer. Null while no address is built in, and the
/// sheet then only offers sharing and saving.
final reportSenderProvider = Provider<ReportSender?>((ref) {
  final sender = ReportSender.fromBuild();
  ref.onDispose(() => sender?.close());
  return sender;
});

/// Lets the user report a harmful, offensive or wrong AI response.
///
/// Nothing leaves the device unless the user taps "Send report", which sends
/// the text shown above the button and nothing else, or shares it through the
/// system share sheet. "Save on this device" only writes a content-free line to
/// the local activity log.
Future<void> showReportResponseDialog(
  BuildContext context,
  WidgetRef ref, {
  required String response,
  required String modelName,
  String? prompt,
  bool disableLocalSave = false,
}) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => _ReportSheet(
      response: response,
      modelName: modelName,
      prompt: prompt,
      disableLocalSave: disableLocalSave,
      sender: ref.read(reportSenderProvider),
      onSave: (report) {
        if (disableLocalSave) return;
        ref
            .read(storageServiceProvider)
            .logActivity('AI response report', report.toLogSummary());
      },
    ),
  );
}

class _ReportSheet extends StatefulWidget {
  final String response;
  final String modelName;
  final String? prompt;
  final bool disableLocalSave;
  final ReportSender? sender;
  final void Function(ResponseReport report) onSave;

  const _ReportSheet({
    required this.response,
    required this.modelName,
    required this.prompt,
    this.disableLocalSave = false,
    required this.sender,
    required this.onSave,
  });

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  ResponseReportReason _reason = ResponseReportReason.harmful;
  bool _includePrompt = false;
  bool _includeResponse = false;
  bool _sending = false;
  ReportSendResult? _problem;
  final _note = TextEditingController();
  final _sendButton = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The text below the field is what gets sent, so it follows every letter.
    _note.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  ResponseReport _build() => ResponseReport(
        reason: _reason,
        note: _note.text,
        modelName: widget.modelName,
        response: widget.response,
        createdAt: DateTime.now(),
        prompt: _includePrompt ? widget.prompt : null,
      );

  Future<void> _send(ReportSender sender, String text) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _sending = true;
      _problem = null;
    });
    final report = _build();
    final result = await sender.send(text);
    if (result == ReportSendResult.sent) widget.onSave(report);
    if (!mounted) return;
    if (result == ReportSendResult.sent) {
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(content: Text(result.message)));
      return;
    }
    setState(() {
      _sending = false;
      _problem = result;
    });
    // The message and the button can be below the edge on a small screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final button = _sendButton.currentContext;
      if (button == null) return;
      Scrollable.ensureVisible(
        button,
        alignment: 1,
        duration: const Duration(milliseconds: 200),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final sender = widget.sender;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
      activeColor: colors.onSurface,
      thumbColor: colors.surface,
      glyphOnColor: colors.surface,
    );
    final sendText = sender == null
        ? ''
        : _build().toSendText(includeResponse: _includeResponse);
    final hasPrompt = widget.prompt != null && widget.prompt!.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text('Report this response',
                  style: theme.textTheme.titleLarge),
            ),
            if (sender == null) ...[
              const SizedBox(height: 8),
              Text(
                'Reports stay on your phone unless you choose to share them. '
                'Nothing is sent automatically.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
            for (final reason in ResponseReportReason.values)
              LiquidGlassSheetTile(
                title: reason.label,
                selected: _reason == reason,
                onTap: _sending ? null : () => setState(() => _reason = reason),
              ),
            const SizedBox(height: 8),
            PocketMinimalField(
              label: 'What was wrong? (optional)',
              controller: _note,
              enabled: !_sending,
              minLines: 2,
              maxLines: 3,
              maxLength: 500,
            ),
            if (sender != null && widget.response.trim().isNotEmpty)
              LiquidGlassToggleListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include the AI reply'),
                value: _includeResponse,
                style: toggleStyle,
                onChanged: _sending
                    ? null
                    : (value) => setState(() => _includeResponse = value),
              ),
            if (hasPrompt)
              LiquidGlassToggleListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Include my message'),
                value: _includePrompt,
                style: toggleStyle,
                onChanged: _sending
                    ? null
                    : (value) => setState(() => _includePrompt = value),
              ),
            const SizedBox(height: 8),
            if (sender != null) ...[
              Semantics(
                header: true,
                child: Text(
                  'This is sent to Blorple',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                key: const Key('report-send-text'),
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 180),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Text(sendText, style: theme.textTheme.bodySmall),
                ),
              ),
              if (_problem case final problem?) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    problem.message,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: colors.error),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (sender != null) ...[
                  PocketActionButton(
                    key: _sendButton,
                    label: _sending
                        ? 'Sending'
                        : _problem == null
                            ? 'Send report'
                            : 'Try again',
                    variant: PocketButtonVariant.primary,
                    onPressed: _sending ? null : () => _send(sender, sendText),
                  ),
                  const SizedBox(height: 10),
                ],
                PocketActionButton(
                  label: 'Share report',
                  variant: sender == null
                      ? PocketButtonVariant.primary
                      : PocketButtonVariant.secondary,
                  onPressed: _sending
                      ? null
                      : () {
                          final report = _build();
                          widget.onSave(report);
                          Navigator.pop(context);
                          SharePlus.instance.share(
                            ShareParams(
                              text: sender == null
                                  ? report.toShareText()
                                  : sendText,
                              subject: 'Blorple response report',
                            ),
                          );
                        },
                ),
                if (sender == null && !widget.disableLocalSave) ...[
                  const SizedBox(height: 10),
                  PocketActionButton(
                    label: 'Save on this device',
                    variant: PocketButtonVariant.secondary,
                    onPressed: () {
                      widget.onSave(_build());
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Saved on this device only'),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
