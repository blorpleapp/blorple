import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../media/domain/transcript.dart';
import '../../domain/models/message_citation.dart';

/// Turns inline `[Source N]` and exact bracketed source labels (such as
/// `[report.pdf, page 3]`) into tappable `citation://<index>` markdown links,
/// skipping fenced code blocks, inline code spans, and existing markdown links.
String linkInlineCitations(
  String content,
  List<MessageCitation> citations,
) {
  if (content.isEmpty || citations.isEmpty) return content;

  final codeSegmentPattern = RegExp(r'```[\s\S]*?```|`[^`\n]+`');
  final buffer = StringBuffer();
  var cursor = 0;

  for (final match in codeSegmentPattern.allMatches(content)) {
    if (match.start > cursor) {
      buffer.write(
        _linkCitationsInText(content.substring(cursor, match.start), citations),
      );
    }
    buffer.write(match.group(0));
    cursor = match.end;
  }
  if (cursor < content.length) {
    buffer.write(_linkCitationsInText(content.substring(cursor), citations));
  }
  return buffer.toString();
}

String _linkCitationsInText(String text, List<MessageCitation> citations) {
  var result = text;
  // Link numbered anchors (`[Source 1]`, `[Memory 2]`, ...) without matching
  // labels that are already markdown links (`[Source 1](...)`).
  result = result.replaceAllMapped(
    RegExp(r'\[(Source|Memory)\s+(\d+)\](?!\()'),
    (match) {
      final kind = match.group(1)!;
      final number = int.tryParse(match.group(2)!);
      if (number == null || number < 1 || number > citations.length) {
        return match.group(0)!;
      }
      return '[$kind $number](citation://${number - 1})';
    },
  );

  // Also link exact bracketed filename/page/section/heading/row/memory labels
  // if the model cited the source label directly instead of `[Source N]`.
  for (var index = 0; index < citations.length; index++) {
    final citation = citations[index];
    final String promptLabel;
    if (citation.isChatSummary) {
      promptLabel = '[Earlier chat: ${citation.filename}]';
    } else if (citation.isMemory) {
      promptLabel =
          citation.memoryType != null && citation.memoryType!.isNotEmpty
              ? '[Memory: ${citation.memoryType}]'
              : '[Saved memory]';
    } else if (citation.headingPath != null &&
        citation.headingPath!.isNotEmpty) {
      promptLabel = citation.page != null
          ? '[${citation.filename}, page ${citation.page}, ${citation.headingPath}]'
          : '[${citation.filename}, ${citation.headingPath}]';
    } else if (citation.rowRange != null && citation.rowRange!.isNotEmpty) {
      promptLabel = '[${citation.filename}, rows ${citation.rowRange}]';
    } else if (citation.page != null) {
      promptLabel = '[${citation.filename}, page ${citation.page}]';
    } else if (citation.section != null) {
      promptLabel = '[${citation.filename}, section ${citation.section}]';
    } else {
      promptLabel = '[${citation.filename}]';
    }
    final pattern = RegExp('${RegExp.escape(promptLabel)}(?!\\()');
    result = result.replaceAll(pattern, '$promptLabel(citation://$index)');
  }
  return result;
}

/// One short fact about how a reply came about.
class ReplyNoticePill extends StatelessWidget {
  const ReplyNoticePill(this.notice, {super.key});

  final String notice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      label: notice,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.info_outline,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                notice,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chips under a reply that list the document passages the model was given,
/// or an honest ungrounded notice when retrieval ran and found nothing.
/// Tapping a chip opens the exact passage in a Liquid Glass sheet.
class CitationChips extends StatelessWidget {
  const CitationChips({
    super.key,
    required this.citations,
    required this.textColor,
    this.fontSize = 14,
    this.ragAttempted = false,
    this.retrievalNotice,
  });

  final List<MessageCitation> citations;
  final Color textColor;
  final double fontSize;
  final bool ragAttempted;
  final String? retrievalNotice;

  @override
  Widget build(BuildContext context) {
    final notice = retrievalNotice?.trim();
    final hasNotice = notice != null && notice.isNotEmpty;
    if (citations.isEmpty) {
      if (!ragAttempted && !hasNotice) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasNotice) ReplyNoticePill(notice),
            if (ragAttempted) ...[
              if (hasNotice) const SizedBox(height: 6),
              ReplyNoticePill('No supporting sources retrieved'),
            ],
          ],
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasNotice) ...[
            ReplyNoticePill(notice),
            const SizedBox(height: 8),
          ],
          Text(
            citations.length == 1
                ? 'Source passage'
                : '${citations.length} source passages',
            style: theme.textTheme.labelSmall?.copyWith(
              color: textColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < citations.length; i++)
                Semantics(
                  button: true,
                  label: '${citations[i].isMemory ? 'Memory' : 'Source'} '
                      '${i + 1}: ${citations[i].label}. '
                      'Opens the passage.',
                  excludeSemantics: true,
                  child: ActionChip(
                    avatar: CircleAvatar(
                      radius: 9,
                      backgroundColor:
                          scheme.surfaceContainerHighest.withValues(alpha: 0.9),
                      child: citations[i].isMemory
                          ? Icon(
                              Icons.memory_rounded,
                              size: 11,
                              color: scheme.onSurface,
                            )
                          : Text(
                              '${i + 1}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurface,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    label: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        citations[i].label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor,
                          fontSize: fontSize * 0.85,
                        ),
                      ),
                    ),
                    backgroundColor: textColor.withValues(alpha: 0.1),
                    side: BorderSide(color: textColor.withValues(alpha: 0.2)),
                    onPressed: () => showCitationSheet(context, citations[i]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows one cited passage in a bottom sheet.
Future<void> showCitationSheet(BuildContext context, MessageCitation citation) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  citation.isMemory && !citation.isChatSummary
                      ? 'Saved memory'
                      : citation.filename,
                  style: theme.textTheme.titleMedium,
                ),
                if (citation.locationDetail != null)
                  Text(
                    citation.locationDetail!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: SelectableText(
                      citation.excerpt,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                  ),
                ),
                _OpenRecording(citation: citation),
                const SizedBox(height: 12),
                Text(
                  citation.isMemory && !citation.isChatSummary
                      ? 'This is a saved memory the app gave the model. '
                          'The model may not have used it, so check the reply '
                          'against it.'
                      : 'This is the passage the app gave the model. The model '
                          'may not have used it, so check the reply against it.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// For a passage from a transcript: opens the recording where it was said.
class _OpenRecording extends ConsumerWidget {
  const _OpenRecording({required this.citation});

  final MessageCitation citation;

  static final _time = RegExp(r'\*\*(?:(\d+):)?(\d{2}):(\d{2})\*\*');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentId = citation.documentId;
    final time = _time.firstMatch(citation.excerpt);
    if (documentId == null || time == null) return const SizedBox.shrink();
    final transcript = ref
        .read(storageServiceProvider)
        .getTranscripts()
        .where((item) => item.knowledgeIds.contains(documentId))
        .firstOrNull;
    if (transcript == null) return const SizedBox.shrink();
    int part(int group) => int.parse(time[group] ?? '0');
    final ms = (part(1) * 3600 + part(2) * 60 + part(3)) * 1000;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: PocketActionButton(
        label:
            AppLocalizations.of(context).transcriptOpenAt(transcriptTime(ms)),
        icon: Icons.graphic_eq_rounded,
        variant: PocketButtonVariant.secondary,
        onPressed: () {
          final router = GoRouter.of(context);
          Navigator.pop(context);
          // The whole second counts: a line starts somewhere inside it.
          router.push('/media/transcript/${transcript.id}?at=${ms + 999}');
        },
      ),
    );
  }
}
