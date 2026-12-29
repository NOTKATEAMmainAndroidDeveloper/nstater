import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/widgets.dart';

import '../../controllers/n_controller.dart';
import '../../widgets/n_state.dart';
import 'n_bottom_sheet_animation.dart';
import 'n_route_effects.dart';

/// Controls when the covered route is painted as a snapshot.
enum NRouteSnapshotMode {
  /// Always paint the live route.
  disabled,

  /// Capture separately for each direction of the transition.
  duringTransition,

  /// Reuse the opening snapshot until the reverse transition finishes.
  whileCovered,
}

/// Describes a preset or custom transition for an NStater route.
@immutable
class NRouteAnimation {
  const NRouteAnimation._({
    required this.duration,
    required this.reverseDuration,
    required this.curve,
    required this.reverseCurve,
    required this.primary,
  }) : maintainState = true,
       secondary = const NRouteEffects(),
       _secondarySnapshotMode = NRouteSnapshotMode.disabled,
       transitionsBuilder = null;

  /// Creates a configurable route transition.
  ///
  /// Fade, scale, and slide values are composed together. Supply
  /// [transitionsBuilder] to replace that composition completely.
  const NRouteAnimation.custom({
    this.maintainState = true,
    this.duration = const Duration(milliseconds: 300),
    this.reverseDuration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    this.reverseCurve = Curves.easeInOut,
    this.primary = const NRouteEffects(opacity: (begin: 0, end: 1)),
    this.secondary = const NRouteEffects(),
    NRouteSnapshotMode secondarySnapshotMode = NRouteSnapshotMode.disabled,
    this.transitionsBuilder,
  }) : _secondarySnapshotMode = secondarySnapshotMode;

  /// Changes the route without a transition.
  static const NRouteAnimation none = NRouteAnimation._(
    duration: Duration.zero,
    reverseDuration: Duration.zero,
    curve: Curves.linear,
    reverseCurve: Curves.linear,
    primary: NRouteEffects(),
  );

  /// Fades the new route in.
  static const NRouteAnimation fade = NRouteAnimation._(
    duration: Duration(milliseconds: 300),
    reverseDuration: Duration(milliseconds: 250),
    curve: Curves.easeOut,
    reverseCurve: Curves.easeIn,
    primary: NRouteEffects(opacity: (begin: 0, end: 1)),
  );

  /// Fades and gently scales the new route in.
  static const NRouteAnimation fadeScale = NRouteAnimation._(
    duration: Duration(milliseconds: 400),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    primary: NRouteEffects(opacity: (begin: 0, end: 1), scale: (begin: 0.96, end: 1)),
  );

  /// Scales the new route up from its center.
  static const NRouteAnimation scale = NRouteAnimation._(
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeIn,
    primary: NRouteEffects(scale: (begin: 0.9, end: 1)),
  );

  /// Slides the new route in from the right edge.
  static const NRouteAnimation slideFromRight = NRouteAnimation._(
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    primary: NRouteEffects(offset: (begin: Offset(1, 0), end: Offset.zero)),
  );

  /// Slides the new route in from the left edge.
  static const NRouteAnimation slideFromLeft = NRouteAnimation._(
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    primary: NRouteEffects(offset: (begin: Offset(-1, 0), end: Offset.zero)),
  );

  /// Slides the new route in from the bottom edge.
  static const NRouteAnimation slideFromBottom = NRouteAnimation._(
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    primary: NRouteEffects(offset: (begin: Offset(0, 1), end: Offset.zero)),
  );

  /// Slides the new route in from the top edge.
  static const NRouteAnimation slideFromTop = NRouteAnimation._(
    duration: Duration(milliseconds: 350),
    reverseDuration: Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
    primary: NRouteEffects(offset: (begin: Offset(0, -1), end: Offset.zero)),
  );

  /// Duration of the forward transition.
  final Duration duration;

  /// Whether Flutter keeps the route's widget tree mounted while fully covered.
  final bool maintainState;

  /// Duration of the reverse transition.
  final Duration reverseDuration;

  /// Curve of the forward transition.
  final Curve curve;

  /// Curve of the reverse transition.
  final Curve reverseCurve;

  /// Effects for this route's own entrance and exit.
  final NRouteEffects primary;

  /// Effects while another route covers this route.
  final NRouteEffects secondary;

  final NRouteSnapshotMode _secondarySnapshotMode;

  /// Optional transition builder that replaces the composed animation.
  final RouteTransitionsBuilder? transitionsBuilder;

  /// Builds the transition described by this configuration.
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (transitionsBuilder != null) return transitionsBuilder!(context, animation, secondaryAnimation, child);

    final Widget incoming = duration == Duration.zero ? child : _compose(animation, child, primary);

    final bool retainSnapshot =
        _secondarySnapshotMode == NRouteSnapshotMode.whileCovered &&
        secondaryAnimation.status != AnimationStatus.dismissed;

    final bool snapshot =
        retainSnapshot ||
        (_secondarySnapshotMode == NRouteSnapshotMode.duringTransition && secondaryAnimation.status.isAnimating);

    final Widget outgoing = snapshot
        ? NState<_SecondarySnapshotController>(
            create: _SecondarySnapshotController.new,
            builder: (_SecondarySnapshotController controller) => SnapshotWidget(
              controller: controller.snapshot,
              mode: SnapshotMode.permissive,
              autoresize: true,
              child: incoming,
            ),
          )
        : incoming;

    return _compose(secondaryAnimation, outgoing, secondary, retainWrappers: retainSnapshot);
  }

  /// Builds the background of an observed bottom sheet using the active snapshot mode.
  Widget buildBottomSheetSnapshot({
    required Stream<Object?> events,
    required ({
      Animation<double>? animation,
      NBottomSheetBackgroundBuilder? backgroundBuilder,
      NRouteSnapshotMode? snapshotMode,
    })?
    Function()
    sheet,
    required Widget child,
  }) {
    return NState<_SecondarySnapshotController>(
      create: _SecondarySnapshotController.new,
      builder: (_SecondarySnapshotController controller) => StreamBuilder<Object?>(
        stream: events,
        builder: (BuildContext _, AsyncSnapshot<Object?> _) {
          final ({
            Animation<double>? animation,
            NBottomSheetBackgroundBuilder? backgroundBuilder,
            NRouteSnapshotMode? snapshotMode,
          })?
          activeSheet = sheet();
          final Animation<double> sheetAnimation = activeSheet?.animation ?? kAlwaysDismissedAnimation;
          final NBottomSheetBackgroundBuilder? buildBackground = activeSheet?.backgroundBuilder;
          final NRouteSnapshotMode snapshotMode = activeSheet?.snapshotMode ?? _secondarySnapshotMode;

          return AnimatedBuilder(
            animation: sheetAnimation,
            child: child,
            builder: (BuildContext context, Widget? child) {
              final AnimationStatus status = sheetAnimation.status;
              controller.snapshot.allowSnapshotting = switch (snapshotMode) {
                NRouteSnapshotMode.disabled => false,
                NRouteSnapshotMode.duringTransition => status.isAnimating,
                NRouteSnapshotMode.whileCovered => status != AnimationStatus.dismissed,
              };
              final KeyedSubtree background = KeyedSubtree(
                key: controller.backgroundKey,
                child: SnapshotWidget(
                  controller: controller.snapshot,
                  mode: SnapshotMode.permissive,
                  autoresize: true,
                  child: child,
                ),
              );

              if (buildBackground == null || status == AnimationStatus.dismissed) return background;

              return buildBackground(context, sheetAnimation, background);
            },
          );
        },
      ),
    );
  }

  Widget _compose(Animation<double> animation, Widget child, NRouteEffects effects, {bool retainWrappers = false}) {
    final ({double begin, double end}) opacity = effects.opacity;
    final ({double begin, double end}) scale = effects.scale;
    final ({Offset begin, Offset end}) offset = effects.offset;
    final AnimationStatus status = animation.status;

    final bool atStart = status == AnimationStatus.dismissed;
    final bool atEnd = !retainWrappers && status == AnimationStatus.completed;

    final bool applyOpacity =
        opacity.begin != opacity.end && !(atStart && opacity.begin == 1) && !(atEnd && opacity.end == 1);

    final bool applyScale = scale.begin != scale.end && !(atStart && scale.begin == 1) && !(atEnd && scale.end == 1);

    final bool applyOffset =
        offset.begin != offset.end &&
        !(atStart && offset.begin == Offset.zero) &&
        !(atEnd && offset.end == Offset.zero);

    final ({Color begin, Color end}) overlayColor = effects.overlayColor;
    final ({double begin, double end}) blurSigma = effects.blurSigma;
    final bool applyOverlay = overlayColor.begin.a != 0 || overlayColor.end.a != 0;
    final bool applyBlur = blurSigma.begin != 0 || blurSigma.end != 0;

    if (!applyOpacity && !applyScale && !applyOffset && !applyOverlay && !applyBlur) return child;

    return NState<_TransitionCurveController>(
      create: _TransitionCurveController.new,
      builder: (_TransitionCurveController controller) {
        final CurvedAnimation curvedAnimation = controller.resolve(animation, curve, reverseCurve);
        Widget result = child;

        if (applyOverlay || applyBlur) {
          result = AnimatedBuilder(
            animation: curvedAnimation,
            child: result,
            builder: (BuildContext _, Widget? child) {
              Widget filtered = child!;

              if (applyBlur) {
                final double sigma = lerpDouble(
                  blurSigma.begin,
                  blurSigma.end,
                  curvedAnimation.value,
                )!.clamp(0.0, double.infinity);
                filtered = ImageFiltered(
                  enabled: sigma > 0,
                  imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp),
                  child: filtered,
                );
              }

              if (applyOverlay) {
                final Color color = Color.lerp(overlayColor.begin, overlayColor.end, curvedAnimation.value)!;
                filtered = Stack(
                  fit: StackFit.passthrough,
                  children: [
                    filtered,
                    Positioned.fill(
                      child: IgnorePointer(child: ColoredBox(color: color)),
                    ),
                  ],
                );
              }

              return filtered;
            },
          );
        }

        if (applyScale) {
          result = ScaleTransition(
            scale: Tween<double>(begin: scale.begin, end: scale.end).animate(curvedAnimation),
            child: result,
          );
        }

        if (applyOffset) {
          result = SlideTransition(
            position: Tween<Offset>(begin: offset.begin, end: offset.end).animate(curvedAnimation),
            child: result,
          );
        }

        if (applyOpacity) {
          result = FadeTransition(
            opacity: Tween<double>(begin: opacity.begin, end: opacity.end).animate(curvedAnimation),
            child: result,
          );
        }

        return result;
      },
    );
  }
}

class _TransitionCurveController extends NController<_TransitionCurveController> {
  CurvedAnimation? _animation;

  CurvedAnimation resolve(Animation<double> parent, Curve curve, Curve reverseCurve) {
    final CurvedAnimation? current = _animation;

    if (current != null && identical(current.parent, parent)) {
      current.curve = curve;
      current.reverseCurve = reverseCurve;

      return current;
    }

    current?.dispose();

    return _animation = CurvedAnimation(parent: parent, curve: curve, reverseCurve: reverseCurve);
  }

  @override
  void dispose() {
    _animation?.dispose();
    super.dispose();
  }
}

class _SecondarySnapshotController extends NController<_SecondarySnapshotController> {
  final GlobalKey<State<StatefulWidget>> backgroundKey = GlobalKey();
  final SnapshotController snapshot = SnapshotController(allowSnapshotting: true);

  @override
  void dispose() {
    snapshot.dispose();
    super.dispose();
  }
}
