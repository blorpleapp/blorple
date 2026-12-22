import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../../chat/presentation/providers/chat_provider.dart';

/// Opens the per-chat Lorebooks sheet with a switch per book.
Future<void> showChatLorebooksSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    density: GlassDensity.thick,
    builder: (sheetCtx) => const _ChatLorebooksSheet(),
  );
}

class _ChatLorebooksSheet extends ConsumerWidget {
  const _ChatLorebooksSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(storageServiceProvider);
    final chat = ref.watch(chatProvider);
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
      activeColor: colors.onSurface,
      thumbColor: colors.surface,
      glyphOnColor: colors.surface,
    );

    final books = storage.getLorebooks();
    final personaBookIds = <String>{};
    if (chat.activePersonaId != null) {
      for (final persona in storage.getPersonas()) {
        if (persona.id == chat.activePersonaId) {
          personaBookIds.addAll(persona.lorebookIds);
          break;
        }
      }
    }

    return LiquidGlassSheetBody(
      title: l10n.lorebooksTitle,
      footer: LiquidGlassPrimaryButton(
        label: l10n.lorebooksManage,
        secondary: true,
        onPressed: () {
          Navigator.of(context).pop();
          context.push('/settings/lorebooks');
        },
      ),
      children: [
        if (books.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: M3EmptyState(
              icon: Icons.menu_book_outlined,
              title: l10n.lorebooksEmpty,
            ),
          )
        else
          for (final book in books)
            LiquidGlassToggleListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 2,
              ),
              style: toggleStyle,
              title: Text(
                book.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              value: chat.lorebookOverrides.containsKey(book.id)
                  ? chat.lorebookOverrides[book.id]!
                  : (personaBookIds.contains(book.id) && book.enabled),
              onChanged: (enabled) {
                HapticFeedback.selectionClick();
                ref
                    .read(chatProvider.notifier)
                    .setLorebookOverride(book.id, enabled);
              },
            ),
      ],
    );
  }
}
