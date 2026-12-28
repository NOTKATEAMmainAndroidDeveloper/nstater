import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

import 'test_app.dart';

const ValueKey<String> _sheet = ValueKey<String>('sheet');
const ValueKey<String> _background = ValueKey<String>('background');
const ValueKey<String> _nested = ValueKey<String>('nested');

Future<void> _mount(WidgetTester tester, NNavigation navigation, {bool observe = true}) => tester.pumpWidget(
  TestApp(
    navigatorKey: navigation.navigatorKey,
    navigatorObservers: [if (observe) navigation.config.observer],
    home: NRouteBackground(
      navigation: navigation,
      child: const Center(child: Text('home')),
    ),
  ),
);

Widget _content() => const SizedBox(key: _sheet, width: double.infinity, height: 1000);

Finder get _activeSnapshots => find.byWidgetPredicate(
  (Widget widget) => widget is SnapshotWidget && widget.controller.allowSnapshotting,
  skipOffstage: false,
);

void main() {
  testWidgets('root and nested navigators publish to one observer', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    final NNavigation nested = navigation.forKey(_nested);
    expect(nested.observer, same(navigation.observer));
    expect(nested.config.observer, isNot(same(navigation.config.observer)));
    final List<NNavigationEvent> received = <NNavigationEvent>[];
    final StreamSubscription<NNavigationEvent> subscription = navigation.observer.events.listen(received.add);
    addTearDown(subscription.cancel);

    await tester.pumpWidget(
      TestApp(
        navigatorKey: navigation.navigatorKey,
        navigatorObservers: [navigation.config.observer],
        home: Navigator(
          key: nested.navigatorKey,
          observers: [nested.config.observer],
          onGenerateRoute: (RouteSettings settings) => PageRouteBuilder<void>(
            settings: settings,
            pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Text('nested'),
          ),
        ),
      ),
    );
    final Iterable<NNavigationEvent> pushes = received.where(
      (NNavigationEvent event) => event.type == NNavigationEventType.push,
    );
    expect(pushes.map((NNavigationEvent event) => event.key), unorderedEquals([null, _nested]));
    expect(
      pushes.map((NNavigationEvent event) => event.navigator),
      unorderedEquals([navigation.navigatorKey.currentState, nested.navigatorKey.currentState]),
    );
    expect(navigation.observer.history, received);
  });

  testWidgets('history records direct pushes, replacements, removals and pops', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    final NavigatorState state = navigation.navigatorKey.currentState!;
    final Route<dynamic> root = navigation.observer.routes.single;
    final PageRouteBuilder<void> first = PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/first'),
      pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Text('first'),
    );
    final PageRouteBuilder<void> second = PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/second'),
      pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Text('second'),
    );
    final PageRouteBuilder<void> third = PageRouteBuilder<void>(
      settings: const RouteSettings(name: '/third'),
      pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Text('third'),
    );
    unawaited(state.push(first));
    await tester.pumpAndSettle();
    unawaited(state.pushReplacement(second));
    await tester.pumpAndSettle();
    unawaited(state.push(third));
    await tester.pumpAndSettle();
    state.removeRoute(second);
    state.pop();
    await tester.pumpAndSettle();

    final NNavigationObserver observer = navigation.observer;
    final NNavigationEvent firstPush = observer.history.singleWhere(
      (NNavigationEvent event) => event.type == NNavigationEventType.push && event.routeName == '/first',
    );
    final NNavigationEvent replacement = observer.history.singleWhere(
      (NNavigationEvent event) => event.type == NNavigationEventType.replace,
    );
    final NNavigationEvent removal = observer.history.singleWhere(
      (NNavigationEvent event) => event.type == NNavigationEventType.remove,
    );
    final NNavigationEvent pop = observer.history.singleWhere(
      (NNavigationEvent event) => event.type == NNavigationEventType.pop,
    );
    expect(replacement.routeName, '/second');
    expect(replacement.previousRouteName, '/first');
    expect(replacement.previousRouteId, firstPush.routeId);
    expect(removal.routeId, replacement.routeId);
    expect(pop.routeName, '/third');
    expect({firstPush.routeId, replacement.routeId, pop.routeId}, hasLength(3));
    expect(firstPush.routeId, isNotNull);
    expect(firstPush.route, isNull);
    expect(replacement.route, isNull);
    expect(replacement.previousRoute, isNull);
    expect(pop.route, isNull);
    expect(firstPush.navigator, same(state));
    expect(observer.routes, [root]);
    await tester.pumpWidget(const SizedBox());
    expect(firstPush.navigator, isNull);
    expect(observer.routes, isEmpty);
    expect(firstPush.routeName, '/first');
    expect(() => observer.history.clear(), throwsUnsupportedError);
    expect(() => observer.routes.clear(), throwsUnsupportedError);
  });

  for (final (String label, double? maxHeight, bool scrollControlled, double pixels)
      in <(String, double?, bool, double)>[
        ('default', null, false, 337.5),
        ('scroll controlled', null, true, 600),
        ('explicit 90 percent', 0.9, false, 540),
        ('explicit height overrides scroll controlled', 0.4, true, 240),
      ]) {
    testWidgets('bottom sheet height uses $label', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await _mount(tester, navigation);
      unawaited(navigation.bottomSheet<void>(_content, maxHeight: maxHeight, isScrollControlled: scrollControlled));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(_sheet)).height, closeTo(pixels, 0.01));
    });
  }

  for (final double invalid in [0.0, -0.1, 1.01, double.nan, double.infinity]) {
    testWidgets('rejects invalid maxHeight $invalid', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await _mount(tester, navigation);
      expect(() => navigation.bottomSheet<void>(_content, maxHeight: invalid), throwsArgumentError);
      expect(find.byKey(_sheet), findsNothing);
    });
  }

  testWidgets('returns the result passed when closing a sheet', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    final Future<String?> result = navigation.bottomSheet<String>(_content);
    await tester.pumpAndSettle();
    navigation.back(result: 'selected');
    await tester.pumpAndSettle();
    expect(await result, 'selected');
  });

  for (final NRouteSnapshotMode mode in NRouteSnapshotMode.values) {
    testWidgets('home background uses the $mode snapshot lifecycle', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await _mount(tester, navigation);
      expect(_activeSnapshots, findsNothing);
      unawaited(navigation.bottomSheet<void>(_content, snapshotMode: mode));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_activeSnapshots, mode == NRouteSnapshotMode.disabled ? findsNothing : findsOneWidget);
      await tester.pumpAndSettle();
      expect(_activeSnapshots, mode == NRouteSnapshotMode.whileCovered ? findsOneWidget : findsNothing);
      navigation.back<void>();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_activeSnapshots, mode == NRouteSnapshotMode.disabled ? findsNothing : findsOneWidget);
      await tester.pumpAndSettle();
      expect(_activeSnapshots, findsNothing);
    });
  }

  for (final NRouteSnapshotMode? override in [null, NRouteSnapshotMode.disabled]) {
    testWidgets('sheet snapshot override $override takes precedence over page defaults', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await _mount(tester, navigation);
      unawaited(
        navigation.to<void>(
          () => const Text('lower'),
          animation: const NRouteAnimation.custom(secondarySnapshotMode: NRouteSnapshotMode.whileCovered),
        ),
      );
      await tester.pumpAndSettle();
      unawaited(navigation.bottomSheet<void>(_content, snapshotMode: override));
      await tester.pumpAndSettle();
      expect(_activeSnapshots, override == null ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('dialog does not turn on the bottom sheet snapshot path', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    unawaited(
      showGeneralDialog<void>(
        context: tester.element(find.text('home')),
        pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => const Center(child: Text('dialog')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsOneWidget);
    expect(_activeSnapshots, findsNothing);
  });

  testWidgets('background effect runs only on the covered page and preserves its element', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    final Element home = tester.element(find.text('home'));
    final List<double> progress = <double>[];
    unawaited(
      navigation.bottomSheet<void>(
        _content,
        bgAnimation: NBottomSheetBackground.custom(
          transitionsBuilder: (BuildContext _, Animation<double> animation, Widget child) {
            progress.add(animation.value);

            return KeyedSubtree(key: _background, child: child);
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(progress.any((double value) => value > 0 && value < 1), isTrue);
    expect(find.descendant(of: find.byKey(_background), matching: find.text('home')), findsOneWidget);
    expect(find.descendant(of: find.byKey(_background), matching: find.byKey(_sheet)), findsNothing);
    expect(tester.element(find.text('home')), same(home));
    navigation.back<void>();
    await tester.pumpAndSettle();
    expect(find.byKey(_background), findsNothing);
    expect(tester.element(find.text('home')), same(home));
  });

  testWidgets('replacing the page under a sheet transfers the background effect', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    final Route<dynamic> home = navigation.observer.routes.single;

    unawaited(
      navigation.bottomSheet<void>(
        _content,
        bgAnimation: NBottomSheetBackground.custom(
          transitionsBuilder: (BuildContext _, Animation<double> _, Widget child) =>
              KeyedSubtree(key: _background, child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.text('home'), matching: find.byKey(_background)), findsOneWidget);

    navigation.navigatorKey.currentState!.replace(
      oldRoute: home,
      newRoute: PageRouteBuilder<void>(
        pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) => NRouteBackground(
          navigation: navigation,
          child: const Center(child: Text('replacement')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_sheet), findsOneWidget);
    expect(find.ancestor(of: find.text('replacement'), matching: find.byKey(_background)), findsOneWidget);

    navigation.back<void>();
    await tester.pumpAndSettle();
    expect(find.text('replacement'), findsOneWidget);
    expect(find.byKey(_background), findsNothing);
  });

  testWidgets('a stacked sheet animates the sheet underneath it', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    unawaited(navigation.bottomSheet<void>(() => const SizedBox(height: 280, child: Text('lower sheet'))));
    await tester.pumpAndSettle();
    final Element lower = tester.element(find.text('lower sheet'));

    unawaited(
      navigation.bottomSheet<void>(
        () => const SizedBox(height: 180, child: Text('upper sheet')),
        bgAnimation: NBottomSheetBackground.custom(
          transitionsBuilder: (BuildContext _, Animation<double> _, Widget child) =>
              KeyedSubtree(key: _background, child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('upper sheet'), findsOneWidget);
    expect(find.ancestor(of: find.text('lower sheet'), matching: find.byKey(_background)), findsOneWidget);
    expect(find.ancestor(of: find.text('home'), matching: find.byKey(_background)), findsNothing);
    expect(tester.element(find.text('lower sheet')), same(lower));

    navigation.back<void>();
    await tester.pumpAndSettle();
    expect(find.byKey(_background), findsNothing);
    expect(tester.element(find.text('lower sheet')), same(lower));
  });

  testWidgets('an unattached observer leaves the sheet usable without background effects', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation, observe: false);
    unawaited(
      navigation.bottomSheet<void>(
        _content,
        snapshotMode: NRouteSnapshotMode.whileCovered,
        bgAnimation: NBottomSheetBackground.custom(
          transitionsBuilder: (BuildContext _, Animation<double> _, Widget child) =>
              KeyedSubtree(key: _background, child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(_sheet), findsOneWidget);
    expect(find.byKey(_background), findsNothing);
    expect(_activeSnapshots, findsNothing);
    expect(navigation.observer.history, isEmpty);
  });

  testWidgets('fade sheet tracks a drag and returns to its position after a short drag', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    unawaited(navigation.bottomSheet<void>(_content, animation: NBottomSheetAnimation.fade));
    await tester.pumpAndSettle();
    final Finder sheet = find.byKey(_sheet);
    final Offset start = tester.getTopLeft(sheet);
    final TestGesture gesture = await tester.startGesture(tester.getCenter(sheet));
    await gesture.moveBy(const Offset(0, 25));
    await tester.pump();
    final Offset afterThreshold = tester.getTopLeft(sheet);
    await gesture.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(tester.getTopLeft(sheet).dy - afterThreshold.dy, closeTo(40, 1));
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sheet), start);
  });

  testWidgets('cancelling a drag restores the sheet without closing it', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    unawaited(navigation.bottomSheet<void>(_content));
    await tester.pumpAndSettle();
    final Finder sheet = find.byKey(_sheet);
    final Offset start = tester.getTopLeft(sheet);
    final TestGesture gesture = await tester.startGesture(tester.getCenter(sheet));
    await gesture.moveBy(const Offset(0, 25));
    await gesture.moveBy(const Offset(0, 210));
    await tester.pump();
    expect(tester.getTopLeft(sheet).dy, greaterThan(start.dy));

    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sheet), start);
  });

  testWidgets('the transparent barrier exposes its label and dismisses on tap', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    final Future<void> result = navigation.bottomSheet<void>(_content, barrierLabel: 'Close details');
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (Widget widget) => widget is ModalBarrier && widget.semanticsLabel == 'Close details' && widget.color == null,
      ),
      findsOneWidget,
    );

    await tester.tapAt(const Offset(25, 25));
    await tester.pumpAndSettle();
    await result;
    expect(find.byKey(_sheet), findsNothing);
  });

  testWidgets('the sheet can use a custom barrier color', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    const Color color = Color(0x66003366);
    unawaited(navigation.bottomSheet<void>(_content, barrierColor: color));
    await tester.pumpAndSettle();
    expect(find.byWidgetPredicate((Widget widget) => widget is ModalBarrier && widget.color == color), findsOneWidget);
  });

  for (final (String label, NBottomSheetBackground preset, Type wrapper) in <(String, NBottomSheetBackground, Type)>[
    ('blur', NBottomSheetBackground.blur, ImageFiltered),
    ('scale', NBottomSheetBackground.scaleDown, Transform),
    ('lift', NBottomSheetBackground.lift, FractionalTranslation),
    ('blur and dim', NBottomSheetBackground.blurAndDim, ImageFiltered),
    ('iOS', NBottomSheetBackground.ios, ClipRRect),
  ]) {
    testWidgets('background preset $label wraps the page while the sheet is open', (WidgetTester tester) async {
      final NNavigation navigation = NNavigation();
      await _mount(tester, navigation);
      final Finder page = find.text('home');
      final Finder wrappers = find.ancestor(of: page, matching: find.byType(wrapper));
      final int baseline = wrappers.evaluate().length;
      unawaited(navigation.bottomSheet<void>(_content, bgAnimation: preset));
      await tester.pumpAndSettle();
      expect(wrappers.evaluate().length, greaterThan(baseline));
      navigation.back<void>();
      await tester.pumpAndSettle();
      expect(wrappers, findsNWidgets(baseline));
    });
  }

  testWidgets('dim preset paints a translucent overlay and removes it on close', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    final Finder overlay = find.byWidgetPredicate(
      (Widget widget) => widget is ColoredBox && widget.color == const Color(0x3D000000),
    );
    expect(overlay, findsNothing);
    unawaited(navigation.bottomSheet<void>(_content, bgAnimation: NBottomSheetBackground.dim));
    await tester.pumpAndSettle();
    expect(overlay, findsOneWidget);
    navigation.back<void>();
    await tester.pumpAndSettle();
    expect(overlay, findsNothing);
  });

  testWidgets('explicit sheet animation overrides the navigator default', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    const ValueKey<String> animationMarker = ValueKey<String>('animation');
    navigation.config.defaultBottomSheetAnimation = NBottomSheetAnimation.custom(
      transitionsBuilder: (BuildContext _, Animation<double> _, Animation<double> _, Widget child) =>
          KeyedSubtree(key: animationMarker, child: child),
    );
    await _mount(tester, navigation);
    unawaited(navigation.bottomSheet<void>(_content));
    await tester.pumpAndSettle();
    expect(find.byKey(animationMarker), findsOneWidget);
    navigation.back<void>();
    await tester.pumpAndSettle();

    unawaited(navigation.bottomSheet<void>(_content, animation: NBottomSheetAnimation.none));
    await tester.pumpAndSettle();
    expect(find.byKey(animationMarker), findsNothing);
    expect(find.byKey(_sheet), findsOneWidget);
  });

  testWidgets('long drag closes the sheet and clears tracking', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    final Route<dynamic> background = navigation.observer.routes.single;
    final Future<String?> result = navigation.bottomSheet<String>(
      _content,
      snapshotMode: NRouteSnapshotMode.whileCovered,
    );
    await tester.pumpAndSettle();
    expect(navigation.observer.bottomSheetFor(background), isNotNull);
    await tester.dragFrom(tester.getCenter(find.byKey(_sheet)), const Offset(0, 270));
    await tester.pumpAndSettle();
    expect(await result, isNull);
    expect(find.byKey(_sheet), findsNothing);
    expect(navigation.observer.bottomSheetFor(background), isNull);
    expect(_activeSnapshots, findsNothing);
  });

  testWidgets('route effects apply color and blur to the covered page', (WidgetTester tester) async {
    final NNavigation navigation = NNavigation();
    await _mount(tester, navigation);
    unawaited(
      navigation.to<void>(
        () => const Text('lower'),
        animation: const NRouteAnimation.custom(
          secondary: NRouteEffects(
            blurSigma: (begin: 0, end: 8),
            overlayColor: (begin: Color(0x00000000), end: Color(0x66000000)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final Finder lower = find.text('lower', skipOffstage: false);
    final Finder blur = find.ancestor(of: lower, matching: find.byType(ImageFiltered, skipOffstage: false));
    final Finder overlay = find.byWidgetPredicate(
      (Widget widget) => widget is ColoredBox && widget.color == const Color(0x66000000),
      skipOffstage: false,
    );
    expect(tester.widget<ImageFiltered>(blur).enabled, isFalse);
    unawaited(navigation.to<void>(() => const Text('upper')));
    await tester.pumpAndSettle();
    expect(tester.widget<ImageFiltered>(blur).enabled, isTrue);
    expect(overlay, findsOneWidget);
    navigation.back<void>();
    await tester.pumpAndSettle();
    expect(tester.widget<ImageFiltered>(blur).enabled, isFalse);
    expect(overlay, findsNothing);
  });
}
