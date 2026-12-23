import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

class _TrackedAnimation extends AnimationController {
  _TrackedAnimation(TickerProvider vsync) : super(vsync: vsync, value: 0.5);

  final Set<void Function(AnimationStatus)> statusListeners = <AnimationStatusListener>{};

  @override
  void addStatusListener(AnimationStatusListener listener) {
    statusListeners.add(listener);
    super.addStatusListener(listener);
  }

  @override
  void removeStatusListener(AnimationStatusListener listener) {
    statusListeners.remove(listener);
    super.removeStatusListener(listener);
  }
}

void main() {
  testWidgets('rebuilding a route transition reuses and disposes its curve listener', (WidgetTester tester) async {
    final _TrackedAnimation first = _TrackedAnimation(tester);
    final _TrackedAnimation second = _TrackedAnimation(tester);
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    Future<void> pumpTransition(Animation<double> animation, Curve curve) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (BuildContext context) => NRouteAnimation.custom(curve: curve).buildTransitions(
            context,
            animation,
            kAlwaysDismissedAnimation,
            const SizedBox(),
          ),
        ),
      ),
    );

    await pumpTransition(first, Curves.linear);
    expect(first.statusListeners, hasLength(1));
    final void Function(AnimationStatus) listener = first.statusListeners.single;

    for (final Curve curve in [Curves.easeIn, Curves.easeOut, Curves.linear]) {
      await pumpTransition(first, curve);
      expect(first.statusListeners, {listener});
    }

    await pumpTransition(second, Curves.linear);
    expect(first.statusListeners, isEmpty);
    expect(second.statusListeners, hasLength(1));

    await tester.pumpWidget(const SizedBox());
    expect(second.statusListeners, isEmpty);
  });
}
