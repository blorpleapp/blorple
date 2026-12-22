import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/pocket_design_system.dart';
import '../../../core/domain/background_task.dart';
import '../../../core/widgets/model_prerequisite_dialog.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/document.dart';
import '../domain/rag_models.dart';
import '../providers/rag_provider.dart';

class DocumentManagerScreen extends ConsumerWidget {
  const DocumentManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ragDocumentsProvider);
    final setup = state.setup;
    final ready = setup?.ready ?? false;
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Knowledge Base',
        onBack: () =>
            context.canPop() ? context.pop() : context.go('/settings'),
      ),
      body: RefreshIndicator(
        edgeOffset: topInset,
        onRefresh: () async => ref.invalidate(ragDocumentsProvider),
        child: EdgeFade(
          top: topInset,
          bottom: 24,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(top: topInset, bottom: 96),
            children: [
              _SetupCard(setup: setup, isLoading: state.isLoading),
              _SearchOptionsCard(
                options: state.searchOptions,
                hasDocuments: state.documents.isNotEmpty,
                outdatedCount: state.outdatedDocumentsCount,
                isLoading: state.isLoading,
              ),
              if (state.error != null) _ErrorCard(message: state.error!),
              if (state.tasks.isNotEmpty) ...[
                const M3SectionHeader(
                  title: 'Indexing tasks',
                  icon: Icons.pending_actions,
                ),
                ...state.tasks.take(5).map((task) => _TaskCard(task: task)),
              ],
              const M3SectionHeader(
                title: 'Documents',
                icon: Icons.library_books_outlined,
              ),
              if (state.isLoading && state.documents.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.documents.isEmpty)
                M3EmptyState(
                  icon: Icons.description_outlined,
                  title: ready ? 'No documents yet' : 'Finish setup first',
                  description: ready
                      ? null
                      : 'Choose a retrieval mode and install an embedding model.',
                )
              else
                ...state.documents.map(
                  (document) => _DocumentCard(document: document),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: PocketActionButton(
        label: 'Add document',
        icon: AppIcons.add.material,
        height: 52,
        variant: PocketButtonVariant.primary,
        onPressed: !state.isLoading
            ? () => _startAddDocument(context, ref, setup)
            : null,
      ),
    );
  }

  Future<void> _startAddDocument(
    BuildContext context,
    WidgetRef ref,
    RagSetupStatus? setup,
  ) async {
    if (setup?.ready == true) {
      await _pickDocument(context, ref);
      return;
    }
    final modelId =
        setup?.embeddingModelId ?? supportedEmbeddingModels.first.id;
    final result = await _showEmbeddingSetup(context, modelId);
    if (!context.mounted) return;
    if (result == ModelPrerequisiteResult.installed) {
      await ref.read(ragDocumentsProvider.notifier).refresh();
      if (context.mounted) await _pickDocument(context, ref);
    } else if (result == ModelPrerequisiteResult.chooseAnother) {
      await context.push('/settings/model-catalog?query=Embeddings');
      ref.invalidate(ragDocumentsProvider);
    }
  }

  Future<void> _pickDocument(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'txt', 'md', 'csv'],
    );
    final path = result?.files.single.path;
    if (path == null) return;
    await ref.read(ragDocumentsProvider.notifier).ingestFile(File(path));
    if (!context.mounted) return;
    final current = ref.read(ragDocumentsProvider);
    final l10n = AppLocalizations.of(context);
    final message = current.lastOperationCancelled
        ? l10n.ragIndexingCancelled
        : current.error == null
            ? 'Document indexed and ready for retrieval.'
            : 'Document indexing stopped: ${current.error}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _SetupCard extends ConsumerWidget {
  final RagSetupStatus? setup;
  final bool isLoading;

  const _SetupCard({required this.setup, required this.isLoading});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mode = setup?.mode ?? RagRetrievalMode.keyword;
    final selectedModel = setup?.embeddingModelId;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GlassPanel(
        radius: 26,
        density: GlassDensity.regular,
        shadow: true,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIcon(AppIcons.tune, color: colors.onSurface),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Retrieval setup',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  _StatusBadge(ready: setup?.ready ?? false),
                ],
              ),
              const SizedBox(height: 14),
              PocketGlassSegmentedControl<RagRetrievalMode>(
                selected: mode,
                height: 44,
                options: RagRetrievalMode.values
                    .map(
                      (value) => PocketSegmentOption(
                        value: value,
                        label: value.label,
                      ),
                    )
                    .toList(growable: false),
                onChanged: (next) {
                  if (isLoading) return;
                  ref.read(ragDocumentsProvider.notifier).configure(
                        mode: next,
                        embeddingModelId: next.requiresEmbedding
                            ? selectedModel ?? supportedEmbeddingModels.first.id
                            : null,
                      );
                },
              ),
              if (mode.requiresEmbedding) ...[
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final activeId =
                        selectedModel ?? supportedEmbeddingModels.first.id;
                    final activeModel = supportedEmbeddingModels.firstWhere(
                      (m) => m.id == activeId,
                      orElse: () => supportedEmbeddingModels.first,
                    );
                    return PocketGlassSelectRow(
                      label: 'Embedding model',
                      value: activeModel.name,
                      metaBadge: '${activeModel.catalogSizeMb} MB',
                      onTap: isLoading
                          ? null
                          : () async {
                              final modelId =
                                  await PocketGlassPickerSheet.show<String>(
                                context: context,
                                title: 'Embedding model',
                                selectedValue: activeId,
                                items: supportedEmbeddingModels
                                    .map(
                                      (model) => PocketPickerItem<String>(
                                        value: model.id,
                                        title: model.name,
                                        trailingMeta:
                                            '${model.catalogSizeMb} MB',
                                        icon: AppIcons.memoryRounded.material,
                                        iconTone: GlassIconTone.neutral,
                                      ),
                                    )
                                    .toList(growable: false),
                              );
                              if (modelId != null) {
                                ref
                                    .read(ragDocumentsProvider.notifier)
                                    .configure(
                                      mode: mode,
                                      embeddingModelId: modelId,
                                    );
                              }
                            },
                    );
                  },
                ),
                if (!(setup?.embeddingModelInstalled ?? false)) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      PocketActionButton(
                        label: 'Download & continue',
                        icon: AppIcons.downloadOutlined.material,
                        variant: PocketButtonVariant.primary,
                        onPressed: () => _downloadRequiredModel(
                          context,
                          ref,
                          selectedModel ?? supportedEmbeddingModels.first.id,
                        ),
                      ),
                      PocketActionButton(
                        label: 'Choose another',
                        variant: PocketButtonVariant.secondary,
                        onPressed: () => context.push(
                          '/settings/model-catalog?query=Embeddings',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _downloadRequiredModel(
    BuildContext context,
    WidgetRef ref,
    String modelId,
  ) async {
    final result = await _showEmbeddingSetup(context, modelId);
    if (!context.mounted) return;
    if (result == ModelPrerequisiteResult.installed) {
      await ref.read(ragDocumentsProvider.notifier).refresh();
    } else if (result == ModelPrerequisiteResult.chooseAnother) {
      await context.push('/settings/model-catalog?query=Embeddings');
      ref.invalidate(ragDocumentsProvider);
    }
  }
}

class _SearchOptionsCard extends ConsumerWidget {
  final RagSearchOptions options;
  final bool hasDocuments;
  final int outdatedCount;
  final bool isLoading;

  const _SearchOptionsCard({
    required this.options,
    required this.hasDocuments,
    required this.outdatedCount,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
      activeColor: colors.onSurface,
      thumbColor: colors.surface,
      glyphOnColor: colors.surface,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GlassPanel(
        radius: 26,
        density: GlassDensity.regular,
        shadow: true,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppIcon(AppIcons.searchRounded, color: colors.onSurface),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.ragSearchOptionsTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.ragSearchSourcesLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                PocketGlassSegmentedControl<RagSourceFilter>(
                  selected: options.sourceFilter,
                  height: 42,
                  options: [
                    PocketSegmentOption(
                      value: RagSourceFilter.documents,
                      label: l10n.ragSourceDocuments,
                    ),
                    PocketSegmentOption(
                      value: RagSourceFilter.memories,
                      label: l10n.ragSourceMemories,
                    ),
                    PocketSegmentOption(
                      value: RagSourceFilter.both,
                      label: l10n.ragSourceBoth,
                    ),
                  ],
                  onChanged: (next) {
                    ref.read(ragDocumentsProvider.notifier).updateSearchOptions(
                          options.copyWith(sourceFilter: next),
                        );
                  },
                ),
                const SizedBox(height: 8),
                LiquidGlassToggleListTile(
                  contentPadding: EdgeInsets.zero,
                  style: toggleStyle,
                  title: Text(l10n.ragQueryRewriteTitle),
                  value: options.queryRewriteEnabled,
                  onChanged: (enabled) {
                    ref.read(ragDocumentsProvider.notifier).updateSearchOptions(
                          options.copyWith(
                            queryRewriteEnabled: enabled,
                            hydeEnabled: enabled ? options.hydeEnabled : false,
                          ),
                        );
                  },
                ),
                LiquidGlassToggleListTile(
                  contentPadding: const EdgeInsets.only(left: 20),
                  style: toggleStyle,
                  title: Text(l10n.ragHydeTitle),
                  value: options.hydeEnabled,
                  onChanged: options.queryRewriteEnabled
                      ? (enabled) {
                          ref
                              .read(ragDocumentsProvider.notifier)
                              .updateSearchOptions(
                                options.copyWith(hydeEnabled: enabled),
                              );
                        }
                      : null,
                ),
                LiquidGlassToggleListTile(
                  contentPadding: EdgeInsets.zero,
                  style: toggleStyle,
                  title: Text(l10n.ragListwiseRerankTitle),
                  value: options.rerankingEnabled,
                  onChanged: (enabled) {
                    ref.read(ragDocumentsProvider.notifier).updateSearchOptions(
                          options.copyWith(rerankingEnabled: enabled),
                        );
                  },
                ),
                if (hasDocuments) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: PocketActionButton(
                      label: outdatedCount > 0
                          ? '${l10n.ragReindexDocuments} ($outdatedCount)'
                          : l10n.ragReindexDocuments,
                      icon: AppIcons.refreshRounded.material,
                      height: 44,
                      variant: PocketButtonVariant.secondary,
                      onPressed: isLoading
                          ? null
                          : () async {
                              final summary = await ref
                                  .read(ragDocumentsProvider.notifier)
                                  .reindexAllDocuments(
                                    onlyOutdated: outdatedCount > 0,
                                  );
                              if (!context.mounted || summary == null) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.ragReindexDone(summary.reindexedCount),
                                  ),
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<ModelPrerequisiteResult?> _showEmbeddingSetup(
  BuildContext context,
  String modelId,
) {
  return showModelPrerequisiteDialog(
    context: context,
    modelId: modelId,
    title: 'Set up document search',
    explanation:
        'Blorple needs this local embedding model to understand and search your documents. After verification, the interrupted document flow continues automatically.',
  );
}

class _StatusBadge extends StatelessWidget {
  final bool ready;
  const _StatusBadge({required this.ready});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: ready
              ? colors.onSurface.withValues(alpha: 0.10)
              : colors.errorContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          ready ? 'Ready' : 'Setup needed',
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: ready ? colors.onSurface : colors.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class _TaskCard extends ConsumerWidget {
  final BackgroundTask task;
  const _TaskCard({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final isActive = task.state == BackgroundTaskState.running ||
        task.state == BackgroundTaskState.queued;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GlassPanel(
        radius: 22,
        density: GlassDensity.regular,
        shadow: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      task.title,
                      style: theme.textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (task.totalUnits != null && task.totalUnits! > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${task.completedUnits}/${task.totalUnits}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (isActive) ...[
                    const SizedBox(width: 8),
                    PocketActionButton(
                      label: l10n.ragCancelIndexing,
                      height: 32,
                      variant: PocketButtonVariant.secondary,
                      onPressed: () => ref
                          .read(ragDocumentsProvider.notifier)
                          .cancelTask(task.id),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(task.phase),
              if (isActive || task.progress != null) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(value: task.progress),
              ],
              if (task.failure != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${task.failure!.message} ${task.failure!.action}',
                  style: TextStyle(color: colors.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentCard extends ConsumerWidget {
  final IngestedDocument document;
  const _DocumentCard({required this.document});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final pageCount = document.metadata['pageCount'] as int?;
    final mode = RagRetrievalMode.parse(
      document.metadata['retrievalMode'] as String?,
    );
    final needsReview = document.hasPagesNeedingReview;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: GlassPanel(
        radius: 22,
        density: GlassDensity.regular,
        shadow: false,
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            minVerticalPadding: 12,
            leading: AppIcon(AppIcons.description, color: colors.onSurface),
            title: Text(document.title, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              '${pageCount ?? 1} page${pageCount == 1 ? '' : 's'} · '
              '${document.totalChunks} chunks · ${mode.label}',
            ),
            trailing: needsReview
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      l10n.ragNeedsReview,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : null,
            onTap: () => _showDetails(context, ref),
          ),
        ),
      ),
    );
  }

  Future<void> _showDetails(BuildContext context, WidgetRef ref) async {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final ocrConfidences = document.ocrPageConfidences;
    final reviewPages = document.ocrNeedsReviewPages.toSet();
    final sortedOcrPages = ocrConfidences.keys.toList()..sort();
    final usedOcr = document.metadata['ocr'] == true;

    await showGlassSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(document.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text('File: ${document.filename}'),
              Text('Size: ${document.sizeBytes} bytes'),
              Text('Pages: ${document.metadata['pageCount'] ?? 1}'),
              Text('Chunks: ${document.totalChunks}'),
              Text('Mode: ${document.metadata['retrievalMode'] ?? 'legacy'}'),
              if (document.metadata['embeddingModelId'] != null)
                Text(
                  'Embedding model: ${document.metadata['embeddingModelId']}',
                ),
              Text('Indexed: ${document.ingestedAt.toLocal()}'),
              if (usedOcr) ...[
                const SizedBox(height: 14),
                Text(
                  l10n.ragOcrConfidenceSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                if (sortedOcrPages.isEmpty)
                  Text(
                    l10n.ragOcrConfidenceUnavailable,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  )
                else
                  ...sortedOcrPages.map((page) {
                    final percent = (ocrConfidences[page]! * 100).round();
                    final flagged = reviewPages.contains(page);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Text(l10n.ragOcrPageConfidence(page, percent)),
                          if (flagged) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.errorContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                l10n.ragNeedsReview,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.onErrorContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: PocketActionButton(
                  label: l10n.ragReindexDocument,
                  icon: AppIcons.refreshRounded.material,
                  height: 48,
                  variant: PocketButtonVariant.secondary,
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await ref
                        .read(ragDocumentsProvider.notifier)
                        .reindexDocument(document.id);
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: PocketActionButton(
                  label: 'Delete local index',
                  icon: AppIcons.deleteOutline.material,
                  height: 48,
                  variant: PocketButtonVariant.danger,
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await ref
                        .read(ragDocumentsProvider.notifier)
                        .deleteDocument(document.id);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GlassPanel(
        radius: 22,
        density: GlassDensity.regular,
        shadow: false,
        child: Container(
          color: colors.errorContainer.withValues(alpha: 0.7),
          padding: const EdgeInsets.all(16),
          child: Text(
            '$message\nReview setup or retry the last task.',
            style: TextStyle(color: colors.onErrorContainer),
          ),
        ),
      ),
    );
  }
}
