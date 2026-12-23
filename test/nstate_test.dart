import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

import 'test_app.dart';

class CounterController extends NController<CounterController> {
  int count = 0;
  bool beforeMountCalled = false;
  bool onInitCalled = false;
  bool onReadyCalled = false;
  bool disposed = false;

  void increment() {
    count++;
    update();
  }

  @override
  void beforeMount() {
    super.beforeMount();
    beforeMountCalled = true;
  }

  @override
  void onInit() {
    super.onInit();
    onInitCalled = true;
  }

  @override
  void onReady() {
    super.onReady();
    onReadyCalled = true;
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

class OrderedLifecycleController extends NController<OrderedLifecycleController> {
  OrderedLifecycleController(this.events);

  final List<String> events;
  int value = 0;

  @override
  void beforeMount() {
    events.add('beforeMount');
    super.beforeMount();
  }

  @override
  void onInit() {
    events.add('onInit');
    value = 42;
    update();
    super.onInit();
  }

  @override
  void onReady() {
    events.add('onReady');
    super.onReady();
  }
}

void main() {
  group('NState', () {
    testWidgets('creates and provides controller', (WidgetTester tester) async {
      await tester.pumpWidget(
        TestApp(
          home: NState<CounterController>(
            create: () => CounterController(),
            builder: (CounterController controller) => Text('${controller.count}'),
          ),
        ),
      );

      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('calls lifecycle methods in correct order', (WidgetTester tester) async {
      CounterController? controller;

      await tester.pumpWidget(
        TestApp(
          home: NState<CounterController>(
            create: () {
              controller = CounterController();

              return controller!;
            },
            builder: (CounterController c) => const SizedBox(),
          ),
        ),
      );

      expect(controller!.beforeMountCalled, true);
      expect(controller!.onInitCalled, true);

      // Wait for microtask (onReady)
      await tester.pumpAndSettle();
      expect(controller!.onReadyCalled, true);
    });

    testWidgets('rebuilds when controller calls update', (WidgetTester tester) async {
      await tester.pumpWidget(
        TestApp(
          home: NState<CounterController>(
            create: () => CounterController(),
            builder:
                (CounterController controller) => Column(
                  children: [
                    Text('${controller.count}'),
                    GestureDetector(onTap: controller.increment, child: const Text('Increment')),
                  ],
                ),
          ),
        ),
      );

      expect(find.text('0'), findsOneWidget);

      await tester.tap(find.text('Increment'));
      await tester.pump();

      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('disposes controller on unmount', (WidgetTester tester) async {
      CounterController? controller;

      await tester.pumpWidget(
        TestApp(
          home: NState<CounterController>(
            create: () {
              controller = CounterController();

              return controller!;
            },
            builder: (CounterController c) => const SizedBox(),
          ),
        ),
      );

      expect(controller!.disposed, false);

      // Remove widget
      await tester.pumpWidget(TestApp(home: const SizedBox()));

      expect(controller!.disposed, true);
    });

    testWidgets('controller does not rebuild after dispose', (WidgetTester tester) async {
      CounterController? controller;
      int buildCount = 0;

      await tester.pumpWidget(
        TestApp(
          home: NState<CounterController>(
            create: () {
              controller = CounterController();

              return controller!;
            },
            builder: (CounterController c) {
              buildCount++;

              return Text('${c.count}');
            },
          ),
        ),
      );

      buildCount = 0; // Reset

      // Remove widget
      await tester.pumpWidget(TestApp(home: const SizedBox()));

      // Try to update disposed controller
      controller!.increment();
      await tester.pump();

      expect(buildCount, 0);
    });

    testWidgets('initializes controller before the first build', (WidgetTester tester) async {
      final List<String> events = <String>[];

      await tester.pumpWidget(
        TestApp(
          home: NState<OrderedLifecycleController>(
            create: () => OrderedLifecycleController(events),
            builder: (OrderedLifecycleController controller) {
              events.add('build');

              return Text('${controller.value}');
            },
          ),
        ),
      );

      expect(find.text('42'), findsOneWidget);
      expect(events, ['beforeMount', 'onInit', 'build', 'onReady']);
    });

    testWidgets('does not dispose a controller owned by a service registry', (WidgetTester tester) async {
      final NServices services = NServices();
      final CounterController controller = CounterController();
      await services.register<CounterController>(controller);

      await tester.pumpWidget(
        TestApp(
          home: NState<CounterController>(
            create: services.get<CounterController>,
            builder: (CounterController value) => Text('${value.count}'),
          ),
        ),
      );

      await tester.pumpWidget(TestApp(home: const SizedBox()));
      expect(controller.isGlobal, true);
      expect(controller.disposed, false);

      await services.unregister<CounterController>();
      expect(controller.disposed, true);
    });
  });
}
