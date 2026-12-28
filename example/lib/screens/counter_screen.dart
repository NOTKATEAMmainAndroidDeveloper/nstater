import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

import 'demo_widgets.dart';

class CounterScreen extends StatelessWidget {
  const CounterScreen({super.key});

  @override
  Widget build(BuildContext context) => NState<_CounterController>(
    create: _CounterController.new,
    builder:
        (controller) => DemoPage(
          title: 'Counter',
          back: () => N.navigation.back<void>(),
          children: [
            NField(
              data: controller.count,
              builder: (value) => Text('Reactive count: $value'),
            ),
            Text('Count at controller rebuild: ${controller.count.value}'),
            DemoButton('Increment reactive count', controller.increment),
            DemoButton('Rebuild the controller view', controller.rebuild),
          ],
        ),
  );
}

class _CounterController extends NController<_CounterController> {
  final count = NVar(0);

  void increment() => count.value++;

  void rebuild() => update();

  @override
  void dispose() {
    count.dispose();
    super.dispose();
  }
}
