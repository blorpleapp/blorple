import 'package:pocketllm_lite/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/ollama_service.dart';
import '../../../chat/presentation/providers/models_provider.dart';

class ModelSettingsDialog extends ConsumerStatefulWidget {
  final String modelName;

  /// True when configuring a remote Ollama model, which enables the
  /// user-asserted "Treat as vision model" override. On-device models always
  /// follow their local manifest truth.
  final bool isOllamaModel;

  const ModelSettingsDialog({
    super.key,
    required this.modelName,
    this.isOllamaModel = false,
  });

  @override
  ConsumerState<ModelSettingsDialog> createState() =>
      _ModelSettingsDialogState();
}

class _ModelSettingsDialogState extends ConsumerState<ModelSettingsDialog> {
  late TextEditingController _systemPromptController;
  double _temperature = 0.7;
  double _topP = 0.9;
  int _topK = 40;
  bool _treatAsVisionModel = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _systemPromptController = TextEditingController();
    _loadSettings();
  }

  @override
  void dispose() {
    _systemPromptController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final storage = ref.read(storageServiceProvider);
    final key = '${AppConstants.modelSettingsPrefixKey}${widget.modelName}';
    final settings = storage.getSetting(key);

    if (settings != null && settings is Map) {
      if (mounted) {
        setState(() {
          _systemPromptController.text = settings['systemPrompt'] ?? '';
          _temperature = (settings['temperature'] as num?)?.toDouble() ?? 0.7;
          _topP = (settings['topP'] as num?)?.toDouble() ?? 0.9;
          _topK = (settings['topK'] as num?)?.toInt() ?? 40;
          _treatAsVisionModel = widget.isOllamaModel &&
              settings[OllamaVisionOverride.settingField] == true;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    final storage = ref.read(storageServiceProvider);
    final key = '${AppConstants.modelSettingsPrefixKey}${widget.modelName}';

    final existing = storage.getSetting(key);
    final settings = existing is Map
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{};
    settings['systemPrompt'] = _systemPromptController.text;
    settings['temperature'] = _temperature;
    settings['topP'] = _topP;
    settings['topK'] = _topK;
    if (widget.isOllamaModel) {
      if (_treatAsVisionModel) {
        settings[OllamaVisionOverride.settingField] = true;
      } else {
        settings.remove(OllamaVisionOverride.settingField);
      }
    }

    await storage.saveSetting(key, settings);
    if (widget.isOllamaModel) {
      ref.invalidate(unifiedModelsProvider);
    }

    if (mounted) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Settings saved for ${widget.modelName}')),
      );
    }
  }

  void _showPresetsDialog() {
    final storage = ref.read(storageServiceProvider);
    final presets = storage.getSystemPrompts();

    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        title: const Text('Select System Prompt'),
        content: SizedBox(
          width: double.maxFinite,
          child: presets.isEmpty
              ? const Text(
                  'No presets found. Create one in Settings > Prompts.',
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: presets.length,
                  itemBuilder: (context, index) {
                    final preset = presets[index];
                    return ListTile(
                      title: Text(preset.title),
                      subtitle: Text(
                        preset.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () {
                        setState(() {
                          _systemPromptController.text = preset.content;
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const GlassDialog.alert(
        content: SizedBox(
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final theme = Theme.of(context);

    return GlassDialog.alert(
      title: Text('Settings: ${widget.modelName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'System Prompt',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: _showPresetsDialog,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurface,
                  ),
                  child: const Text('Load Preset'),
                ),
              ],
            ),
            TextField(
              controller: _systemPromptController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Enter system prompt...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (widget.isOllamaModel) ...[
              LiquidGlassToggleListTile(
                contentPadding: EdgeInsets.zero,
                style: LiquidGlassToggleStyle.compact.copyWith(
                  activeColor: theme.colorScheme.onSurface,
                  thumbColor: theme.colorScheme.surface,
                  glyphOnColor: theme.colorScheme.surface,
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        AppLocalizations.of(context).ollamaTreatAsVisionTitle,
                      ),
                    ),
                    if (_treatAsVisionModel) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppLocalizations.of(context).ollamaVisionSetByYou,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                value: _treatAsVisionModel,
                onChanged: (val) {
                  HapticFeedback.selectionClick();
                  setState(() => _treatAsVisionModel = val);
                },
              ),
              const SizedBox(height: 4),
            ],
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: const Text('Advanced Parameters'),
                childrenPadding: const EdgeInsets.symmetric(
                  horizontal: 0,
                  vertical: 8,
                ),
                children: widget.modelName.startsWith('chatgpt_plan::')
                    ? [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Using ChatGPT plan. Sampling sliders (Temperature, '
                            'Top P, Top K) are managed automatically by the '
                            'OpenAI Responses API for ChatGPT plan models.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ]
                    : [
                        PocketPrecisionBarSlider(
                          label: 'Temperature',
                          hint:
                              'Higher values make output more random/creative.',
                          value: _temperature,
                          min: 0.0,
                          max: 1.0,
                          step: 0.1,
                          decimals: 1,
                          onChanged: (val) =>
                              setState(() => _temperature = val),
                        ),
                        const SizedBox(height: 14),
                        PocketPrecisionBarSlider(
                          label: 'Top P',
                          hint: 'Controls diversity via nucleus sampling.',
                          value: _topP,
                          min: 0.0,
                          max: 1.0,
                          step: 0.05,
                          decimals: 2,
                          onChanged: (val) => setState(() => _topP = val),
                        ),
                        const SizedBox(height: 14),
                        PocketPrecisionBarSlider(
                          label: 'Top K',
                          hint:
                              'Limits the next token selection to K most likely tokens.',
                          value: _topK.toDouble(),
                          min: 1,
                          max: 100,
                          step: 1,
                          decimals: 0,
                          onChanged: (val) =>
                              setState(() => _topK = val.round()),
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        PocketActionButton(
          label: 'Cancel',
          variant: PocketButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PocketActionButton(
          label: 'Save',
          variant: PocketButtonVariant.primary,
          onPressed: _saveSettings,
        ),
      ],
    );
  }
}
