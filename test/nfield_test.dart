import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

import 'test_app.dart';

void main() {
  group('NField', () {
    testWidgets('renders initial value', (WidgetTester tester) async {
      final NVar<int> nvar = NVar<int>(42);

      await tester.pumpWidget(TestApp(home: NField<int>(data: nvar, builder: (int value) => Text('$value'))));

      expect(find.text('42'), findsOneWidget);
    });

    testWidgets('rebuilds when value changes', (WidgetTester tester) async {
      final NVar<int> nvar = NVar<int>(0);

      await tester.pumpWidget(TestApp(home: NField<int>(data: nvar, builder: (int value) => Text('$value'))));

      expect(find.text('0'), findsOneWidget);

      nvar.value = 42;
      await tester.pump();

      expect(find.text('42'), findsOneWidget);
    });

    testWidgets('does not rebuild when value is the same', (WidgetTester tester) async {
      final NVar<int> nvar = NVar<int>(42);
      int buildCount = 0;

      await tester.pumpWidget(
        TestApp(
          home: NField<int>(
            data: nvar,
            builder: (int value) {
              buildCount++;

              return Text('$value');
            },
          ),
        ),
      );

      buildCount = 0; // Reset after initial build
      nvar.value = 42;
      await tester.pump();

      expect(buildCount, 0);
    });

    testWidgets('shouldRebuild controls rebuild behavior', (WidgetTester tester) async {
      final NVar<String> nvar = NVar<String>('Hello');
      int buildCount = 0;

      await tester.pumpWidget(
        TestApp(
          home: NField<String>(
            data: nvar,
            shouldRebuild: (String prev, String curr) => prev.length != curr.length,
            builder: (String value) {
              buildCount++;

              return Text(value);
            },
          ),
        ),
      );

      buildCount = 0; // Reset after initial build

      // Same length, should not rebuild
      nvar.value = 'World';
      await tester.pump();
      expect(buildCount, 0);

      // Different length, should rebuild
      nvar.value = 'Hi';
      await tester.pump();
      expect(buildCount, 1);
    });

    testWidgets('unsubscribes on unmount', (WidgetTester tester) async {
      final NVar<int> nvar = NVar<int>(0);
      int buildCount = 0;

      await tester.pumpWidget(
        TestApp(
          home: NField<int>(
            data: nvar,
            builder: (int value) {
              buildCount++;

              return Text('$value');
            },
          ),
        ),
      );

      buildCount = 0;

      // Remove widget
      await tester.pumpWidget(TestApp(home: const SizedBox()));

      // Change value should not trigger build
      nvar.value = 42;
      await tester.pump();

      expect(buildCount, 0);
    });

    testWidgets('updates subscription when NVar changes', (WidgetTester tester) async {
      final NVar<int> nvar1 = NVar<int>(1);
      final NVar<int> nvar2 = NVar<int>(2);
      final ValueNotifier<NVar<int>> currentNVar = ValueNotifier<NVar<int>>(nvar1);

      await tester.pumpWidget(
        TestApp(
          home: ValueListenableBuilder<NVar<int>>(
            valueListenable: currentNVar,
            builder: (BuildContext context, NVar<int> nvar, Widget? _) => NField<int>(
              data: nvar,
              builder: (int value) => Text('$value'),
            ),
          ),
        ),
      );

      expect(find.text('1'), findsOneWidget);

      // Switch to nvar2
      currentNVar.value = nvar2;
      await tester.pump();

      expect(find.text('2'), findsOneWidget);

      // Update nvar1 should not affect widget
      nvar1.value = 10;
      await tester.pump();
      expect(find.text('2'), findsOneWidget);

      // Update nvar2 should affect widget
      nvar2.value = 20;
      await tester.pump();
      expect(find.text('20'), findsOneWidget);
    });

    testWidgets('supports enabling shouldRebuild for the same NVar', (WidgetTester tester) async {
      final NVar<int> nvar = NVar<int>(1);
      final ValueNotifier<bool> usePredicate = ValueNotifier<bool>(false);
      final List<(int, int)> comparisons = <(int, int)>[];

      await tester.pumpWidget(
        TestApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: usePredicate,
            builder:
                (BuildContext context, bool enabled, Widget? _) => NField<int>(
                  data: nvar,
                  shouldRebuild:
                      enabled
                          ? (int previous, int current) {
                            comparisons.add((previous, current));

                            return true;
                          }
                          : null,
                  builder: (int value) => Text('$value'),
                ),
          ),
        ),
      );

      usePredicate.value = true;
      await tester.pump();
      nvar.value = 2;
      await tester.pump();

      expect(find.text('2'), findsOneWidget);
      expect(comparisons, [(1, 2)]);
    });

    testWidgets('compares with the last rendered value after a skipped update', (WidgetTester tester) async {
      final NVar<int> nvar = NVar<int>(1);
      final List<(int, int)> comparisons = <(int, int)>[];

      await tester.pumpWidget(
        TestApp(
          home: NField<int>(
            data: nvar,
            shouldRebuild: (int previous, int current) {
              comparisons.add((previous, current));

              return current.isEven;
            },
            builder: (int value) => Text('$value'),
          ),
        ),
      );

      nvar.value = 3;
      await tester.pump();
      nvar.value = 4;
      await tester.pump();

      expect(comparisons, [(1, 3), (1, 4)]);
      expect(find.text('4'), findsOneWidget);
    });
  });
}
