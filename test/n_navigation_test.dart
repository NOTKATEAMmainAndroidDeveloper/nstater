import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

import 'test_app.dart';

void main() {
  group('N application context', () {
    testWidgets('is available during the first route build', (tester) async {
      late Locale locale;

      await tester.pumpWidget(
        TestApp(
          builder: N.contextBuilder,
          locale: const Locale('en', 'US'),
          supportedLocales: const [Locale('en', 'US')],
          home: Builder(
            builder: (_) {
              expect(N.isContextReady, true);
              locale = Localizations.localeOf(N.context!);

              return const Text('home');
            },
          ),
        ),
      );

      expect(locale, const Locale('en', 'US'));

      await tester.pumpWidget(const SizedBox.shrink());

      expect(N.isContextReady, false);
      expect(N.context, null);
    });
  });

  group('NNavigation', () {
    test('throws a useful error before the navigator is ready', () {
      final navigation = NNavigation();

      expect(() => navigation.to<void>(() => const SizedBox()), throwsA(isA<StateError>()));
      expect(navigation.isReady, false);
      expect(navigation.context, null);
    });

    testWidgets('pushes a page and returns its result', (tester) async {
      final navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      late Route<Object?> route;
      final result = navigation.to<String>(
        () => Builder(
          builder: (context) {
            route = ModalRoute.of(context)!;
            return const Text('details');
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(navigation.isReady, true);
      expect(navigation.context, isNotNull);
      expect(route, isA<PageRouteBuilder<Object?>>());
      expect(find.text('details'), findsOneWidget);

      navigation.back(result: 'done');
      await tester.pumpAndSettle();

      expect(await result, 'done');
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('replaces the current page with off', (tester) async {
      final navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(navigation.off<void, void>(() => const Text('replacement')));
      await tester.pumpAndSettle();

      expect(find.text('replacement'), findsOneWidget);
      expect(find.text('home'), findsNothing);
    });

    testWidgets('uses a custom transition builder', (tester) async {
      final navigation = NNavigation();
      var transitionBuilds = 0;
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(
        navigation.to<void>(
          () => const Text('custom animation'),
          animation: NRouteAnimation.custom(
            duration: const Duration(milliseconds: 180),
            reverseDuration: const Duration(milliseconds: 120),
            transitionsBuilder: (_, animation, _, child) {
              transitionBuilds++;
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(transitionBuilds, greaterThan(0));
      expect(find.text('custom animation'), findsOneWidget);
    });

    testWidgets('supports composed custom animation values', (tester) async {
      const routeAnimation = NRouteAnimation.custom(
        duration: Duration(milliseconds: 180),
        opacityBegin: 0,
        scaleBegin: 0.9,
        offsetBegin: Offset(0, 0.1),
      );

      await tester.pumpWidget(
        TestApp(
          home: Builder(
            builder: (context) {
              final transition = routeAnimation.buildTransitions(
                context,
                const AlwaysStoppedAnimation<double>(0.5),
                const AlwaysStoppedAnimation<double>(0),
                const Text('composed animation'),
              );
              expect(transition, isA<FadeTransition>());

              final slide = (transition as FadeTransition).child;
              expect(slide, isA<SlideTransition>());

              final scale = (slide! as SlideTransition).child;
              expect(scale, isA<ScaleTransition>());

              return transition;
            },
          ),
        ),
      );

      expect(find.text('composed animation'), findsOneWidget);
    });

    testWidgets('removes the complete route stack with offAll', (tester) async {
      final navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));
      unawaited(navigation.to<void>(() => const Text('details')));
      await tester.pumpAndSettle();

      unawaited(navigation.offAll<void>(() => const Text('root')));
      await tester.pumpAndSettle();

      expect(find.text('root'), findsOneWidget);
      expect(navigation.navigatorKey.currentState!.canPop(), false);
    });

    testWidgets('supports named navigation methods', (tester) async {
      final navigation = NNavigation();
      await tester.pumpWidget(
        TestApp(
          navigatorKey: navigation.navigatorKey,
          initialRoute: '/',
          routes: {
            '/': (_) => const Text('home'),
            '/details': (_) => const Text('details'),
            '/replacement': (_) => const Text('replacement'),
            '/root': (_) => const Text('root'),
          },
        ),
      );

      unawaited(navigation.toNamed<void>('/details', arguments: 42));
      await tester.pumpAndSettle();
      expect(find.text('details'), findsOneWidget);

      unawaited(navigation.offNamed<void, void>('/replacement'));
      await tester.pumpAndSettle();
      expect(find.text('replacement'), findsOneWidget);

      unawaited(navigation.offAllNamed<void>('/root'));
      await tester.pumpAndSettle();
      expect(find.text('root'), findsOneWidget);
      expect(navigation.navigatorKey.currentState!.canPop(), false);
    });

    testWidgets('pushes a custom route', (tester) async {
      final navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(navigation.toRoute<void>(PageRouteBuilder<void>(pageBuilder: (_, _, _) => const Text('custom'))));
      await tester.pumpAndSettle();

      expect(find.text('custom'), findsOneWidget);
    });
  });
}
