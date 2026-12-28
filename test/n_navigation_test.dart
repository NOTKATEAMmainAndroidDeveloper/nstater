import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

import 'test_app.dart';

void main() {
  group('N application context', () {
    testWidgets('is available during the first route build', (WidgetTester tester) async {
      late Locale locale;

      await tester.pumpWidget(
        TestApp(
          builder: N.contextBuilder,
          locale: const Locale('en', 'US'),
          supportedLocales: const [Locale('en', 'US')],
          home: Builder(
            builder: (BuildContext _) {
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
      final NNavigation navigation = NNavigation();

      expect(() => navigation.to<void>(() => const SizedBox()), throwsA(isA<StateError>()));
      expect(navigation.isReady, false);
      expect(navigation.context, null);
    });

    testWidgets('pushes a page and returns its result', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      late Route<Object?> route;
      final Future<String?> result = navigation.to<String>(
        () => Builder(
          builder: (BuildContext context) {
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

    testWidgets('shares a nested navigator with existing keyed operations', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      final NNavigation shop = navigation.forKey('shop');

      expect(navigation.forKey('shop'), same(shop));
      expect(shop.config.navigatorKey, same(shop.navigatorKey));
      expect(navigation.forKey('settings').navigatorKey, isNot(same(shop.navigatorKey)));
      expect(shop.isReady, false);
      expect(() => shop.back<void>(), throwsStateError);

      await tester.pumpWidget(
        TestApp(
          navigatorKey: navigation.navigatorKey,
          home: Navigator(
            key: shop.config.navigatorKey,
            onGenerateRoute: (RouteSettings _) => PageRouteBuilder<void>(
              pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Text('shop home'),
            ),
          ),
        ),
      );

      expect(shop.isReady, true);
      expect(shop.context, isNot(same(navigation.context)));

      final Future<String?> result = shop.to<String>(() => const Text('bundle'));
      await tester.pumpAndSettle();

      expect(find.text('bundle'), findsOneWidget);
      expect(navigation.navigatorKey.currentState!.canPop(), false);
      expect(shop.navigatorKey.currentState!.canPop(), true);

      navigation.back<String>(key: 'shop', result: 'closed');
      await tester.pumpAndSettle();

      expect(await result, 'closed');
      expect(find.text('shop home'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(shop.isReady, false);
    });

    testWidgets('uses explicit, nested, and inherited transition settings', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      navigation.config.defaultAnimation = NRouteAnimation.fadeScale;
      final NNavigation nested = navigation.forKey('shop');
      expect(nested.config, isNot(same(navigation.config)));
      await tester.pumpWidget(
        TestApp(
          navigatorKey: navigation.navigatorKey,
          home: Navigator(
            key: nested.navigatorKey,
            onGenerateRoute: (RouteSettings _) => PageRouteBuilder<void>(
              pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Text('shop home'),
            ),
          ),
        ),
      );

      final Map<String, PageRoute<void>> routes = <String, PageRoute<void>>{};
      Widget page(String name) => Builder(
        builder: (BuildContext context) {
          routes[name] = ModalRoute.of(context)! as PageRoute<void>;

          return Text(name);
        },
      );

      unawaited(nested.to<void>(() => page('inherited')));
      await tester.pumpAndSettle();
      expect(routes['inherited']!.transitionDuration, NRouteAnimation.fadeScale.duration);
      expect(routes['inherited']!.reverseTransitionDuration, NRouteAnimation.fadeScale.reverseDuration);

      nested.config.defaultAnimation = NRouteAnimation.none;
      unawaited(navigation.off<void, void>(() => page('nested'), key: 'shop'));
      await tester.pumpAndSettle();
      expect(routes['nested']!.transitionDuration, Duration.zero);
      expect(routes['nested']!.reverseTransitionDuration, Duration.zero);

      const Duration duration = Duration(milliseconds: 125);
      unawaited(nested.offAll<void>(() => page('duration'), animation: NRouteAnimation.fade, duration: duration));
      await tester.pumpAndSettle();
      expect(routes['duration']!.transitionDuration, duration);
      expect(routes['duration']!.reverseTransitionDuration, duration);

      unawaited(nested.to<void>(() => page('explicit'), animation: NRouteAnimation.fade));
      await tester.pumpAndSettle();
      expect(routes['explicit']!.transitionDuration, NRouteAnimation.fade.duration);
      expect(routes['explicit']!.reverseTransitionDuration, NRouteAnimation.fade.reverseDuration);
    });

    testWidgets('replaces the current page with off', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(navigation.off<void, void>(() => const Text('replacement')));
      await tester.pumpAndSettle();

      expect(find.text('replacement'), findsOneWidget);
      expect(find.text('home'), findsNothing);
    });

    testWidgets('uses a custom transition builder', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      int transitionBuilds = 0;
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(
        navigation.to<void>(
          () => const Text('custom animation'),
          animation: NRouteAnimation.custom(
            duration: const Duration(milliseconds: 180),
            reverseDuration: const Duration(milliseconds: 120),
            transitionsBuilder: (BuildContext _, Animation<double> animation, Animation<double> _, Widget child) {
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

    testWidgets('supports composed custom animation values', (WidgetTester tester) async {
      const NRouteAnimation routeAnimation = NRouteAnimation.custom(
        duration: Duration(milliseconds: 180),
        primary: NRouteEffects(
          opacity: (begin: 0, end: 1),
          scale: (begin: 0.9, end: 1),
          offset: (begin: Offset(0, 0.1), end: Offset.zero),
        ),
      );

      await tester.pumpWidget(
        TestApp(
          home: Builder(
            builder: (BuildContext context) {
              final Widget transition = routeAnimation.buildTransitions(
                context,
                const AlwaysStoppedAnimation<double>(0.5),
                const AlwaysStoppedAnimation<double>(0),
                const Text('composed animation'),
              );

              return transition;
            },
          ),
        ),
      );

      final Finder content = find.text('composed animation');
      expect(content, findsOneWidget);

      for (final Type type in [FadeTransition, SlideTransition, ScaleTransition]) {
        expect(find.ancestor(of: content, matching: find.byType(type)), findsWidgets);
      }
    });

    testWidgets('removes neutral route effects after push without remounting the page', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(navigation.to<void>(() => const Text('details'), animation: NRouteAnimation.slideFromRight));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final Finder page = find.text('details');
      final Finder slide = find.ancestor(of: page, matching: find.byType(SlideTransition));
      final Element pageElement = tester.element(page);
      expect(slide, findsOneWidget);

      await tester.pumpAndSettle();
      expect(slide, findsNothing);
      expect(tester.element(page), same(pageElement));

      navigation.navigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(slide, findsOneWidget);
      expect(tester.element(page), same(pageElement));
      await tester.pumpAndSettle();
    });

    testWidgets('snapshots only the covered route during push and pop', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(
        navigation.to<void>(
          () => const Text('lower'),
          animation: const NRouteAnimation.custom(
            secondarySnapshotMode: NRouteSnapshotMode.duringTransition,
            secondary: NRouteEffects(scale: (begin: 1, end: 0.94)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder lower = find.text('lower', skipOffstage: false);
      final Element lowerElement = tester.element(lower);
      final Finder snapshots = find.byWidgetPredicate(
        (Widget widget) => widget is SnapshotWidget && widget.controller.allowSnapshotting,
        skipOffstage: false,
      );
      expect(snapshots, findsNothing);

      unawaited(navigation.to<void>(() => const Text('upper')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.ancestor(of: lower, matching: snapshots), findsOneWidget);
      expect(find.ancestor(of: find.text('upper'), matching: snapshots), findsNothing);

      await tester.pumpAndSettle();
      expect(snapshots, findsNothing);
      expect(tester.element(lower), same(lowerElement));

      navigation.navigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.ancestor(of: lower, matching: snapshots), findsOneWidget);

      await tester.pumpAndSettle();
      expect(snapshots, findsNothing);
      expect(tester.element(lower), same(lowerElement));
    });

    testWidgets('retains the snapshot across an opaque route and its reverse transition', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(
        navigation.to<void>(
          () => const Text('lower'),
          animation: const NRouteAnimation.custom(
            secondarySnapshotMode: NRouteSnapshotMode.whileCovered,
            secondary: NRouteEffects(offset: (begin: Offset(0.1, 0), end: Offset.zero)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder lower = find.text('lower', skipOffstage: false);
      final Element lowerElement = tester.element(lower);
      final Finder snapshot = find.byWidgetPredicate(
        (Widget widget) => widget is SnapshotWidget && widget.controller.allowSnapshotting,
        skipOffstage: false,
      );
      expect(snapshot, findsNothing);

      unawaited(navigation.to<void>(() => const Text('upper')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final RenderObject snapshotRenderObject = tester.renderObject(snapshot);

      await tester.pumpAndSettle();
      expect(tester.renderObject(snapshot), same(snapshotRenderObject));
      expect(snapshotRenderObject.attached, isTrue);

      navigation.navigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.renderObject(snapshot), same(snapshotRenderObject));

      await tester.pumpAndSettle();
      expect(snapshot, findsNothing);
      expect(snapshotRenderObject.attached, isFalse);
      expect(tester.element(lower), same(lowerElement));
    });

    testWidgets('uses secondary progress independently for fade, slide, and scale', (WidgetTester tester) async {
      const NRouteAnimation transition = NRouteAnimation.custom(
        curve: Curves.linear,
        reverseCurve: Curves.linear,
        primary: NRouteEffects(opacity: (begin: 0, end: 1), offset: (begin: Offset(1, 0), end: Offset.zero)),
        secondary: NRouteEffects(
          opacity: (begin: 1, end: 0.5),
          scale: (begin: 1, end: 0.8),
          offset: (begin: Offset.zero, end: Offset(-0.2, 0)),
        ),
      );

      await tester.pumpWidget(
        TestApp(
          home: Builder(
            builder: (BuildContext context) => transition.buildTransitions(
              context,
              const AlwaysStoppedAnimation<double>(0.25),
              const AlwaysStoppedAnimation<double>(0.5),
              const Text('details'),
            ),
          ),
        ),
      );

      final Finder content = find.text('details');
      final Iterable<FadeTransition> fades = tester.widgetList<FadeTransition>(
        find.ancestor(of: content, matching: find.byType(FadeTransition)),
      );
      expect(fades.map((FadeTransition fade) => fade.opacity.value), containsAll([0.75, 0.25]));

      final Iterable<SlideTransition> slides = tester.widgetList<SlideTransition>(
        find.ancestor(of: content, matching: find.byType(SlideTransition)),
      );
      expect(
        slides.map((SlideTransition slide) => slide.position.value),
        containsAll([const Offset(-0.1, 0), const Offset(0.75, 0)]),
      );

      final ScaleTransition scale = tester.widget<ScaleTransition>(
        find.ancestor(of: content, matching: find.byType(ScaleTransition)),
      );
      expect(scale.scale.value, closeTo(0.9, 0.001));
    });

    testWidgets('removes the complete route stack with offAll', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));
      unawaited(navigation.to<void>(() => const Text('details')));
      await tester.pumpAndSettle();

      unawaited(navigation.offAll<void>(() => const Text('root')));
      await tester.pumpAndSettle();

      expect(find.text('root'), findsOneWidget);
      expect(navigation.navigatorKey.currentState!.canPop(), false);
    });

    testWidgets('supports named navigation methods', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(
        TestApp(
          navigatorKey: navigation.navigatorKey,
          initialRoute: '/',
          routes: {
            '/': (BuildContext _) => const Text('home'),
            '/details': (BuildContext _) => const Text('details'),
            '/replacement': (BuildContext _) => const Text('replacement'),
            '/root': (BuildContext _) => const Text('root'),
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

    testWidgets('pushes a custom route', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await tester.pumpWidget(TestApp(navigatorKey: navigation.navigatorKey, home: const Text('home')));

      unawaited(
        navigation.toRoute<void>(
          PageRouteBuilder<void>(
            pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Text('custom'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('custom'), findsOneWidget);
    });
  });
}
