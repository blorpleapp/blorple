import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../code/domain/code_models.dart';
import '../../../code/presentation/widgets/reasoning_level_sheet.dart';
import '../../../code/providers/code_providers.dart';
import '../../../code/services/agent_chat_inference_service.dart';
import '../../../../core/providers.dart';
import '../../../../services/chatgpt_responses_inference_service.dart';
import '../providers/chat_provider.dart';
import '../providers/models_provider.dart';

/// Reasoning pill in the chat composer. Shown when the selected chat model
/// is a ChatGPT plan model, or a coding agent model that reports reasoning
/// levels. For an agent the choice is its default, shared with Settings ›
/// Providers.
class ChatReasoningChip extends ConsumerWidget {
  const ChatReasoningChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(chatProvider.select((s) => s.selectedModel));
    if (ChatGptResponsesInferenceService.isChatGptPlanModel(selected)) {
      return _chatGpt(context, ref, selected);
    }
    final parsed = AgentChatInferenceService.parse(selected);
    if (parsed == null) return const SizedBox.shrink();
    final models =
        ref.watch(cachedAgentModelsProvider)[parsed.kind.wireId] ?? const [];
    final model = models.where((m) => m.id == parsed.modelId).firstOrNull;
    final defaults = ref.watch(agentDefaultsProvider)[parsed.kind.wireId];
    // Per-model levels (Claude) or the agent's session levels (OpenCode).
    final levels = (model?.reasoningLevels.isNotEmpty ?? false)
        ? model!.reasoningLevels
        : (defaults?.reasoningLevels ?? const <String>[]);
    if (levels.length < 2) return const SizedBox.shrink();
    final saved = defaults?.reasoningLevel;
    final current = (saved != null && levels.contains(saved))
        ? saved
        : (model?.defaultReasoning != null &&
                levels.contains(model!.defaultReasoning))
            ? model.defaultReasoning!
            : levels.first;
    return _chip(
      context,
      levels: levels,
      current: current,
      onPicked: (picked) =>
          ref.read(agentDefaultsProvider.notifier).updateDefaults(
                parsed.kind,
                (cur) => cur.copyWith(reasoningLevel: picked),
              ),
    );
  }

  Widget _chatGpt(BuildContext context, WidgetRef ref, String selected) {
    final model = (ref.watch(unifiedModelsProvider).value ?? const [])
        .where((m) => m.id == selected)
        .firstOrNull;
    final reported = model?.reasoningLevels ?? const <String>[];
    // "default" sends no level, so the model decides.
    final levels = [
      'default',
      ...reported.isEmpty
          ? ChatGptResponsesInferenceService.fallbackReasoningLevels
          : reported,
    ];
    final saved = ref.watch(chatGptReasoningProvider);
    return _chip(
      context,
      levels: levels,
      current: levels.contains(saved) ? saved! : levels.first,
      onPicked: (picked) => ref
          .read(chatGptReasoningProvider.notifier)
          .set(picked == levels.first ? null : picked),
    );
  }

  Widget _chip(
    BuildContext context, {
    required List<String> levels,
    required String current,
    required Future<void> Function(String level) onPicked,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Tooltip(
        message: 'Reasoning',
        child: Material(
          color: colors.onSurface.withValues(alpha: 0.08),
          shape: StadiumBorder(
            side: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.3),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              final picked = await showReasoningLevelSheet(
                context,
                levels: levels,
                current: current,
              );
              if (picked != null) await onPicked(picked);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.brain, size: 14, color: colors.onSurface),
                  const SizedBox(width: 6),
                  Text(
                    formatReasoningLevel(current),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    Icons.expand_more_rounded,
                    size: 15,
                    color: colors.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
