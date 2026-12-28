import 'package:flutter/widgets.dart';
import 'package:nstater/nstater.dart';

import 'demo_widgets.dart';

class NavigationScreen extends StatelessWidget {
  const NavigationScreen({super.key});

  @override
  Widget build(BuildContext context) => NState<_NavigationController>(
    create: _NavigationController.new,
    builder:
        (controller) => DemoPage(
          title: 'Navigation',
          back: () => N.navigation.back<void>(),
          children: [
            Text('Application locale: ${Localizations.localeOf(N.context!)}'),
            NField(
              data: controller.selection,
              builder: (value) => Text(value ?? 'Nothing selected'),
            ),
            SizedBox(
              height: 190,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Navigator(
                  key: controller.navigation.config.navigatorKey,
                  observers: [controller.navigation.config.observer],
                  onGenerateRoute:
                      (settings) => PageRouteBuilder<void>(
                        settings: settings,
                        pageBuilder:
                            (_, _, _) => ColoredBox(
                              color: const Color(0xFFFFFBFF),
                              child: Center(
                                child: DemoButton(
                                  'Open nested route',
                                  controller.openPicker,
                                ),
                              ),
                            ),
                      ),
                ),
              ),
            ),
          ],
        ),
  );
}

class _NavigationController extends NController<_NavigationController> {
  final navigation = N.navigation.forKey('example-picker');
  final selection = NVar<String?>(null);

  Future<void> openPicker() async {
    final result = await navigation.to<String>(
      () => ColoredBox(
        color: const Color(0xFFFFFBFF),
        child: Center(
          child: DemoButton(
            'Return selected item',
            () => navigation.back(result: 'Selected: Mint'),
          ),
        ),
      ),
      animation: NRouteAnimation.slideFromRight,
      settings: const RouteSettings(name: 'example-picker/detail'),
    );

    if (!isDisposed && result != null) {
      selection.value = result;
    }
  }

  @override
  void dispose() {
    selection.dispose();
    super.dispose();
  }
}
