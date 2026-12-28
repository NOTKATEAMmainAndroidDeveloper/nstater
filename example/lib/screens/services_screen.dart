import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

import 'demo_widgets.dart';

Future<void> registerDemoServices() async {
  await N.services.register(const _Greeting('Hello from the default service.'));
  await N.services.register(
    const _Greeting('Hello from the named service.'),
    name: 'alternate',
  );
}

class _Greeting {
  final String message;

  const _Greeting(this.message);
}

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) => NState<_ServicesController>(
    create: _ServicesController.new,
    builder:
        (controller) => DemoPage(
          title: 'Services',
          back: () => N.navigation.back<void>(),
          children: [
            NField(data: controller.message, builder: (value) => Text(value)),
            DemoButton('Use default service', () => controller.select()),
            DemoButton(
              'Use named service',
              () => controller.select(name: 'alternate'),
            ),
          ],
        ),
  );
}

class _ServicesController extends NController<_ServicesController> {
  final message = NVar(N.services.get<_Greeting>().message);

  void select({String? name}) {
    message.value = N.services.get<_Greeting>(name: name).message;
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }
}
