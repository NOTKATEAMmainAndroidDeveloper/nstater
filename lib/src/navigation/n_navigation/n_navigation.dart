import 'package:flutter/widgets.dart';

import '../n_route_animation/n_bottom_sheet_animation.dart';
import 'n_bottom_sheet_route.dart';
import 'n_navigation_config.dart';
import 'n_navigation_observer.dart';
import 'n_route_background.dart';
import '../n_route_animation/n_route_animation.dart';

export 'n_navigation_observer.dart' show NNavigationObserver, NNavigationEvent, NNavigationEventType;

/// Context-free navigation backed by a [NavigatorState].
class NNavigation {
  /// Creates an independent navigation facade.
  NNavigation() : this._();

  NNavigation._([this._key, this._parent]);

  /// Settings specific to this navigator.
  late final NNavigationConfig config = NNavigationConfig(observer: observer.createNavigatorObserver(_key));

  /// The navigator key stored in [config].
  GlobalKey<NavigatorState> get navigatorKey => config.navigatorKey;

  /// Collects events from this navigation facade and its related navigators.
  late final NNavigationObserver observer = _parent?.observer ?? NNavigationObserver();

  final Object? _key;
  final NNavigation? _parent;
  final Map<Object?, NNavigation> _nestedNavigators = {};

  /// The current navigator context, when the navigator is mounted.
  BuildContext? get context => navigatorKey.currentContext;

  /// Whether the navigator is ready to handle commands.
  bool get isReady => navigatorKey.currentState != null;

  /// Returns the navigation facade for the nested navigator identified by [key].
  NNavigation forKey(Object key) => _nestedNavigation(key);

  /// Returns the key to attach to a nested navigator identified by [key].
  @Deprecated('Use forKey(key).config.navigatorKey instead. This method will be removed after version 1.3.0.')
  GlobalKey<NavigatorState> navigatorAdditionalKey(dynamic key) => _nestedNavigation(key).config.navigatorKey;

  NNavigation _nestedNavigation(Object? key) => _nestedNavigators.putIfAbsent(key, () => NNavigation._(key, this));

  NRouteAnimation get _effectiveAnimation =>
      config.defaultAnimation ?? _parent?._effectiveAnimation ?? NRouteAnimation.fade;

  NRouteAnimation _animationFor(Object? key) =>
      key == null ? _effectiveAnimation : _nestedNavigators[key]?._effectiveAnimation ?? _effectiveAnimation;

  NBottomSheetAnimation get _effectiveBottomSheetAnimation =>
      config.defaultBottomSheetAnimation ??
      _parent?._effectiveBottomSheetAnimation ??
      NBottomSheetAnimation.slideFromBottom;

  /// Pushes a material route built by [page].
  Future<T?> to<T extends Object?>(
    Widget Function() page, {
    NRouteAnimation? animation,
    Duration? duration,
    RouteSettings? settings,
    bool fullscreenDialog = false,
    dynamic key,
  }) => _state(key).push<T>(
    _buildRoute<T>(
      page,
      animation: animation ?? _animationFor(key),
      duration: duration,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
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
    NRouteAnimation? animation,
    Duration? duration,
    TO? result,
    RouteSettings? settings,
    bool fullscreenDialog = false,
    dynamic key,
  }) => _state(key).pushReplacement<T, TO>(
    _buildRoute<T>(
      page,
      animation: animation ?? _animationFor(key),
      duration: duration,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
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
    NRouteAnimation? animation,
    Duration? duration,
    RouteSettings? settings,
    bool fullscreenDialog = false,
    dynamic key,
  }) => _state(key).pushAndRemoveUntil<T>(
    _buildRoute<T>(
      page,
      animation: animation ?? _animationFor(key),
      duration: duration,
      settings: settings,
      fullscreenDialog: fullscreenDialog,
    ),
    (Route<dynamic> _) => false,
  );

  /// Pushes a named route and removes every previous route.
  Future<T?> offAllNamed<T extends Object?>(String routeName, {Object? arguments, dynamic key}) =>
      _state(key).pushNamedAndRemoveUntil<T>(routeName, (Route<dynamic> _) => false, arguments: arguments);

  /// Pushes an arbitrary [route].
  Future<T?> toRoute<T extends Object?>(Route<T> route, {dynamic key}) => _state(key).push<T>(route);

  /// Pushes a modal bottom sheet and returns the result passed when it closes.
  ///
  /// The modal barrier is transparent by default. Set [barrierColor] to tint
  /// the barrier, or use [bgAnimation] to dim the covered route.
  /// Supply a localized [barrierLabel] for the accessibility dismiss action.
  Future<T?> bottomSheet<T extends Object?>(
    Widget Function() page, {
    NBottomSheetAnimation? animation,
    NBottomSheetAnimation dragAnimation = NBottomSheetAnimation.dragFromBottom,
    NBottomSheetBackground? bgAnimation,
    NRouteSnapshotMode? snapshotMode,
    double? maxHeight,
    bool isScrollControlled = false,
    String barrierLabel = 'Dismiss',
    Color barrierColor = const Color(0x00000000),
    RouteSettings? settings,
    dynamic key,
  }) {
    final NavigatorState navigator = _state(key);
    final NNavigation navigation = key == null ? this : _nestedNavigators[key] ?? this;

    if (maxHeight != null && (!maxHeight.isFinite || maxHeight <= 0 || maxHeight > 1)) {
      throw ArgumentError.value(maxHeight, 'maxHeight', 'Must be greater than 0 and at most 1.');
    }

    final NBottomSheetRoute<T> route = NBottomSheetRoute<T>(
      builder: (BuildContext _) => page(),
      routeAnimation: animation ?? navigation._effectiveBottomSheetAnimation,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      dragAnimation: dragAnimation,
      bgAnimation: bgAnimation,
      snapshotMode: snapshotMode,
      wrapBackground: (Widget child) => NRouteBackground(navigation: navigation, child: child),
      maxHeight: maxHeight ?? (isScrollControlled ? 1 : 9 / 16),
      settings: settings,
    );
    observer.markBottomSheet(route);
    try {
      return navigator.push<T>(route);
    } catch (_) {
      observer.unmarkBottomSheet(route);
      rethrow;
    }
  }

  PageRouteBuilder<T> _buildRoute<T extends Object?>(
    Widget Function() page, {
    required NRouteAnimation animation,
    required Duration? duration,
    required RouteSettings? settings,
    required bool fullscreenDialog,
  }) => PageRouteBuilder<T>(
    pageBuilder: (BuildContext _, Animation<double> _, Animation<double> _) =>
        NRouteBackground(navigation: this, animation: animation, child: page()),
    transitionsBuilder: animation.buildTransitions,
    transitionDuration: duration ?? animation.duration,
    reverseTransitionDuration: duration ?? animation.reverseDuration,
    settings: settings,
    fullscreenDialog: fullscreenDialog,
    maintainState: animation.maintainState,
  );

  NavigatorState _state(dynamic key) {
    final NavigatorState? state = key == null
        ? navigatorKey.currentState
        : _nestedNavigators[key]?.navigatorKey.currentState;

    if (state != null) return state;

    final dynamic nestedKey = key ?? _key;

    if (nestedKey != null) {
      throw StateError(
        'Nested navigator "$nestedKey" is not ready. Attach forKey(key).config.navigatorKey '
        'to its Navigator before navigating.',
      );
    }

    throw StateError(
      'N.navigation is not ready. Attach N.navigation.config.navigatorKey '
      'to the application navigator before navigating.',
    );
  }
}
