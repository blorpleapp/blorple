import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../chat/domain/models/system_prompt.dart';

class SystemPromptDetailsScreen extends ConsumerStatefulWidget {
  final String? promptId;

  const SystemPromptDetailsScreen({super.key, this.promptId});

  @override
  ConsumerState<SystemPromptDetailsScreen> createState() =>
      _SystemPromptDetailsScreenState();
}

class _SystemPromptDetailsScreenState
    extends ConsumerState<SystemPromptDetailsScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  final _formKey = GlobalKey<FormState>();
  SystemPrompt? _existingPrompt;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _contentController = TextEditingController();
    _loadPrompt();
  }

  void _loadPrompt() {
    if (widget.promptId == null || widget.promptId == 'new') {
      return;
    }

    final storage = ref.read(storageServiceProvider);
    final prompts = storage.getSystemPrompts();
    try {
      _existingPrompt = prompts.firstWhere((p) => p.id == widget.promptId);
      _titleController.text = _existingPrompt!.title;
      _contentController.text = _existingPrompt!.content;
    } catch (e) {
      // Prompt not found, handle error or treat as new
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _savePrompt() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);

    HapticFeedback.mediumImpact();

    final storage = ref.read(storageServiceProvider);
    final newPrompt = SystemPrompt(
      id: _existingPrompt?.id ?? const Uuid().v4(),
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
    );

    await storage.saveSystemPrompt(newPrompt);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _existingPrompt == null
                ? l10n.settingsPromptCreated
                : l10n.settingsPromptUpdated,
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    }
  }

  Future<void> _deletePrompt() async {
    if (_existingPrompt == null) return;
    final l10n = AppLocalizations.of(context);

    final confirm = await showGlassDialog<bool>(
      context: context,
      builder: (context) => GlassDialog.alert(
        title: Text(l10n.settingsPromptDeleteTitle),
        content: Text(
          l10n.settingsPromptDeleteBody(_existingPrompt!.title),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: Text(l10n.historyDelete),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final storage = ref.read(storageServiceProvider);
      await storage.deleteSystemPrompt(_existingPrompt!.id);
      if (mounted) {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = _existingPrompt == null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title:
            isNew ? l10n.settingsPromptNewTitle : l10n.settingsPromptEditTitle,
        onBack: () => context.pop(),
        actions: [
          if (!isNew)
            IconButton(
              icon: AppIcon(AppIcons.deleteOutline,
                  color: theme.colorScheme.error),
              tooltip: l10n.settingsPromptDeleteTooltip,
              onPressed: _deletePrompt,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _savePrompt,
        icon: const AppIcon(AppIcons.save),
        label: Text(l10n.projectSave),
      ),
      body: AppBarFade(
          child: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            LiquidGlassDetachedAppBar.bodyInset(context) + 16,
            16,
            16,
          ),
          children: [
            Text(
              l10n.settingsPromptDetailsHeader,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: l10n.lorebooksEntryTitle,
                hintText: l10n.settingsPromptTitleHint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const AppIcon(AppIcons.title),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.settingsPromptTitleRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Text(
              l10n.settingsPromptInstructionsHeader,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.settingsPromptInstructionsSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contentController,
              decoration: InputDecoration(
                hintText: l10n.settingsPromptContentHint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                alignLabelWithHint: true,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.3,
                ),
              ),
              maxLines: 15,
              minLines: 8,
              textAlignVertical: TextAlignVertical.top,
              textCapitalization: TextCapitalization.sentences,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.settingsPromptContentRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 80), // Space for FAB
          ],
        ),
      )),
    );
  }
}
