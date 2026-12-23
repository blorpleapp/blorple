import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/url_validator.dart';
import '../../../../core/utils/markdown_handlers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/external_navigation_service.dart';

class Docs extends StatefulWidget {
  const Docs({super.key});

  @override
  State<Docs> createState() => _DocsState();
}

class _DocsState extends State<Docs> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openExternalLink(String url) async {
    if (!UrlValidator.isSecureUrlString(url)) return;
    final uri = Uri.parse(url);
    try {
      await ExternalNavigationService().openHttpUrl(
        uri,
        trigger: 'in_app_documentation_link',
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final termuxDocs = l10n.settingsDocsTermuxMarkdown;
    final ollamaDocs = l10n.settingsDocsOllamaMarkdown;

    final theme = Theme.of(context);

    final router = GoRouter.maybeOf(context);
    final canPop =
        (router?.canPop() ?? false) || Navigator.of(context).canPop();

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        router?.go('/settings');
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: LiquidGlassDetachedAppBar(
          title: l10n.settingsDocsTitle,
          onBack: () {
            // Use GoRouter's pop method instead of Navigator.pop to avoid stack issues
            if (GoRouter.of(context).canPop()) {
              context.pop();
            } else {
              // If we can't pop, go to the settings screen directly
              context.go('/settings');
            }
          },
        ),
        body: Column(
          children: [
            SizedBox(height: LiquidGlassDetachedAppBar.bodyInset(context)),
            TabBar(
              controller: _tabController,
              labelColor: theme.colorScheme.primary,
              unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
              indicatorColor: theme.colorScheme.primary,
              tabs: const [
                Tab(text: 'Termux'),
                Tab(text: 'Ollama'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildMarkdownTab(termuxDocs),
                  _buildMarkdownTab(ollamaDocs),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarkdownTab(String content) {
    final theme = Theme.of(context);
    return SelectionArea(
        child: ScrollFade(
            child: Markdown(
      data: content,
      padding: const EdgeInsets.all(16),
      // ignore: deprecated_member_use
      imageBuilder: MarkdownHandlers.imageBuilder,
      styleSheet: MarkdownStyleSheet(
        h1: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface,
        ),
        h2: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface,
        ),
        h3: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurface,
        ),
        code: TextStyle(
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          color: theme.colorScheme.primary,
          fontSize: 14,
          fontFamily: 'CascadiaMono',
        ),
        codeblockDecoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        blockquote: TextStyle(
          color: theme.colorScheme.onSurfaceVariant,
          fontSize: 16,
          fontStyle: FontStyle.italic,
        ),
        listBullet: TextStyle(color: theme.colorScheme.primary, fontSize: 16),
        p: TextStyle(color: theme.colorScheme.onSurface),
      ),
      onTapLink: (text, url, title) {
        if (url != null) _openExternalLink(url);
      },
    )));
  }
}
