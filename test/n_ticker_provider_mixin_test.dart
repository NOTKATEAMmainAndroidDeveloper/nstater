import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

import 'test_app.dart';

class SingleTickerController extends NController<SingleTickerController>
    with NSingleTickerProviderMixin<SingleTickerController> {
  late final AnimationController animation;

  @override
  void onInit() {
    animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    super.onInit();
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }
}

class MultiTickerController extends NController<MultiTickerController>
    with NTickerProviderMixin<MultiTickerController> {
  late final AnimationController first;
  late final AnimationController second;

  @override
  void onInit() {
    first = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    second = AnimationController(vsync: this, duration: const Duration(milliseconds: 200));
    super.onInit();
  }

  @override
  void dispose() {
    first.dispose();
    second.dispose();
    super.dispose();
  }
}

void main() {
  group('controller ticker provider mixins', () {
    testWidgets('single ticker drives an AnimationController', (WidgetTester tester) async {
      late SingleTickerController controller;
      await tester.pumpWidget(
        TestApp(
          home: NState<SingleTickerController>(
            create: () => controller = SingleTickerController(),
            builder: (SingleTickerController _) => const SizedBox(),
          ),
        ),
      );

      controller.animation.forward();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.animation.value, closeTo(0.5, 0.05));

      await tester.pumpWidget(TestApp(home: const SizedBox()));
      expect(controller.isDisposed, true);
    });

    testWidgets('single ticker mixin rejects a second active ticker', (WidgetTester tester) async {
      late SingleTickerController controller;
      await tester.pumpWidget(
        TestApp(
          home: NState<SingleTickerController>(
            create: () => controller = SingleTickerController(),
            builder: (SingleTickerController _) => const SizedBox(),
          ),
        ),
      );

      expect(() => AnimationController(vsync: controller), throwsA(isA<FlutterError>()));
    });

    testWidgets('multi ticker mixin supports multiple AnimationControllers', (WidgetTester tester) async {
      late MultiTickerController controller;
      await tester.pumpWidget(
        TestApp(
          home: NState<MultiTickerController>(
            create: () => controller = MultiTickerController(),
            builder: (MultiTickerController _) => const SizedBox(),
          ),
        ),
      );

      controller.first.forward();
      controller.second.forward();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(controller.first.value, closeTo(0.5, 0.05));
      expect(controller.second.value, closeTo(0.25, 0.05));
    });

    testWidgets('TickerMode mutes controller animations', (WidgetTester tester) async {
      late SingleTickerController controller;
      await tester.pumpWidget(
        TestApp(
          home: TickerMode(
            enabled: false,
            child: NState<SingleTickerController>(
              create: () => controller = SingleTickerController(),
              builder: (SingleTickerController _) => const SizedBox(),
            ),
          ),
        ),
      );

      controller.animation.forward();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(controller.animation.value, 0);
    });
  });
}
