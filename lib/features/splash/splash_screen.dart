import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../chat/presentation/providers/chat_provider.dart';
import '../launcher/launcher_provider.dart';
import '../sharing/providers/share_provider.dart';
import 'widgets/botanical_matrix_splash.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  // Long enough for the 3.1s stem-to-blossom bloom and the wind sway to be
  // enjoyed before navigating.
  static const _showFor = Duration(milliseconds: 4600);

  // A phone too slow to play the whole bloom still moves on.
  static const _showAtMost = Duration(seconds: 8);

  Timer? _launchTimer;
  bool _leaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _launchTimer ??= Timer(still ? _showFor : _showAtMost, _leave);
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    _launchTimer?.cancel();
    unawaited(_checkFirstLaunch());
  }

  @override
  void dispose() {
    _launchTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkFirstLaunch() async {
    if (!mounted) return;
    // A share that launched the app goes straight to the share screen.
    final launchShare =
        await ref.read(shareIntakeServiceProvider).takeInitialShare();
    if (launchShare != null &&
        await ref.read(shareProvider.notifier).ingest(launchShare)) {
      if (mounted) context.go('/share');
      return;
    }
    final storage = ref.read(storageServiceProvider);
    final isFirstLaunch = storage.getSetting(
          AppConstants.isFirstLaunchKey,
          defaultValue: true,
        ) ==
        true;
    final hasCompletedCinematicOnboarding = storage.getSetting(
          AppConstants.cinematicOnboardingCompletedKey,
          defaultValue: false,
        ) ==
        true;
    final needsOnboarding = isFirstLaunch || !hasCompletedCinematicOnboarding;
    // A launcher shortcut or Quick Settings tile that started the app.
    final launchAction =
        await ref.read(launcherActionServiceProvider).takeInitialAction();
    if (launchAction != null && !needsOnboarding && mounted) {
      applyLauncherAction(
        launchAction,
        router: GoRouter.of(context),
        newChat: ref.read(chatProvider.notifier).newChat,
      );
      return;
    }

    if (mounted) {
      if (needsOnboarding) {
        context.go('/onboarding');
      } else {
        context.go('/chat');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final overlayStyle =
        AppTheme.systemUiOverlayStyle(Theme.of(context).brightness);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        body: SizedBox.expand(
          child: BotanicalMatrixSplash(
            finishSeconds: _showFor.inMilliseconds / 1000,
            onFinished: _leave,
          ),
        ),
      ),
    );
  }
}
