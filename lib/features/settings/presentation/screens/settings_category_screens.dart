// ignore_for_file: deprecated_member_use

import '../../../../core/build_config.dart';
import '../../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../../../../core/widgets/update_dialog.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/update_service.dart';
import '../../../chat/presentation/providers/models_provider.dart';
import '../../../chat/presentation/providers/prompt_enhancer_provider.dart';
import '../widgets/export_dialog.dart';
import '../widgets/import_dialog.dart';
import 'providers_settings_screen.dart';

export 'customization_screen.dart' show AppearanceThemesSettingsScreen;
export 'providers_settings_screen.dart' show ProvidersSettingsScreen;

// ==========================================
// 1. PROMPTS & TEMPLATES SETTINGS SCREEN
// ==========================================
class PromptsTemplatesSettingsScreen extends ConsumerWidget {
  const PromptsTemplatesSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final modelsAsync = ref.watch(unifiedModelsProvider);
    final enhancerState = ref.watch(promptEnhancerProvider);
    final selectedModel = enhancerState.selectedModelId;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.settingsPromptsTemplatesTitle,
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: l10n.settingsManageAiPersonas,
                icon: AppIcons.faceRetouchingNatural,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/personas');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsManageAgentSkills,
                icon: AppIcons.extensionRounded,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/skills');
                },
              ),
              _GlassSettingsTile(
                title: l10n.lorebooksTitle,
                icon: AppIcons.bookOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/lorebooks');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsManageSystemPrompts,
                icon: AppIcons.editNote,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/prompts');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsMessageTemplates,
                icon: AppIcons.bolt,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/templates');
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 10),
            child: Text(
              l10n.settingsPromptEnhancer,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          GlassPanel(
            radius: 26,
            density: GlassDensity.regular,
            shadow: true,
            child: Material(
              type: MaterialType.transparency,
              child: Theme(
                data: theme.copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  initiallyExpanded: false,
                  title: Text(
                    l10n.settingsEnhancerModel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    selectedModel ?? l10n.settingsNone,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  leading: AppIcon(
                    AppIcons.autoAwesome,
                    color: theme.colorScheme.onSurface,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: OutlinedButton.icon(
                        onPressed: () => _showEditEnhancerPromptDialog(context),
                        icon: const AppIcon(AppIcons.edit, size: 18),
                        label: Text(l10n.settingsViewEnhancerPrompt),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.onSurface,
                          shape: const StadiumBorder(),
                          minimumSize: const Size(double.infinity, 42),
                        ),
                      ),
                    ),
                    modelsAsync.when(
                      data: (models) {
                        if (models.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              l10n.settingsNoVerifiedModelsAvailable,
                            ),
                          );
                        }
                        return Column(
                          children: [
                            RadioListTile<String?>(
                              title: Text(l10n.settingsNoneDisabled),
                              value: null,
                              groupValue: selectedModel,
                              onChanged: (val) {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(promptEnhancerProvider.notifier)
                                    .setSelectedModel(null);
                              },
                            ),
                            ...models.map(
                              (m) => RadioListTile<String>(
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        m.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${(m.size / 1024 / 1024 / 1024).toStringAsFixed(1)} GB',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                value: m.id,
                                groupValue: selectedModel,
                                onChanged: (val) {
                                  HapticFeedback.selectionClick();
                                  ref
                                      .read(promptEnhancerProvider.notifier)
                                      .setSelectedModel(val);
                                },
                              ),
                            ),
                          ],
                        );
                      },
                      loading: () => const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          l10n.settingsErrorPrefix('$e'),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditEnhancerPromptDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller =
        TextEditingController(text: AppConstants.promptEnhancerSystemPrompt);

    showGlassDialog(
      context: context,
      builder: (context) => GlassDialog.alert(
        title: Text(l10n.settingsEnhancerSystemPromptTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsEnhancerPromptIntro,
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 10,
                readOnly: true,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                  filled: true,
                  fillColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.3),
                ),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .tertiaryContainer
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    AppIcon(AppIcons.infoOutline,
                        size: 16,
                        color: Theme.of(context).colorScheme.tertiary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.settingsEnhancerPromptNote,
                        style: TextStyle(
                          fontSize: 11,
                          color:
                              Theme.of(context).colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.errorLogClose),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 2. PROVIDERS SETTINGS SCREEN
// ==========================================
typedef ModelsInferenceSettingsScreen = ProvidersSettingsScreen;

// ==========================================
// 3. KNOWLEDGE & SEARCH SETTINGS SCREEN
// ==========================================
class KnowledgeSearchSettingsScreen extends ConsumerStatefulWidget {
  const KnowledgeSearchSettingsScreen({super.key});

  @override
  ConsumerState<KnowledgeSearchSettingsScreen> createState() =>
      _KnowledgeSearchSettingsScreenState();
}

class _KnowledgeSearchSettingsScreenState
    extends ConsumerState<KnowledgeSearchSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.settingsKnowledgeSearchTitle,
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: l10n.settingsKnowledgeBase,
                icon: AppIcons.libraryBooks,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/document-manager');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsWebSearchProviders,
                icon: AppIcons.searchRounded,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/tool-permissions');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 4. CHATS & DATA MANAGEMENT SCREEN
// ==========================================
class ChatsDataSettingsScreen extends ConsumerStatefulWidget {
  const ChatsDataSettingsScreen({super.key});

  @override
  ConsumerState<ChatsDataSettingsScreen> createState() =>
      _ChatsDataSettingsScreenState();
}

class _ChatsDataSettingsScreenState
    extends ConsumerState<ChatsDataSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final storage = ref.watch(storageServiceProvider);
    final autoSave =
        storage.getSetting(AppConstants.autoSaveChatsKey, defaultValue: true);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.settingsChatsDataTitle,
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              LiquidGlassToggleListTile(
                title: Text(l10n.settingsAutoSaveChats),
                value: autoSave,
                onChanged: (val) async {
                  HapticFeedback.lightImpact();
                  await storage.saveSetting(AppConstants.autoSaveChatsKey, val);
                  setState(() {});
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsExportData,
                icon: AppIcons.download,
                onTap: () {
                  HapticFeedback.lightImpact();
                  showGlassDialog(
                    context: context,
                    builder: (context) => const ExportDialog(),
                  );
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsImportData,
                icon: AppIcons.upload,
                onTap: () {
                  HapticFeedback.lightImpact();
                  showGlassDialog(
                    context: context,
                    builder: (context) => const ImportDialog(),
                  );
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsStarredMessages,
                icon: AppIcons.starOutline,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/starred-messages');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsMediaGallery,
                icon: AppIcons.photoLibraryOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/media-gallery');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsTagManagement,
                icon: AppIcons.labelOutline,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/tags');
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: l10n.settingsClearAllHistory,
                icon: AppIcons.deleteSweepRounded,
                destructive: true,
                onTap: () async {
                  HapticFeedback.mediumImpact();
                  final confirm = await showGlassConfirmDialog(
                    context: context,
                    title: l10n.settingsClearAllHistoryTitle,
                    message: l10n.settingsClearAllHistoryBody,
                    confirmLabel: l10n.settingsClearPermanently,
                    destructive: true,
                  );
                  if (confirm) {
                    await storage.clearAllChats();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.settingsHistoryCleared),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 6. SYSTEM TOOLS & DIAGNOSTICS SCREEN
// ==========================================
class SystemToolsSettingsScreen extends ConsumerStatefulWidget {
  const SystemToolsSettingsScreen({super.key});

  @override
  ConsumerState<SystemToolsSettingsScreen> createState() =>
      _SystemToolsSettingsScreenState();
}

class _SystemToolsSettingsScreenState
    extends ConsumerState<SystemToolsSettingsScreen> {
  final UpdateService _updateService = UpdateService();
  bool _autoUpdateEnabled = true;
  bool _isCheckingForUpdates = false;
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadUpdateSettings();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _version = 'v${info.version} (${info.buildNumber})');
    }
  }

  Future<void> _loadUpdateSettings() async {
    final enabled = await _updateService.isAutoUpdateEnabled();
    if (mounted) setState(() => _autoUpdateEnabled = enabled);
  }

  Future<void> _toggleAutoUpdate(bool value) async {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.selectionClick();
    if (!value) {
      final confirmed = await showGlassConfirmDialog(
        context: context,
        title: l10n.settingsTurnOffAutoUpdatesTitle,
        message: l10n.settingsTurnOffAutoUpdatesBody,
        confirmLabel: l10n.settingsTurnOff,
        cancelLabel: l10n.settingsKeepOn,
        destructive: true,
      );
      if (!confirmed) return;
    }
    await _updateService.setAutoUpdateEnabled(value);
    if (mounted) setState(() => _autoUpdateEnabled = value);
  }

  Future<void> _checkForUpdatesManually() async {
    final l10n = AppLocalizations.of(context);
    HapticFeedback.mediumImpact();
    setState(() => _isCheckingForUpdates = true);

    try {
      await _updateService.clearDismissedVersion();
      final result = await _updateService.checkForUpdates(force: true);

      if (!mounted) return;

      if (result.updateAvailable && result.release != null) {
        await UpdateDialog.show(context, result.release!);
      } else if (result.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.settingsUpdateCheckError('${result.error}')),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.settingsLatestVersion),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCheckingForUpdates = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: l10n.settingsSystemUpdatesTitle,
        onBack: () => Navigator.pop(context),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          LiquidGlassDetachedAppBar.bodyInset(context) + 12,
          16,
          32,
        ),
        children: [
          _GlassSettingsGroup(
            children: [
              _GlassSettingsTile(
                title: l10n.settingsInferenceBenchmark,
                icon: AppIcons.rocketLaunchOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/benchmark');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsDiagnostics,
                icon: AppIcons.assignmentOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/diagnostics');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsUserDisplayProfile,
                icon: AppIcons.personOutline,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/profile');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsActivityHistoryLog,
                icon: AppIcons.history,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/activity-log');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsUsageStatistics,
                icon: AppIcons.barChartOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/statistics');
                },
              ),
              _GlassSettingsTile(
                title: l10n.settingsDebugErrorLog,
                icon: AppIcons.bugReportOutlined,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.push('/settings/error-log');
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 10),
            child: Row(
              children: [
                Text(
                  l10n.settingsUpdatesSection,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                if (_version.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    _version,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _GlassSettingsGroup(
            children: [
              LiquidGlassToggleListTile(
                title: Text(l10n.settingsAutoCheckUpdates),
                value: _autoUpdateEnabled,
                onChanged: _toggleAutoUpdate,
                secondary: AppIcon(
                  AppIcons.update,
                  color: colors.onSurface,
                ),
              ),
              if (BuildConfig.updaterAvailable)
                ListTile(
                  title: Text(l10n.settingsCheckUpdatesNow),
                  leading: _isCheckingForUpdates
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : AppIcon(AppIcons.refresh, color: colors.onSurface),
                  trailing: _isCheckingForUpdates
                      ? null
                      : const AppIcon(AppIcons.chevronRight),
                  onTap:
                      _isCheckingForUpdates ? null : _checkForUpdatesManually,
                ),
              _GlassSettingsTile(
                title: l10n.settingsViewReleasesGithub,
                icon: AppIcons.openInNew,
                onTap: () async {
                  HapticFeedback.lightImpact();
                  final url = Uri.parse(_updateService.getReleasesPageUrl());
                  try {
                    await ref
                        .read(externalNavigationServiceProvider)
                        .openHttpUrl(url, trigger: 'settings_releases_page');
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(error.toString())),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassSettingsGroup extends StatelessWidget {
  const _GlassSettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 26,
      density: GlassDensity.regular,
      shadow: true,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _GlassSettingsTile extends StatelessWidget {
  const _GlassSettingsTile({
    required this.title,
    required this.icon,
    required this.onTap,
    this.destructive = false,
  });

  final String title;
  final AppIconSpec icon;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fg = destructive ? colors.error : colors.onSurface;
    return ListTile(
      leading: AppIcon(icon, color: fg),
      title: Text(
        title,
        style: TextStyle(
          color: fg,
          fontWeight: destructive ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      trailing: AppIcon(
        AppIcons.chevronRight,
        color: colors.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
