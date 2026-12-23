import 'package:flutter/material.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';

/// Asks for a text. Null when it was cancelled.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String initial,
  int maxLines = 1,
}) =>
    showGlassSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _AskText(title: title, initial: initial, maxLines: maxLines),
    );

class _AskText extends StatefulWidget {
  const _AskText({
    required this.title,
    required this.initial,
    required this.maxLines,
  });

  final String title;
  final String initial;
  final int maxLines;

  @override
  State<_AskText> createState() => _AskTextState();
}

class _AskTextState extends State<_AskText> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LiquidGlassSheetBody(
      title: widget.title,
      footer: Row(
        children: [
          Expanded(
            child: LiquidGlassPrimaryButton(
              label: l10n.cancel,
              secondary: true,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LiquidGlassPrimaryButton(
              label: l10n.transcriptSave,
              onPressed: _save,
            ),
          ),
        ],
      ),
      children: [
        Semantics(
          label: widget.title,
          child: PocketMinimalField(
            label: '',
            controller: _controller,
            maxLines: widget.maxLines,
            autofocus: true,
            onSubmitted: widget.maxLines == 1 ? (_) => _save() : null,
          ),
        ),
      ],
    );
  }
}
