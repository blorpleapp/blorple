import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/providers.dart';
import 'package:pocketllm_lite/features/error_log/presentation/error_log_screen.dart';
import 'package:pocketllm_lite/l10n/app_localizations.dart';
import 'package:pocketllm_lite/services/error_log_service.dart';

void main() {
  testWidgets('localizes error details without translating the logged message',
      (tester) async {
    final log = ErrorLogService.inMemory();
    await log.logWarning(
        category: ErrorCategory.network, message: 'Socket timeout');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [errorLogServiceProvider.overrideWithValue(log)],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ErrorLogScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Registro de errores'), findsOneWidget);
    expect(find.byTooltip('Exportar registro'), findsOneWidget);
    await tester.tap(find.text('Socket timeout'));
    await tester.pumpAndSettle();
    expect(find.text('Advertencia'), findsOneWidget);
    expect(find.text('Red'), findsOneWidget);
    expect(find.text('Cerrar'), findsOneWidget);
  });
}
