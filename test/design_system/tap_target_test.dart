import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/core/design_system/pocket_controls.dart';
import 'package:pocketllm_lite/design_system/components/tap_target.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Center(child: child))),
      );

  testWidgets('a tap beside a small control counts as a tap on it',
      (tester) async {
    var taps = 0;
    await show(
      tester,
      TapTarget(
        alignment: Alignment.centerLeft,
        child: InkWell(
          onTap: () => taps++,
          child: const SizedBox(width: 28, height: 28),
        ),
      ),
    );
    final area = tester.getRect(find.byType(TapTarget));
    expect(area.size, const Size(48, 48));
    expect(tester.getRect(find.byType(InkWell)).left, area.left);

    await tester.tapAt(area.topRight + const Offset(-2, 2));
    await tester.tapAt(area.centerLeft + const Offset(2, 0));
    expect(taps, 2);
    await tester.tapAt(area.topRight + const Offset(4, 0));
    expect(taps, 2);
  });

  testWidgets('icons in a row sit close, and spread out for a screen reader',
      (tester) async {
    Future<Size> area({required bool screenReader}) async {
      await show(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(accessibleNavigation: screenReader),
            child: Builder(
              builder: (context) => TapTarget.inRow(
                context,
                child: const SizedBox(width: 28, height: 28),
              ),
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(TapTarget));
    }

    expect(await area(screenReader: false), const Size(32, 48));
    expect(await area(screenReader: true), const Size(48, 48));
  });

  testWidgets('a larger control keeps its size', (tester) async {
    await show(
      tester,
      const TapTarget(child: SizedBox(width: 120, height: 60)),
    );
    expect(tester.getSize(find.byType(TapTarget)), const Size(120, 60));
  });

  testWidgets('a screen reader reads a slider and moves it in steps',
      (tester) async {
    final handle = tester.ensureSemantics();
    var value = 50.0;
    await show(
      tester,
      StatefulBuilder(
        builder: (context, setState) => PocketPrecisionBarSlider(
          label: 'Length',
          value: value,
          min: 0,
          max: 100,
          step: 1,
          decimals: 0,
          unit: '%',
          onChanged: (next) => setState(() => value = next),
        ),
      ),
    );
    final slider = find.semantics.byPredicate(
      (node) => node.flagsCollection.isSlider,
    );
    expect(slider.evaluate().single.value, '50%');
    tester.semantics.increase(slider);
    await tester.pump();
    expect(value, 55);
    expect(slider.evaluate().single.value, '55%');
    handle.dispose();
  });

  testWidgets('a button that is off says so', (tester) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      const PocketActionButton(label: 'Add document', onPressed: null),
    );
    expect(
      tester.getSemantics(find.byType(PocketActionButton)),
      isSemantics(
        label: 'Add document',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    handle.dispose();
  });
}
