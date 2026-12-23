import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/local_memory_service.dart';
import '../../../../services/rag_service.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';

class MemoryInspectorScreen extends ConsumerStatefulWidget {
  const MemoryInspectorScreen({super.key});

  @override
  ConsumerState<MemoryInspectorScreen> createState() =>
      _MemoryInspectorScreenState();
}

class _MemoryInspectorScreenState extends ConsumerState<MemoryInspectorScreen> {
  MemoryType? _selectedCategory;

  /// Adds a memory, or edits and deletes [entry] when one is given.
  void _showMemoryDialog([UserMemoryEntry? entry]) {
    final l10n = AppLocalizations.of(context);
    final service = LocalMemoryService();
    final controller = TextEditingController(text: entry?.fact);
    var category = entry?.type ?? MemoryType.personalFact;

    showGlassDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => GlassDialog.alert(
          title: Text(
            entry == null ? l10n.memoriesAdd : l10n.ragEditMemoryTitle,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PocketGlassSelectRow(
                label: l10n.memoriesCategory,
                value: _typeName(l10n, category),
                onTap: () async {
                  final picked = await PocketGlassPickerSheet.show<MemoryType>(
                    context: dialogContext,
                    title: l10n.memoriesCategory,
                    selectedValue: category,
                    items: [
                      for (final type in MemoryType.values)
                        PocketPickerItem<MemoryType>(
                          value: type,
                          title: _typeName(l10n, type),
                          icon: Icons.label_outline,
                        ),
                    ],
                  );
                  if (picked != null) {
                    setDialogState(() => category = picked);
                  }
                },
              ),
              const SizedBox(height: 12),
              PocketMinimalField(
                label: l10n.memoriesFact,
                controller: controller,
                minLines: 2,
              ),
            ],
          ),
          actions: [
            PocketActionButton(
              label: entry == null ? l10n.cancel : l10n.memoriesDelete,
              variant: PocketButtonVariant.secondary,
              onPressed: () async {
                if (entry != null) await service.deleteMemory(entry.id);
                if (mounted) setState(() {});
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
            ),
            PocketActionButton(
              label: l10n.ragSaveChanges,
              onPressed: () async {
                final fact = controller.text.trim();
                if (fact.isEmpty) return;
                if (entry == null) {
                  final now = DateTime.now();
                  await service.saveMemory(
                    UserMemoryEntry(
                      id: 'mem_${now.millisecondsSinceEpoch}',
                      type: category,
                      subject: 'user',
                      fact: fact,
                      confidence: 1.0,
                      createdAt: now,
                    ),
                  );
                } else {
                  await service.editMemory(
                    entry.id,
                    fact: fact,
                    type: category,
                  );
                }
                if (mounted) setState(() {});
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _typeName(AppLocalizations l10n, MemoryType type) =>
      switch (type) {
        MemoryType.personalFact => l10n.memoriesTypeFact,
        MemoryType.preference => l10n.memoriesTypePreference,
        MemoryType.project => l10n.memoriesTypeProject,
        MemoryType.people => l10n.memoriesTypePerson,
        MemoryType.goal => l10n.memoriesTypeGoal,
        MemoryType.writingStyle => l10n.memoriesTypeStyle,
        MemoryType.reusableInstruction => l10n.memoriesTypeInstruction,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final toggleStyle = LiquidGlassToggleStyle.compact.copyWith(
      activeColor: colors.onSurface,
      thumbColor: colors.surface,
      glyphOnColor: colors.surface,
    );
    final memoryService = LocalMemoryService();
    ref.watch(ragServiceProvider);
    final memories = memoryService.getMemories(type: _selectedCategory);
    final storage = ref.watch(storageServiceProvider);
    final autoExtraction = storage.getSetting(
          AppConstants.autoMemoryExtractionKey,
          defaultValue: false,
        ) ==
        true;

    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.memoriesTitle,
        actions: [
          AppIconButton(
            icon: AppIcons.addRounded,
            tooltip: l10n.memoriesAdd,
            size: 19,
            onPressed: _showMemoryDialog,
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.only(top: topInset),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GlassPanel(
                radius: 22,
                child: Material(
                  type: MaterialType.transparency,
                  child: LiquidGlassToggleListTile(
                    style: toggleStyle,
                    title: Text(l10n.memoriesAuto),
                    value: autoExtraction,
                    onChanged: (value) async {
                      await storage.saveSetting(
                        AppConstants.autoMemoryExtractionKey,
                        value,
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Category filter pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Semantics(
                      selected: _selectedCategory == null,
                      child: PocketActionButton(
                        label: l10n.memoriesAll,
                        height: 36,
                        variant: _selectedCategory == null
                            ? PocketButtonVariant.primary
                            : PocketButtonVariant.secondary,
                        onPressed: () =>
                            setState(() => _selectedCategory = null),
                      )),
                  const SizedBox(width: 8),
                  ...MemoryType.values.map((cat) {
                    final selected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Semantics(
                          selected: selected,
                          child: PocketActionButton(
                            label: _typeName(l10n, cat),
                            height: 36,
                            variant: selected
                                ? PocketButtonVariant.primary
                                : PocketButtonVariant.secondary,
                            onPressed: () {
                              setState(() {
                                _selectedCategory = selected ? null : cat;
                              });
                            },
                          )),
                    );
                  }),
                ],
              ),
            ),
            Expanded(
              child: memories.isEmpty
                  ? M3EmptyState(
                      icon: AppIcons.psychologyOutlined.material,
                      title: l10n.memoriesEmpty,
                    )
                  : ScrollFade(
                      child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: memories.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final mem = memories[index];
                        return GlassPanel(
                          radius: 20,
                          child: Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                              title: Text(mem.fact),
                              subtitle: Text(
                                '${_typeName(l10n, mem.type)} · ${MaterialLocalizations.of(context).formatMediumDate(mem.createdAt)}',
                              ),
                              onTap: () => _showMemoryDialog(mem),
                              trailing: LiquidGlassToggle(
                                semanticLabel: mem.fact,
                                value: mem.enabled,
                                style: toggleStyle,
                                onChanged: (value) async {
                                  await memoryService.toggleMemory(
                                    mem.id,
                                    value,
                                  );
                                  if (mounted) setState(() {});
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    )),
            ),
          ],
        ),
      ),
    );
  }
}
