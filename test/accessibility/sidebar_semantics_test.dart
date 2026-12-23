import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/widgets/liquid_glass_chat/liquid_glass_sidebar.dart';

void main() {
  testWidgets('a screen reader stays in the open sidebar', (tester) async {
    final handle = tester.ensureSemantics();
    final controller = LiquidGlassSidebarController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: LiquidGlassSidebarScaffold(
          controller: controller,
          body: const Scaffold(body: Text('Chat behind')),
          sidebarHeader: const Text('Blorple'),
          sidebarBody: const Text('Model Store'),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Chat behind')), findsOneWidget);

    controller.open();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Model Store')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Chat behind')), findsNothing);

    controller.close();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Chat behind')), findsOneWidget);
    handle.dispose();
  });
}
