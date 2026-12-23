import 'package:flutter/widgets.dart';

import '../n_route_animation/n_route_animation.dart';
import '../n_route_animation/n_bottom_sheet_animation.dart';

/// Settings for routes built by a navigator.
class NNavigationConfig {
  /// Creates a configuration with an optional navigator observer.
  NNavigationConfig({NavigatorObserver? observer}) : observer = observer ?? NavigatorObserver();

  /// Attach this observer to the Flutter navigator for this configuration.
  final NavigatorObserver observer;

  /// Attach this key to the Flutter navigator for this configuration.
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  /// Default transition for routes built by this navigator.
  ///
  /// Set to null to inherit from the parent navigator or fall back to fade.
  NRouteAnimation? defaultAnimation;

  /// The default bottom sheet transition, inherited from the parent when null.
  NBottomSheetAnimation? defaultBottomSheetAnimation;
}
