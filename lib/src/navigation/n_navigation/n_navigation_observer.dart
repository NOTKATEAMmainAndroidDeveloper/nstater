import 'dart:async';

import 'package:flutter/widgets.dart';

/// The operation reported by a navigator.
enum NNavigationEventType {
  /// A route was pushed.
  push,

  /// A route was popped.
  pop,

  /// A route was removed.
  remove,

  /// A route was replaced.
  replace,

  /// The top route changed.
  changeTop,

  /// A navigation gesture began.
  startUserGesture,

  /// A navigation gesture ended.
  stopUserGesture,
}

/// A navigation event received from an attached Flutter navigator.
class NNavigationEvent {
  NNavigationEvent._(
    this.type,
    this.key,
    NavigatorState navigator,
    Route<dynamic>? route,
    Route<dynamic>? previousRoute,
    this.routeId,
    this.previousRouteId,
  ) : routeName = route?.settings.name,
      previousRouteName = previousRoute?.settings.name,
      _navigator = WeakReference(navigator),
      _route = route == null ? null : WeakReference(route),
      _previousRoute = previousRoute == null ? null : WeakReference(previousRoute);

  final WeakReference<NavigatorState> _navigator;
  final WeakReference<Route<dynamic>>? _route;
  final WeakReference<Route<dynamic>>? _previousRoute;

  /// The affected route identifier within the observer.
  final int? routeId;

  /// The previous route identifier within the observer.
  final int? previousRouteId;

  /// The affected route name at the time of the event.
  final String? routeName;

  /// The previous route name at the time of the event.
  final String? previousRouteName;

  /// The operation reported by the navigator.
  final NNavigationEventType type;

  /// The navigation key, or null for the root navigator.
  final Object? key;

  /// The navigator that reported the event, if it is still mounted.
  NavigatorState? get navigator {
    final NavigatorState? target = _navigator.target;

    return target != null && target.mounted ? target : null;
  }

  /// The affected route, if it is still attached to a navigator.
  Route<dynamic>? get route {
    final Route<dynamic>? target = _route?.target;

    return target?.navigator != null ? target : null;
  }

  /// The previous route, if it is still attached to a navigator.
  Route<dynamic>? get previousRoute {
    final Route<dynamic>? target = _previousRoute?.target;

    return target?.navigator != null ? target : null;
  }
}

/// Collects navigation events from attached navigators in a shared history.
class NNavigationObserver {
  /// Creates an observer for a single navigator identified by [key].
  NavigatorObserver createNavigatorObserver(Object? key) => _NNavigatorObserver(this, key);

  final StreamController<NNavigationEvent> _events = StreamController<NNavigationEvent>.broadcast();
  final List<NNavigationEvent> _history = <NNavigationEvent>[];
  final Expando<int> _routeIds = Expando<int>();
  int _nextRouteId = 0;

  int? _idFor(Route<dynamic>? route) => route == null ? null : (_routeIds[route] ??= ++_nextRouteId);

  /// A broadcast stream of new navigation events.
  Stream<NNavigationEvent> get events => _events.stream;

  /// An unmodifiable copy of the events received so far.
  List<NNavigationEvent> get history => List.unmodifiable(_history);

  /// The distinct routes from the history that are still attached to a navigator.
  List<Route<dynamic>> get routes {
    final Set<Route<dynamic>> routes = Set<Route<dynamic>>.identity();

    for (final NNavigationEvent event in _history) {
      final Route<dynamic>? previousRoute = event.previousRoute;
      final Route<dynamic>? route = event.route;

      if (previousRoute != null) routes.add(previousRoute);

      if (route != null) routes.add(route);
    }

    return List.unmodifiable(routes);
  }

  final Set<PopupRoute<dynamic>> _bottomSheets = Set<PopupRoute<dynamic>>.identity();
  final Map<Route<dynamic>, PopupRoute<dynamic>> _coveringSheets = Map<Route<dynamic>, PopupRoute<dynamic>>.identity();

  /// Returns the tracked bottom sheet covering [route], if any.
  PopupRoute<dynamic>? bottomSheetFor(Route<dynamic> route) => _coveringSheets[route];

  /// Marks [route] for bottom sheet tracking until it completes.
  void markBottomSheet(PopupRoute<dynamic> route) {
    _bottomSheets.add(route);
    route.completed.then((dynamic _) => unmarkBottomSheet(route));
  }

  /// Stops tracking [route] as a bottom sheet.
  void unmarkBottomSheet(PopupRoute<dynamic> route) {
    _bottomSheets.remove(route);
    _coveringSheets.removeWhere((Route<dynamic> _, PopupRoute<dynamic> sheet) => identical(sheet, route));
  }

  void _record(NNavigationEvent event) {
    final Route<dynamic>? route = event._route?.target;
    final Route<dynamic>? previousRoute = event._previousRoute?.target;

    if (event.type == NNavigationEventType.replace && previousRoute != null) {
      final PopupRoute<dynamic>? coveringSheet = _coveringSheets.remove(previousRoute);

      if (route != null && coveringSheet != null) _coveringSheets[route] = coveringSheet;
    }

    if (event.type == NNavigationEventType.push &&
        route is PopupRoute &&
        _bottomSheets.contains(route) &&
        previousRoute != null) {
      _coveringSheets[previousRoute] = route;
    }

    _history.add(event);
    _events.add(event);
  }
}

class _NNavigatorObserver extends NavigatorObserver {
  _NNavigatorObserver(this._observer, this._key);

  final NNavigationObserver _observer;
  final Object? _key;

  void _emit(NNavigationEventType type, [Route<dynamic>? route, Route<dynamic>? previousRoute]) {
    final NavigatorState? state = navigator;

    if (state == null) return;
    
    _observer._record(
      NNavigationEvent._(
        type,
        _key,
        state,
        route,
        previousRoute,
        _observer._idFor(route),
        _observer._idFor(previousRoute),
      ),
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _emit(NNavigationEventType.push, route, previousRoute);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _emit(NNavigationEventType.pop, route, previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _emit(NNavigationEventType.remove, route, previousRoute);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _emit(NNavigationEventType.replace, newRoute, oldRoute);

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) =>
      _emit(NNavigationEventType.changeTop, topRoute, previousTopRoute);

  @override
  void didStartUserGesture(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _emit(NNavigationEventType.startUserGesture, route, previousRoute);

  @override
  void didStopUserGesture() => _emit(NNavigationEventType.stopUserGesture);
}
