import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

import 'screens/counter_screen.dart';
import 'screens/demo_widgets.dart';
import 'screens/derived_state_screen.dart';
import 'screens/lifecycle_screen.dart';
import 'screens/navigation_screen.dart';
import 'screens/services_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await registerDemoServices();

  runApp(
    WidgetsApp(
      title: 'NStater Examples',
      color: const Color(0xFFF6F4FA),
      textStyle: const TextStyle(color: Color(0xFF211B2C), fontSize: 16),
      navigatorKey: N.navigation.config.navigatorKey,
      navigatorObservers: [N.navigation.config.observer],
      builder: N.contextBuilder,
      pageRouteBuilder:
          <T>(settings, builder) => PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
      home: const _ExampleIndex(),
    ),
  );
}

class _ExampleIndex extends StatelessWidget {
  const _ExampleIndex();

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'NStater Examples',
    children: [
      DemoButton('Counter', () => N.navigation.to<void>(CounterScreen.new)),
      DemoButton(
        'State and rebuilds',
        () => N.navigation.to<void>(DerivedStateScreen.new),
      ),
      DemoButton(
        'Controllers and lifecycle',
        () => N.navigation.to<void>(LifecycleScreen.new),
      ),
      DemoButton('Services', () => N.navigation.to<void>(ServicesScreen.new)),
      DemoButton(
        'Navigation',
        () => N.navigation.to<void>(NavigationScreen.new),
      ),
    ],
  );
}
