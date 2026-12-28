import 'package:flutter/widgets.dart';

class TestApp extends WidgetsApp {
  TestApp({
    super.key,
    super.home,
    super.navigatorKey,
    super.navigatorObservers,
    super.builder,
    super.locale,
    super.supportedLocales,
    super.initialRoute,
    super.routes,
  }) : super(color: const Color(0xFFFFFFFF), pageRouteBuilder: _buildRoute);

  static PageRoute<T> _buildRoute<T>(RouteSettings settings, WidgetBuilder builder) =>
      PageRouteBuilder<T>(
        settings: settings,
        pageBuilder: (BuildContext context, Animation<double> _, Animation<double> _) => builder(context),
      );
}
