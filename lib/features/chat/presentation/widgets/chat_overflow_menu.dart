import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Secondary chat actions that used to be separate app-bar icons. Voice
/// conversation lives on the composer's voice button, so it is not here.
enum ChatMenuAction {
  temporaryChat,
  keepTemporaryChat,
  replySettings,
  lorebooks,
  contextWindow,
  moveToProject,
  chatSettings,
  mediaGallery,
  appSettings,
  unloadModel,
}

class ChatOverflowMenu extends StatelessWidget {
  /// Whether a local model is currently held in memory (adds an unload item).
  final bool modelLoaded;

  /// Whether the open chat is a temporary (in-memory) chat.
  final bool isTemporary;

  /// Whether the open chat already has messages or an active reply.
  final bool hasConversation;

  /// Whether the open chat has at least one message.
  final bool hasMessages;

  final ValueChanged<ChatMenuAction> onSelected;

  const ChatOverflowMenu({
    super.key,
    required this.modelLoaded,
    this.isTemporary = false,
    this.hasConversation = false,
    this.hasMessages = false,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return GlassMenuButton<ChatMenuAction>(
      tooltip: l10n.chatMenuMoreOptions,
      onSelected: onSelected,
      itemBuilder: (context) => [
        if (!hasConversation)
          GlassMenuItem(
            value: ChatMenuAction.temporaryChat,
            label: isTemporary ? l10n.temporaryChatTurnOff : l10n.temporaryChat,
            icon: LucideIcons.eyeOff,
          ),
        if (isTemporary && hasMessages)
          GlassMenuItem(
            value: ChatMenuAction.keepTemporaryChat,
            label: l10n.temporaryChatKeep,
            icon: LucideIcons.bookmarkPlus,
          ),
        GlassMenuItem(
          value: ChatMenuAction.replySettings,
          label: l10n.replySettingsTitle,
          icon: LucideIcons.slidersHorizontal,
        ),
        GlassMenuItem(
          value: ChatMenuAction.lorebooks,
          label: l10n.lorebooksTitle,
          icon: LucideIcons.bookOpen,
        ),
        GlassMenuItem(
          value: ChatMenuAction.contextWindow,
          label: l10n.chatMenuContext,
          icon: LucideIcons.gauge,
        ),
        if (!isTemporary)
          GlassMenuItem(
            value: ChatMenuAction.moveToProject,
            label: l10n.projectMoveChat,
            icon: LucideIcons.folderInput,
          ),
        GlassMenuItem(
          value: ChatMenuAction.chatSettings,
          label: l10n.chatMenuChatSettings,
          leading: const AppIcon(AppIcons.tuneSettings, size: 21),
        ),
        if (!isTemporary)
          GlassMenuItem(
            value: ChatMenuAction.mediaGallery,
            label: l10n.chatMenuMedia,
            leading: const AppIcon(AppIcons.photo, size: 21),
          ),
        GlassMenuItem(
          value: ChatMenuAction.appSettings,
          label: l10n.settings,
          leading: const AppIcon(AppIcons.gear, size: 21),
        ),
        if (modelLoaded) ...[
          const GlassMenuItem.divider(),
          GlassMenuItem(
            value: ChatMenuAction.unloadModel,
            label: l10n.chatMenuUnload,
            icon: Icons.power_settings_new_rounded,
            destructive: true,
          ),
        ],
      ],
      child: Tooltip(
        message: l10n.chatMenuMoreOptions,
        child: SizedBox.square(
          dimension: TapTarget.size,
          child: Padding(
              padding: const EdgeInsets.all(LiquidGlassSquareButton.margin),
              child: GlassPanel(
                radius: 14,
                density: GlassDensity.thin,
                shadow: true,
                child: Center(
                  child: AppIcon(
                    AppIcons.moreVertRounded,
                    size: 19,
                    color: colors.onSurface,
                  ),
                ),
              )),
        ),
      ),
    );
  }
}
