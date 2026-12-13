import 'package:flutter/widgets.dart';

enum _NRouteAnimationType { composed, custom }

/// Describes a preset or custom transition for an NStater route.
@immutable
class NRouteAnimation {
  const NRouteAnimation._({
    required _NRouteAnimationType type,
    required this.duration,
    required this.reverseDuration,
    required this.curve,
    required this.reverseCurve,
    required this.opacityBegin,
    required this.opacityEnd,
    required this.scaleBegin,
    required this.scaleEnd,
    required this.offsetBegin,
    required this.offsetEnd,
  }) : _type = type,
       transitionsBuilder = null;

  /// Creates a configurable route transition.
  ///
  /// Fade, scale, and slide values are composed together. Supply
  /// [transitionsBuilder] to replace that composition completely.
  const NRouteAnimation.custom({
    this.duration = const Duration(milliseconds: 300),
    this.reverseDuration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    this.reverseCurve = Curves.easeInOut,
    this.opacityBegin = 0,
    this.opacityEnd = 1,
    this.scaleBegin = 1,
    this.scaleEnd = 1,
    this.offsetBegin = Offset.zero,
    this.offsetEnd = Offset.zero,
    this.transitionsBuilder,
  }) : _type = _NRouteAnimationType.custom;

  /// Changes the route without a transition.
  static const NRouteAnimation none = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration.zero,
    reverseDuration: Duration.zero,
    curve: Curves.linear,
    reverseCurve: Curves.linear,
    opacityBegin: 1,
    opacityEnd: 1,
    scaleBegin: 1,
    scaleEnd: 1,
    offsetBegin: Offset.zero,
    offsetEnd: Offset.zero,
  );

  /// Fades the new route in.
  static const NRouteAnimation fade = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration(milliseconds: 300),
    reverseDuration: Duration(milliseconds: 250),
    curve: Curves.easeOut,
    reverseCurve: Curves.easeIn,
    opacityBegin: 0,
    opacityEnd: 1,
    scaleBegin: 1,
    scaleEnd: 1,
    offsetBegin: Offset.zero,
    offsetEnd: Offset.zero,
  );

  /// Fades and gently scales the new route in.
  static const NRouteAnimation fadeScale = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration(milliseconds: 400),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    opacityBegin: 0,
    opacityEnd: 1,
    scaleBegin: 0.96,
    scaleEnd: 1,
    offsetBegin: Offset.zero,
    offsetEnd: Offset.zero,
  );

  /// Scales the new route up from its center.
  static const NRouteAnimation scale = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeIn,
    opacityBegin: 1,
    opacityEnd: 1,
    scaleBegin: 0.9,
    scaleEnd: 1,
    offsetBegin: Offset.zero,
    offsetEnd: Offset.zero,
  );

  /// Slides the new route in from the right edge.
  static const NRouteAnimation slideFromRight = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    opacityBegin: 1,
    opacityEnd: 1,
    scaleBegin: 1,
    scaleEnd: 1,
    offsetBegin: Offset(1, 0),
    offsetEnd: Offset.zero,
  );

  /// Slides the new route in from the left edge.
  static const NRouteAnimation slideFromLeft = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    opacityBegin: 1,
    opacityEnd: 1,
    scaleBegin: 1,
    scaleEnd: 1,
    offsetBegin: Offset(-1, 0),
    offsetEnd: Offset.zero,
  );

  /// Slides the new route in from the bottom edge.
  static const NRouteAnimation slideFromBottom = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    opacityBegin: 1,
    opacityEnd: 1,
    scaleBegin: 1,
    scaleEnd: 1,
    offsetBegin: Offset(0, 1),
    offsetEnd: Offset.zero,
  );

  /// Slides the new route in from the top edge.
  static const NRouteAnimation slideFromTop = NRouteAnimation._(
    type: _NRouteAnimationType.composed,
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    opacityBegin: 1,
    opacityEnd: 1,
    scaleBegin: 1,
    scaleEnd: 1,
    offsetBegin: Offset(0, -1),
    offsetEnd: Offset.zero,
  );

  final _NRouteAnimationType _type;

  /// Duration of the forward transition.
  final Duration duration;

  /// Duration of the reverse transition.
  final Duration reverseDuration;

  /// Curve of the forward transition.
  final Curve curve;

  /// Curve of the reverse transition.
  final Curve reverseCurve;

  /// Initial opacity of a composed custom transition.
  final double opacityBegin;

  /// Final opacity of a composed custom transition.
  final double opacityEnd;

  /// Initial scale of a composed custom transition.
  final double scaleBegin;

  /// Final scale of a composed custom transition.
  final double scaleEnd;

  /// Initial fractional offset of a composed custom transition.
  final Offset offsetBegin;

  /// Final fractional offset of a composed custom transition.
  final Offset offsetEnd;

  /// Optional transition builder that replaces the composed animation.
  final RouteTransitionsBuilder? transitionsBuilder;

  /// Builds the transition described by this configuration.
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_type == _NRouteAnimationType.custom && transitionsBuilder != null) {
      return transitionsBuilder!(context, animation, secondaryAnimation, child);
    }

    if (duration == Duration.zero) return child;

    final curvedAnimation = CurvedAnimation(parent: animation, curve: curve, reverseCurve: reverseCurve);
    Widget result = child;

    if (scaleBegin != scaleEnd) {
      result = ScaleTransition(
        scale: Tween<double>(begin: scaleBegin, end: scaleEnd).animate(curvedAnimation),
        child: result,
      );
    }

    if (offsetBegin != offsetEnd) {
      result = SlideTransition(
        position: Tween<Offset>(begin: offsetBegin, end: offsetEnd).animate(curvedAnimation),
        child: result,
      );
    }

    if (opacityBegin != opacityEnd) {
      result = FadeTransition(
        opacity: Tween<double>(begin: opacityBegin, end: opacityEnd).animate(curvedAnimation),
        child: result,
      );
    }

    return result;
  }
}
