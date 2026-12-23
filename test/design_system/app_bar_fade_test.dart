import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/design_system/design_system.dart';

void main() {
  const statusBar = 24.0;

  Widget app(Widget home) => MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            padding: EdgeInsets.only(top: statusBar),
            viewPadding: EdgeInsets.only(top: statusBar),
          ),
          child: home,
        ),
      );

  testWidgets('the app bar is counted once, also from inside the body',
      (tester) async {
    late double outside;
    late double inside;
    await tester.pumpWidget(app(Builder(builder: (context) {
      outside = LiquidGlassDetachedAppBar.bodyInset(context);
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: const LiquidGlassDetachedAppBar(title: 'Network log'),
        body: Builder(builder: (context) {
          inside = LiquidGlassDetachedAppBar.bodyInset(context);
          return const SizedBox();
        }),
      );
    })));

    expect(inside, outside);
    expect(
      outside,
      statusBar + const LiquidGlassDetachedAppBar().preferredSize.height,
    );
  });

  testWidgets('a list below a pinned header fades only once it has scrolled',
      (tester) async {
    await tester.pumpWidget(app(Scaffold(
      body: ScrollFade(
        child: ListView(
          children: [
            for (var i = 0; i < 50; i++) SizedBox(height: 60, child: Text('$i'))
          ],
        ),
      ),
    )));
    double top() => tester.widget<EdgeFade>(find.byType(EdgeFade)).top;

    expect(top(), 0);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(top(), 24);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(top(), 0);
  });

  test('every page with the shared app bar fades what scrolls under it', () {
    // Nothing scrolls on the recorder.
    const nothingScrolls = {'voice_recordings_screen.dart'};
    final missing = [
      for (final file in Directory('lib/features')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')))
        if (file.readAsStringSync() case final source
            when source.contains('LiquidGlassDetachedAppBar(') &&
                !RegExp(r'(AppBarFade|ScrollFade|EdgeFade|TemplatesSheet)\(')
                    .hasMatch(source) &&
                !nothingScrolls.contains(file.uri.pathSegments.last))
          file.path,
    ];
    expect(missing, isEmpty);
  });
}
