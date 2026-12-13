import 'package:flutter/widgets.dart';

import 'n_route_animation.dart';

/// Context-free navigation backed by a [NavigatorState].
class NNavigation {
  /// Creates an independent navigation facade.
  NNavigation() : navigatorKey = GlobalKey<NavigatorState>();

  /// Attach this key to `MaterialApp.navigatorKey`.
  final GlobalKey<NavigatorState> navigatorKey;

  final Map<dynamic, GlobalKey<NavigatorState>> _navigatorAdditionalKeys = {};

  /// The current navigator context, when the navigator is mounted.
  BuildContext? get context => navigatorKey.currentContext;

  /// Whether the navigator is ready to handle commands.
  bool get isReady => navigatorKey.currentState != null;

  /// Returns the key to attach to a nested navigator identified by [key].
  GlobalKey<NavigatorState> navigatorAdditionalKey(dynamic key) {
    if (!_navigatorAdditionalKeys.containsKey(key)) _navigatorAdditionalKeys[key] = GlobalKey<NavigatorState>();

    return _navigatorAdditionalKeys[key]!;
  }

  /// Pushes a material route built by [page].
  Future<T?> to<T extends Object?>(
    Widget Function() page, {
    NRouteAnimation animation = NRouteAnimation.fade,
    Duration? duration,
    RouteSettings? settings,
    bool fullscreenDialog = false,
    bool maintainState = true,
    dynamic key,
  }) => _state(key).push<T>(
    _buildRoute<T>(
      page,
      animation: animation,
      duration: duration,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
      maintainState: maintainState,
    ),
  );

  /// Pushes an application named route.
  Future<T?> toNamed<T extends Object?>(String routeName, {Object? arguments, dynamic key}) =>
      _state(key).pushNamed<T>(routeName, arguments: arguments);

  /// Pops the current route with an optional [result].
  void back<T extends Object?>({T? result, dynamic key}) => _state(key).pop<T>(result);

  /// Replaces the current route with a material route built by [page].
  Future<T?> off<T extends Object?, TO extends Object?>(
    Widget Function() page, {
    NRouteAnimation animation = NRouteAnimation.fade,
    Duration? duration,
    TO? result,
    RouteSettings? settings,
    bool fullscreenDialog = false,
    bool maintainState = true,
    dynamic key,
  }) => _state(key).pushReplacement<T, TO>(
    _buildRoute<T>(
      page,
      animation: animation,
      duration: duration,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
      maintainState: maintainState,
    ),
    result: result,
  );

  /// Replaces the current route with a named route.
  Future<T?> offNamed<T extends Object?, TO extends Object?>(
    String routeName, {
    TO? result,
    Object? arguments,
    dynamic key,
  }) => _state(key).pushReplacementNamed<T, TO>(routeName, result: result, arguments: arguments);

  /// Pushes [page] and removes every previous route.
  Future<T?> offAll<T extends Object?>(
    Widget Function() page, {
    NRouteAnimation animation = NRouteAnimation.fade,
    Duration? duration,
    RouteSettings? settings,
    bool fullscreenDialog = false,
    bool maintainState = true,
    dynamic key,
  }) => _state(key).pushAndRemoveUntil<T>(
    _buildRoute<T>(
      page,
      animation: animation,
      duration: duration,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
      maintainState: maintainState,
    ),
    (_) => false,
  );

  /// Pushes a named route and removes every previous route.
  Future<T?> offAllNamed<T extends Object?>(String routeName, {Object? arguments, dynamic key}) =>
      _state(key).pushNamedAndRemoveUntil<T>(routeName, (_) => false, arguments: arguments);

  /// Pushes an arbitrary [route].
  Future<T?> toRoute<T extends Object?>(Route<T> route, {dynamic key}) => _state(key).push<T>(route);

  PageRouteBuilder<T> _buildRoute<T extends Object?>(
    Widget Function() page, {
    required NRouteAnimation animation,
    required Duration? duration,
    required RouteSettings? settings,
    required bool fullscreenDialog,
    required bool maintainState,
  }) => PageRouteBuilder<T>(
    pageBuilder: (_, _, _) => page(),
    transitionsBuilder: animation.buildTransitions,
    transitionDuration: duration ?? animation.duration,
    reverseTransitionDuration: duration ?? animation.reverseDuration,
    settings: settings,
    fullscreenDialog: fullscreenDialog,
    maintainState: maintainState,
  );

  NavigatorState _state(dynamic key) {
    final state = key == null ? navigatorKey.currentState : navigatorAdditionalKey(key).currentState;

    if (state == null) {
      throw StateError(
        'N.navigation is not ready. Attach N.navigation.navigatorKey '
        'to MaterialApp.navigatorKey before navigating.',
      );
    }

    return state;
  }
}
