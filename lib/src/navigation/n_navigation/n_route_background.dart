import 'package:flutter/widgets.dart';

import '../../n.dart';
import '../n_route_animation/n_route_animation.dart';
import 'n_bottom_sheet_route.dart';
import 'n_navigation.dart';

/// Enables NStater bottom sheet background effects for the enclosing route.
class NRouteBackground extends StatelessWidget {
  /// Wraps a page in the bottom sheet background effects.
  const NRouteBackground({
    required this.child,
    this.navigation,
    this.animation = NRouteAnimation.none,
    super.key,
  });

  /// The page to display below the sheet.
  final Widget child;

  /// The navigation facade, defaulting to [N.navigation].
  final NNavigation? navigation;

  /// Provides the fallback snapshot mode when the sheet has no override.
  final NRouteAnimation animation;

  @override
  Widget build(BuildContext context) {
    final ModalRoute<Object?>? route = ModalRoute.of(context);

    if (route == null) return child;

    final NNavigationObserver observer = (navigation ?? N.navigation).observer;

    return animation.buildBottomSheetSnapshot(
      events: observer.events.where(
        (NNavigationEvent event) =>
            identical(event.previousRoute, route) ||
            (event.type == NNavigationEventType.replace && identical(event.route, route)),
      ),
      sheet: () {
        final PopupRoute<dynamic>? sheet = observer.bottomSheetFor(route);

        if (sheet is! NBottomSheetRoute) return null;

        return (
          animation: sheet.animation,
          backgroundBuilder: sheet.bgAnimation?.buildTransitions,
          snapshotMode: sheet.snapshotMode,
        );
      },
      child: child,
    );
  }
}
