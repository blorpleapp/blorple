import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/design_system/pocket_design_system.dart';
import '../../../core/providers.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/lorebook.dart';
import '../services/lorebook_importer.dart';
import '../services/lorebook_trigger_engine.dart';

/// Settings > Prompts & Templates > Lorebooks management screen.
class LorebooksScreen extends ConsumerStatefulWidget {
  const LorebooksScreen({super.key});

  @override
  ConsumerState<LorebooksScreen> createState() => _LorebooksScreenState();
}

class _LorebooksScreenState extends ConsumerState<LorebooksScreen> {
  Future<void> _importLorebook() async {
    final l10n = AppLocalizations.of(context);
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );
    final file = picked?.files.single;
    if (file == null || !mounted) return;
    final bytes = file.bytes ??
        (file.path != null ? await File(file.path!).readAsBytes() : null);
    if (bytes == null || !mounted) return;

    try {
      final fallbackName = p.basenameWithoutExtension(file.name);
      final book = const LorebookImporter().parseWorldInfoBytes(
        bytes,
        fallbackName: fallbackName,
      );
      await ref.read(storageServiceProvider).saveLorebook(book);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.lorebooksImported(book.name)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on LorebookImportException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$error'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showBookEditor(Lorebook? existing) async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController(text: existing?.name ?? '');
    var scanDepth = existing?.scanDepth ?? Lorebook.defaultScanDepth;
    var budgetPercent =
        existing?.budgetPercent ?? Lorebook.defaultBudgetPercent;
    var recursive = existing?.recursive ?? false;
    var advancedExpanded = false;

    final saved = await showGlassSheet<Lorebook>(
      context: context,
      isScrollControlled: true,
      density: GlassDensity.thick,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final colors = theme.colorScheme;
        final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
          activeColor: colors.onSurface,
          thumbColor: colors.surface,
          glyphOnColor: colors.surface,
        );
        return StatefulBuilder(
          builder: (ctx, setModalState) => LiquidGlassSheetBody(
            title: existing == null ? l10n.lorebooksCreate : l10n.lorebooksEdit,
            footer: Row(
              children: [
                Expanded(
                  child: LiquidGlassPrimaryButton(
                    label: l10n.cancel,
                    secondary: true,
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: LiquidGlassPrimaryButton(
                    label: l10n.lorebooksSave,
                    onPressed: () {
                      final cleanName = nameController.text.trim();
                      if (cleanName.isEmpty) return;
                      final now = DateTime.now().toUtc();
                      final book = existing == null
                          ? Lorebook(
                              id: 'lb_${const Uuid().v4().substring(0, 8)}',
                              name: cleanName,
                              scanDepth: scanDepth,
                              budgetPercent: budgetPercent,
                              recursive: recursive,
                              createdAt: now,
                              updatedAt: now,
                            )
                          : existing.copyWith(
                              name: cleanName,
                              scanDepth: scanDepth,
                              budgetPercent: budgetPercent,
                              recursive: recursive,
                              updatedAt: now,
                            );
                      Navigator.of(sheetCtx).pop(book);
                    },
                  ),
                ),
              ],
            ),
            children: [
              PocketMinimalField(
                label: l10n.lorebooksNameLabel,
                controller: nameController,
                maxLines: 1,
                autofocus: existing == null,
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setModalState(() => advancedExpanded = !advancedExpanded);
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.replySettingsAdvanced,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        advancedExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              if (advancedExpanded) ...[
                const SizedBox(height: 8),
                PocketPrecisionBarSlider(
                  label: l10n.lorebooksScanDepth,
                  labelWidth: 104,
                  value: scanDepth.toDouble(),
                  min: 0,
                  max: 20,
                  step: 1,
                  decimals: 0,
                  onChanged: (v) => setModalState(() => scanDepth = v.round()),
                ),
                const SizedBox(height: 16),
                PocketPrecisionBarSlider(
                  label: l10n.lorebooksBudgetPercent,
                  labelWidth: 104,
                  value: budgetPercent.toDouble(),
                  min: 5,
                  max: 60,
                  step: 5,
                  decimals: 0,
                  unit: '%',
                  onChanged: (v) =>
                      setModalState(() => budgetPercent = v.round()),
                ),
                const SizedBox(height: 8),
                LiquidGlassToggleListTile(
                  contentPadding: EdgeInsets.zero,
                  style: toggleStyle,
                  title: Text(l10n.lorebooksRecursive),
                  value: recursive,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setModalState(() => recursive = v);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );

    nameController.dispose();
    if (saved != null && mounted) {
      HapticFeedback.mediumImpact();
      await ref.read(storageServiceProvider).saveLorebook(saved);
    }
  }

  Future<void> _confirmDelete(Lorebook book) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: l10n.lorebooksDeleteTitle,
      message: l10n.lorebooksDeleteMessage(book.name),
      confirmLabel: l10n.lorebooksDeleteAction,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (confirmed && mounted) {
      HapticFeedback.mediumImpact();
      await ref.read(storageServiceProvider).deleteLorebook(book.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageServiceProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
      activeColor: colors.onSurface,
      thumbColor: colors.surface,
      glyphOnColor: colors.surface,
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.lorebooksTitle,
        onBack: () => context.pop(),
        actions: [
          AppIconButton(
            icon: AppIcons.downloadRounded,
            tooltip: l10n.lorebooksImport,
            onPressed: _importLorebook,
          ),
          AppIconButton(
            icon: AppIcons.addRounded,
            tooltip: l10n.lorebooksCreate,
            onPressed: () => _showBookEditor(null),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: storage.lorebooksBoxListenable,
        builder: (context, _) {
          final books = storage.getLorebooks();
          if (books.isEmpty) {
            return Padding(
              padding: EdgeInsets.only(top: topInset),
              child: M3EmptyState(
                icon: Icons.menu_book_outlined,
                title: l10n.lorebooksEmpty,
                action: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  children: [
                    PocketActionButton(
                      label: l10n.lorebooksImport,
                      icon: AppIcons.downloadRounded.material,
                      variant: PocketButtonVariant.secondary,
                      onPressed: _importLorebook,
                    ),
                    PocketActionButton(
                      label: l10n.lorebooksCreate,
                      icon: AppIcons.addRounded.material,
                      variant: PocketButtonVariant.primary,
                      onPressed: () => _showBookEditor(null),
                    ),
                  ],
                ),
              ),
            );
          }

          return EdgeFade(
            top: topInset,
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 32),
              itemCount: books.length,
              itemBuilder: (context, index) {
                final book = books[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassPanel(
                    radius: 22,
                    density: GlassDensity.regular,
                    shadow: false,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  LorebookDetailScreen(lorebookId: book.id),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              const LiquidGlassIconBadge(
                                icon: LucideIcons.bookOpen,
                                tone: GlassIconTone.neutral,
                                size: 42,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      book.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: colors.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.lorebooksEntryCount(
                                        book.entries.length,
                                      ),
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              LiquidGlassToggle(
                                semanticLabel: book.name,
                                value: book.enabled,
                                style: toggleStyle,
                                onChanged: (enabled) {
                                  HapticFeedback.selectionClick();
                                  storage.saveLorebook(
                                    book.copyWith(
                                      enabled: enabled,
                                      updatedAt: DateTime.now().toUtc(),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(width: 4),
                              AppIconButton(
                                icon: AppIcons.editOutlined,
                                size: 20,
                                tooltip: l10n.lorebooksEdit,
                                onPressed: () => _showBookEditor(book),
                              ),
                              AppIconButton(
                                icon: AppIcons.deleteOutlineRounded,
                                size: 20,
                                color: colors.error,
                                tooltip: l10n.lorebooksDelete,
                                onPressed: () => _confirmDelete(book),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Detail screen listing and editing entries of one [Lorebook].
class LorebookDetailScreen extends ConsumerStatefulWidget {
  const LorebookDetailScreen({super.key, required this.lorebookId});

  final String lorebookId;

  @override
  ConsumerState<LorebookDetailScreen> createState() =>
      _LorebookDetailScreenState();
}

class _LorebookDetailScreenState extends ConsumerState<LorebookDetailScreen> {
  String _logicLabel(AppLocalizations l10n, LorebookSelectiveLogic logic) {
    return switch (logic) {
      LorebookSelectiveLogic.andAny => l10n.lorebooksLogicAndAny,
      LorebookSelectiveLogic.andAll => l10n.lorebooksLogicAndAll,
      LorebookSelectiveLogic.notAny => l10n.lorebooksLogicNotAny,
      LorebookSelectiveLogic.notAll => l10n.lorebooksLogicNotAll,
    };
  }

  Future<void> _showEntryEditor(Lorebook book, LorebookEntry? existing) async {
    final l10n = AppLocalizations.of(context);
    final keysController = TextEditingController(
      text: existing?.keys.join(', ') ?? '',
    );
    final contentController = TextEditingController(
      text: existing?.content ?? '',
    );
    final titleController = TextEditingController(
      text: existing?.comment ?? '',
    );
    final secondaryKeysController = TextEditingController(
      text: existing?.secondaryKeys.join(', ') ?? '',
    );
    var constant = existing?.constant ?? false;
    var order = existing?.order ?? 100;
    var selectiveLogic =
        existing?.selectiveLogic ?? LorebookSelectiveLogic.andAny;
    var caseSensitive = existing?.caseSensitive ?? false;
    var matchWholeWords = existing?.matchWholeWords ?? false;
    var advancedExpanded = false;

    final savedEntry = await showGlassSheet<LorebookEntry>(
      context: context,
      isScrollControlled: true,
      density: GlassDensity.thick,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final colors = theme.colorScheme;
        final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
          activeColor: colors.onSurface,
          thumbColor: colors.surface,
          glyphOnColor: colors.surface,
        );
        return StatefulBuilder(
          builder: (ctx, setModalState) => LiquidGlassSheetBody(
            title: existing == null
                ? l10n.lorebooksAddEntry
                : l10n.lorebooksEditEntry,
            footer: Row(
              children: [
                Expanded(
                  child: LiquidGlassPrimaryButton(
                    label: l10n.cancel,
                    secondary: true,
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: LiquidGlassPrimaryButton(
                    label: l10n.lorebooksSave,
                    onPressed: () {
                      final content = contentController.text.trim();
                      if (content.isEmpty) return;
                      final clipped =
                          content.length > LorebookImporter.maxEntryContentChars
                              ? content.substring(
                                  0,
                                  LorebookImporter.maxEntryContentChars,
                                )
                              : content;
                      final entry = LorebookEntry(
                        id: existing?.id ?? const Uuid().v4(),
                        keys: LorebookTriggerEngine.splitKeys(
                          keysController.text,
                        ),
                        secondaryKeys: LorebookTriggerEngine.splitKeys(
                          secondaryKeysController.text,
                        ),
                        selectiveLogic: selectiveLogic,
                        content: clipped,
                        comment: titleController.text.trim(),
                        enabled: existing?.enabled ?? true,
                        constant: constant,
                        caseSensitive: caseSensitive,
                        matchWholeWords: matchWholeWords,
                        order: order,
                        scanDepth: existing?.scanDepth,
                      );
                      Navigator.of(sheetCtx).pop(entry);
                    },
                  ),
                ),
              ],
            ),
            children: [
              PocketMinimalField(
                label: l10n.lorebooksEntryKeys,
                controller: keysController,
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              PocketMinimalField(
                label: l10n.lorebooksEntryContent,
                controller: contentController,
                minLines: 3,
                maxLines: 8,
              ),
              const SizedBox(height: 8),
              LiquidGlassToggleListTile(
                contentPadding: EdgeInsets.zero,
                style: toggleStyle,
                title: Text(l10n.lorebooksEntryConstant),
                value: constant,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setModalState(() => constant = v);
                },
              ),
              const SizedBox(height: 8),
              PocketPrecisionBarSlider(
                label: l10n.lorebooksEntryOrder,
                value: order.toDouble().clamp(0.0, 1000.0),
                min: 0,
                max: 1000,
                step: 1,
                decimals: 0,
                onChanged: (v) => setModalState(() => order = v.round()),
              ),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setModalState(() => advancedExpanded = !advancedExpanded);
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.replySettingsAdvanced,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        advancedExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              if (advancedExpanded) ...[
                const SizedBox(height: 8),
                PocketMinimalField(
                  label: l10n.lorebooksEntryTitle,
                  controller: titleController,
                  maxLines: 1,
                ),
                const SizedBox(height: 12),
                PocketMinimalField(
                  label: l10n.lorebooksEntrySecondaryKeys,
                  controller: secondaryKeysController,
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                PocketGlassSelectRow(
                  label: l10n.lorebooksEntrySelectiveLogic,
                  value: _logicLabel(l10n, selectiveLogic),
                  onTap: () async {
                    final picked = await PocketGlassPickerSheet.show<
                        LorebookSelectiveLogic>(
                      context: sheetCtx,
                      title: l10n.lorebooksEntrySelectiveLogic,
                      selectedValue: selectiveLogic,
                      items: [
                        for (final logic in LorebookSelectiveLogic.values)
                          PocketPickerItem<LorebookSelectiveLogic>(
                            value: logic,
                            title: _logicLabel(l10n, logic),
                          ),
                      ],
                    );
                    if (picked != null) {
                      HapticFeedback.selectionClick();
                      setModalState(() => selectiveLogic = picked);
                    }
                  },
                ),
                const SizedBox(height: 8),
                LiquidGlassToggleListTile(
                  contentPadding: EdgeInsets.zero,
                  style: toggleStyle,
                  title: Text(l10n.lorebooksEntryCaseSensitive),
                  value: caseSensitive,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setModalState(() => caseSensitive = v);
                  },
                ),
                LiquidGlassToggleListTile(
                  contentPadding: EdgeInsets.zero,
                  style: toggleStyle,
                  title: Text(l10n.lorebooksEntryMatchWholeWords),
                  value: matchWholeWords,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setModalState(() => matchWholeWords = v);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );

    keysController.dispose();
    contentController.dispose();
    titleController.dispose();
    secondaryKeysController.dispose();

    if (savedEntry != null && mounted) {
      HapticFeedback.mediumImpact();
      final nextEntries = [...book.entries];
      final idx = nextEntries.indexWhere((e) => e.id == savedEntry.id);
      if (idx >= 0) {
        nextEntries[idx] = savedEntry;
      } else {
        nextEntries.add(savedEntry);
      }
      await ref.read(storageServiceProvider).saveLorebook(
            book.copyWith(
              entries: nextEntries,
              updatedAt: DateTime.now().toUtc(),
            ),
          );
    }
  }

  Future<void> _confirmDeleteEntry(Lorebook book, LorebookEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showGlassConfirmDialog(
      context: context,
      title: l10n.lorebooksDeleteEntryTitle,
      message: l10n.lorebooksDeleteEntryMessage,
      confirmLabel: l10n.lorebooksDeleteAction,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (confirmed && mounted) {
      HapticFeedback.mediumImpact();
      await ref.read(storageServiceProvider).saveLorebook(
            book.copyWith(
              entries: book.entries.where((e) => e.id != entry.id).toList(),
              updatedAt: DateTime.now().toUtc(),
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageServiceProvider);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);
    final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
      activeColor: colors.onSurface,
      thumbColor: colors.surface,
      glyphOnColor: colors.surface,
    );

    return ListenableBuilder(
      listenable: storage.lorebooksBoxListenable,
      builder: (context, _) {
        final book = storage.getLorebook(widget.lorebookId);
        if (book == null) {
          return Scaffold(
            appBar: LiquidGlassDetachedAppBar(
              title: l10n.lorebooksTitle,
              onBack: () => Navigator.of(context).pop(),
            ),
            body: M3EmptyState(
              icon: Icons.menu_book_outlined,
              title: l10n.lorebooksEmpty,
            ),
          );
        }

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassDetachedAppBar(
            title: book.name,
            onBack: () => Navigator.of(context).pop(),
            actions: [
              AppIconButton(
                icon: AppIcons.addRounded,
                tooltip: l10n.lorebooksAddEntry,
                onPressed: () => _showEntryEditor(book, null),
              ),
            ],
          ),
          body: book.entries.isEmpty
              ? Padding(
                  padding: EdgeInsets.only(top: topInset),
                  child: M3EmptyState(
                    icon: Icons.article_outlined,
                    title: l10n.lorebooksEntriesEmpty,
                    action: PocketActionButton(
                      label: l10n.lorebooksAddEntry,
                      icon: AppIcons.addRounded.material,
                      variant: PocketButtonVariant.primary,
                      onPressed: () => _showEntryEditor(book, null),
                    ),
                  ),
                )
              : EdgeFade(
                  top: topInset,
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 32),
                    itemCount: book.entries.length,
                    itemBuilder: (context, index) {
                      final entry = book.entries[index];
                      final heading = entry.comment.isNotEmpty
                          ? entry.comment
                          : (entry.keys.isNotEmpty
                              ? entry.keys.join(', ')
                              : l10n.lorebooksEntryConstant);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GlassPanel(
                          radius: 20,
                          density: GlassDensity.regular,
                          shadow: false,
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => _showEntryEditor(book, entry),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  heading,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                    color: colors.onSurface,
                                                  ),
                                                ),
                                              ),
                                              if (entry.constant) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: colors.onSurface
                                                        .withValues(
                                                            alpha: 0.08),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Text(
                                                    l10n.lorebooksEntryConstant,
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      color: colors.onSurface,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            entry.content,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    LiquidGlassToggle(
                                      semanticLabel: entry.keys.join(', '),
                                      value: entry.enabled,
                                      style: toggleStyle,
                                      onChanged: (enabled) {
                                        HapticFeedback.selectionClick();
                                        final updatedEntries = [
                                          for (final e in book.entries)
                                            if (e.id == entry.id)
                                              e.copyWith(enabled: enabled)
                                            else
                                              e,
                                        ];
                                        storage.saveLorebook(
                                          book.copyWith(
                                            entries: updatedEntries,
                                            updatedAt: DateTime.now().toUtc(),
                                          ),
                                        );
                                      },
                                    ),
                                    AppIconButton(
                                      icon: AppIcons.deleteOutlineRounded,
                                      size: 20,
                                      color: colors.error,
                                      tooltip: l10n.lorebooksDeleteAction,
                                      onPressed: () =>
                                          _confirmDeleteEntry(book, entry),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        );
      },
    );
  }
}
