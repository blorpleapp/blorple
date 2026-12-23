import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/chat/presentation/providers/models_provider.dart';
import 'package:pocketllm_lite/features/chat/presentation/screens/model_comparison_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/generation_pipeline.dart';
import 'package:pocketllm_lite/services/inference_service.dart';

class _Pipeline extends Fake implements GenerationPipeline {
  final second = Completer<GenerationResult>();
  final asked = <String>[];
  GenerationCancellationToken? token;

  @override
  Future<GenerationResult> complete(
    ChatRequest request, {
    GenerationOptions options = const GenerationOptions(),
  }) {
    asked.add('${request.modelId}: ${request.messages.single.content}');
    token = options.cancellationToken;
    if (request.modelId == 'b') return second.future;
    return Future.value(
      const GenerationResult(
        text: '<think>Easy.</think>Paris.',
        metrics: InferenceMetrics(tokensPerSecond: 12.34, completionTokens: 2),
        memoriesUsed: [],
      ),
    );
  }
}

void main() {
  testWidgets('both models answer the same question, one after the other',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    addTearDown(tester.view.reset);
    final pipeline = _Pipeline();
    UnifiedModel model(String id, String name) => UnifiedModel(
          id: id,
          name: name,
          isLocal: true,
          size: 1,
          backend: 'llama.cpp',
        );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          unifiedModelsProvider.overrideWith(
            (ref) async => [model('a', 'Alpha'), model('b', 'Beta')],
          ),
          generationPipelineProvider.overrideWithValue(pipeline),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ModelComparisonScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Compare'));
    await tester.pump();
    expect(pipeline.asked, isEmpty, reason: 'there is no question yet');

    await tester.enterText(find.byType(TextField), 'Capital of France?');
    await tester.pump();
    await tester.tap(find.text('Compare'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(pipeline.asked, ['a: Capital of France?', 'b: Capital of France?']);
    expect(find.text('Paris.'), findsOneWidget);
    expect(find.textContaining('12.3 tokens/s · 2 tokens'), findsOneWidget);
    expect(find.text('Use in chat'), findsOneWidget);

    pipeline.second.completeError(StateError('no memory'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Did not work: '), findsOneWidget);
    expect(find.text('Use in chat'), findsOneWidget);
  });

  testWidgets('leaving the page stops the model', (tester) async {
    final pipeline = _Pipeline();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          unifiedModelsProvider.overrideWith(
            (ref) async => [
              for (final id in ['b', 'a'])
                UnifiedModel(
                  id: id,
                  name: id,
                  isLocal: true,
                  size: 1,
                  backend: 'llama.cpp',
                ),
            ],
          ),
          generationPipelineProvider.overrideWithValue(pipeline),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ModelComparisonScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();
    await tester.tap(find.text('Compare'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(pipeline.token!.isCancelled, isFalse);
    await tester.pumpWidget(const SizedBox());
    expect(pipeline.token!.isCancelled, isTrue);
  });
}
