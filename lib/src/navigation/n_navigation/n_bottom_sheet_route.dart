import 'package:flutter/widgets.dart';

import '../n_route_animation/n_bottom_sheet_animation.dart';
import '../n_route_animation/n_route_animation.dart';

/// A modal bottom sheet with configurable transitions.
class NBottomSheetRoute<T> extends PopupRoute<T> {
  static const double _closeProgress = 0.5;
  static const double _dismissVelocity = 700;

  /// Creates a bottom sheet route with its opening and drag transitions.
  NBottomSheetRoute({
    required this.builder,
    required this.routeAnimation,
    required this.dragAnimation,
    required this.maxHeight,
    required this.barrierLabel,
    this.barrierColor = const Color(0x00000000),
    this.bgAnimation,
    this.snapshotMode,
    this.wrapBackground,
    super.settings,
  });

  /// Builds the sheet content.
  final WidgetBuilder builder;

  /// Animates programmatic opening and closing.
  final NBottomSheetAnimation routeAnimation;

  /// Animates dragging and the motion after release.
  final NBottomSheetAnimation dragAnimation;

  /// The maximum height as a fraction of the available height.
  final double maxHeight;

  /// Animates the page beneath the sheet.
  final NBottomSheetBackground? bgAnimation;

  /// Overrides the snapshot mode of the page beneath the sheet.
  final NRouteSnapshotMode? snapshotMode;

  /// Wraps this sheet when it can be covered by another sheet.
  final Widget Function(Widget child)? wrapBackground;

  final GlobalKey<State<StatefulWidget>> _sheetKey = GlobalKey();
  bool _dragging = false;
  bool _useDragAnimation = false;

  @override
  void install() {
    super.install();
    animation?.addStatusListener(_handleAnimationStatus);
  }

  @override
  void dispose() {
    animation?.removeStatusListener(_handleAnimationStatus);
    super.dispose();
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _dragging || !_useDragAnimation) return;

    _useDragAnimation = false;
    changedInternalState();
  }

  @override
  final String? barrierLabel;

  @override
  final Color barrierColor;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => routeAnimation.duration;

  @override
  Duration get reverseTransitionDuration => routeAnimation.reverseDuration;

  void _startDrag(DragStartDetails _) {
    final AnimationController? progress = controller;

    if (!isCurrent || progress == null || progress.status == AnimationStatus.reverse) return;

    _dragging = true;
    progress.stop();

    if (_useDragAnimation) return;

    _useDragAnimation = true;
    changedInternalState();
  }

  void _updateDrag(DragUpdateDetails details) {
    final AnimationController? progress = controller;
    final double? height = _sheetKey.currentContext?.size?.height;

    if (!_dragging || progress == null || height == null || height <= 0) return;

    progress.value -= (details.primaryDelta ?? details.delta.dy) / height;
  }

  void _finishDrag(double velocity, {bool cancelled = false}) {
    if (!_dragging) return;

    _dragging = false;
    final AnimationController? progress = controller;

    if (progress == null || progress.status == AnimationStatus.reverse) return;

    final bool dismiss = !cancelled && (velocity > _dismissVelocity || progress.value < _closeProgress);

    if (dismiss && isCurrent) {
      _dismiss();
    } else {
      progress.forward();
      _handleAnimationStatus(progress.status);
    }
  }

  void _dismiss() {
    if (isCurrent) navigator?.pop();
  }

  bool _onScrollableExtent(DraggableScrollableNotification notification) {
    if (notification.extent == notification.minExtent && notification.shouldCloseOnMinExtent) _dismiss();

    return false;
  }

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final Color surface = MediaQuery.platformBrightnessOf(context) == Brightness.dark
        ? const Color(0xFF1C1B1F)
        : const Color(0xFFFFFFFF);
    final Widget sheet = NotificationListener<DraggableScrollableNotification>(
      onNotification: _onScrollableExtent,
      child: Listener(
        onPointerCancel: (PointerCancelEvent _) => _finishDrag(0, cancelled: true),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: _startDrag,
          onVerticalDragUpdate: _updateDrag,
          onVerticalDragEnd: (DragEndDetails details) => _finishDrag(details.primaryVelocity ?? 0),
          child: ColoredBox(
            color: surface,
            child: Builder(builder: builder),
          ),
        ),
      ),
    );

    return wrapBackground?.call(sheet) ?? sheet;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MediaQuery.removePadding(
    context: context,
    removeTop: true,
    child: LayoutBuilder(
      builder: (BuildContext _, BoxConstraints constraints) => Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth,
            maxWidth: constraints.maxWidth,
            maxHeight: constraints.maxHeight * maxHeight,
          ),
          child: (_useDragAnimation ? dragAnimation : routeAnimation).buildTransitions(
            context,
            animation,
            secondaryAnimation,
            KeyedSubtree(key: _sheetKey, child: child),
          ),
        ),
      ),
    ),
  );
}
