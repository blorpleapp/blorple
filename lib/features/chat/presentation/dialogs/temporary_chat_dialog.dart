import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/chat_provider.dart';

enum TemporaryChatLeaveAction { keep, delete, cancel }

/// When the open chat is a temporary chat with messages, asks the user once
/// whether to keep it as a normal saved chat, delete it, or cancel leaving.
///
/// Returns `true` when navigation / leaving should proceed, or `false` when
/// the user cancelled.
Future<bool> confirmLeaveTemporaryChat(
  BuildContext context,
  WidgetRef ref,
) async {
  final chat = ref.read(chatProvider);
  if (!chat.isTemporary || chat.messages.isEmpty) return true;

  final l10n = AppLocalizations.of(context);
  final action = await showGlassDialog<TemporaryChatLeaveAction>(
    context: context,
    builder: (dialogContext) => GlassDialog(
      icon: LucideIcons.eyeOff,
      title: l10n.temporaryChatLeaveTitle,
      content: Text(l10n.temporaryChatLeaveBody),
      actions: [
        PocketActionButton(
          label: l10n.cancel,
          variant: PocketButtonVariant.secondary,
          onPressed: () =>
              Navigator.of(dialogContext).pop(TemporaryChatLeaveAction.cancel),
        ),
        PocketActionButton(
          label: l10n.temporaryChatDelete,
          variant: PocketButtonVariant.danger,
          onPressed: () =>
              Navigator.of(dialogContext).pop(TemporaryChatLeaveAction.delete),
        ),
        PocketActionButton(
          label: l10n.temporaryChatKeep,
          variant: PocketButtonVariant.primary,
          onPressed: () =>
              Navigator.of(dialogContext).pop(TemporaryChatLeaveAction.keep),
        ),
      ],
    ),
  );

  switch (action) {
    case TemporaryChatLeaveAction.keep:
      await ref.read(chatProvider.notifier).keepTemporaryChat();
      return true;
    case TemporaryChatLeaveAction.delete:
      ref.read(chatProvider.notifier).discardTemporaryChat();
      return true;
    case TemporaryChatLeaveAction.cancel:
    case null:
      return false;
  }
}
