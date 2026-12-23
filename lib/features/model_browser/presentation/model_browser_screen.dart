import '../../../core/providers.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/device_model_fit_service.dart';
import '../../settings/presentation/screens/providers_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../providers/model_browser_provider.dart';
import '../domain/hf_model.dart';
import 'widgets/model_fit_badge.dart';

class ModelBrowserScreen extends ConsumerStatefulWidget {
  const ModelBrowserScreen({super.key});

  @override
  ConsumerState<ModelBrowserScreen> createState() => _ModelBrowserScreenState();
}

class _ModelBrowserScreenState extends ConsumerState<ModelBrowserScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _fitsPhoneOnly = false;
  bool _sortByFit = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    ref.read(modelBrowserProvider.notifier).searchModels(query);
  }

  void _openProviders() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProvidersSettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(modelBrowserProvider);
    final profile = ref.watch(deviceHardwareProfileProvider).asData?.value;
    final fitService = const DeviceModelFitService();
    final abiSupport = fitService.abiRuntimeSupport(profile);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    var entries = <(HFModel, PreDownloadFitResult)>[
      for (final model in state.models)
        (
          model,
          fitService.estimatePreDownloadFit(
            profile: profile,
            sizeBytes: model.sizeBytes,
            modelName: model.name,
          ),
        ),
    ];
    if (_fitsPhoneOnly) {
      entries = entries.where((pair) => pair.$2.fitsPhone).toList();
    }
    if (_sortByFit) {
      entries.sort(
        (a, b) => fitService.comparePreDownloadFit(
          aFit: a.$2,
          aSizeBytes: a.$1.sizeBytes,
          bFit: b.$2,
          bSizeBytes: b.$1.sizeBytes,
          profile: profile,
        ),
      );
    }

    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Hugging Face Models',
        onBack: () {
          if (GoRouter.of(context).canPop()) {
            context.pop();
          } else {
            context.go('/chat'); // Fallback
          }
        },
      ),
      body: Padding(
        padding: EdgeInsets.only(top: topInset),
        child: Column(
          children: [
            if (!abiSupport.supportsLocalModels)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: UnsupportedAbiBanner(
                  support: abiSupport,
                  onOpenProviders: _openProviders,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search GGUF models...',
                  prefixIcon: const AppIcon(AppIcons.search),
                  suffixIcon: IconButton(
                    icon: const AppIcon(AppIcons.clear),
                    onPressed: () {
                      _searchController.clear();
                      _onSearch('');
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  filled: true,
                  fillColor:
                      theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.3,
                  ),
                ),
                onSubmitted: _onSearch,
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  FilterChip(
                    label: Text(l10n.modelFitFilterChip),
                    selected: _fitsPhoneOnly,
                    onSelected: (selected) =>
                        setState(() => _fitsPhoneOnly = selected),
                    selectedColor:
                        theme.colorScheme.onSurface.withValues(alpha: 0.12),
                    checkmarkColor: theme.colorScheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  _buildSortChip(theme, 'Downloads', 'downloads'),
                  const SizedBox(width: 8),
                  _buildSortChip(theme, 'Likes', 'likes'),
                  const SizedBox(width: 8),
                  _buildSortChip(theme, 'Recent', 'lastModified'),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(l10n.modelFitSortOption),
                    selected: _sortByFit,
                    onSelected: (selected) =>
                        setState(() => _sortByFit = selected),
                    selectedColor:
                        theme.colorScheme.onSurface.withValues(alpha: 0.12),
                    checkmarkColor: theme.colorScheme.onSurface,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: state.isLoading
                  ? _buildLoadingState(theme)
                  : state.error != null
                      ? Center(
                          child: Text(
                            'Error: ${state.error}',
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        )
                      : entries.isEmpty
                          ? const Center(child: Text('No models found.'))
                          : ScrollFade(
                              child: ListView.builder(
                              itemCount: entries.length,
                              itemBuilder: (context, index) {
                                final (model, fit) = entries[index];
                                return _buildModelCard(
                                  context,
                                  model,
                                  fit,
                                  theme,
                                );
                              },
                            )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortChip(ThemeData theme, String label, String sortKey) {
    final currentSort = ref.watch(modelBrowserProvider).sort;
    final isSelected = !_sortByFit && currentSort == sortKey;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _sortByFit = false);
          ref.read(modelBrowserProvider.notifier).setSort(sortKey);
        }
      },
      selectedColor: theme.colorScheme.onSurface.withValues(alpha: 0.12),
      checkmarkColor: theme.colorScheme.onSurface,
    );
  }

  Widget _buildLoadingState(ThemeData theme) {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Shimmer.fromColors(
            baseColor: theme.colorScheme.surfaceContainerHighest,
            highlightColor: theme.colorScheme.surfaceContainerLow,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModelCard(
    BuildContext context,
    HFModel model,
    PreDownloadFitResult fit,
    ThemeData theme,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () {
          context.push('/model-detail', extra: model.id);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      model.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ModelFitBadge(fit: fit),
                  if (model.isGated) ...[
                    const SizedBox(width: 6),
                    Tooltip(
                      message:
                          'Gated model · accept terms on Hugging Face and add a token in Settings',
                      child: AppIcon(
                        AppIcons.lock,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                model.author,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  AppIcon(
                    AppIcons.download,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatNumber(model.downloads),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 16),
                  AppIcon(
                    AppIcons.favorite,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatNumber(model.likes),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }
}
