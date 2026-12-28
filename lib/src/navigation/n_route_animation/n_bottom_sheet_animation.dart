import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/widgets.dart';

import 'n_route_animation.dart';
import 'n_route_effects.dart';

/// Builds the appearance of the page under a sheet from its animation progress.
typedef NBottomSheetBackgroundBuilder = Widget Function(
  BuildContext context,
  Animation<double> animation,
  Widget child,
);

/// Describes how a bottom sheet itself transitions.
class NBottomSheetAnimation {
  const NBottomSheetAnimation._preset(NRouteAnimation animation)
    : _preset = animation,
      _duration = null,
      _reverseDuration = null,
      _transitionsBuilder = null;

  /// Creates a transition from a builder and opening and closing durations.
  const NBottomSheetAnimation.custom({
    required RouteTransitionsBuilder transitionsBuilder,
    Duration duration = const Duration(milliseconds: 350),
    Duration reverseDuration = const Duration(milliseconds: 300),
  }) : _preset = null,
       _duration = duration,
       _reverseDuration = reverseDuration,
       _transitionsBuilder = transitionsBuilder;

  /// Shows and dismisses the sheet immediately.
  static const NBottomSheetAnimation none = NBottomSheetAnimation._preset(NRouteAnimation.none);
  /// Slides the sheet in from the bottom.
  static const NBottomSheetAnimation slideFromBottom = NBottomSheetAnimation._preset(NRouteAnimation.slideFromBottom);
  /// Fades the sheet in and out.
  static const NBottomSheetAnimation fade = NBottomSheetAnimation._preset(NRouteAnimation.fade);
  /// Fades and scales the sheet.
  static const NBottomSheetAnimation fadeScale = NBottomSheetAnimation._preset(NRouteAnimation.fadeScale);
  /// Moves the sheet linearly with a vertical drag.
  static const NBottomSheetAnimation dragFromBottom =
      NBottomSheetAnimation.custom(transitionsBuilder: _buildDragFromBottom);

  static Widget _buildDragFromBottom(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => SlideTransition(
    position: animation.drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
    child: child,
  );

  final NRouteAnimation? _preset;
  final Duration? _duration;
  final Duration? _reverseDuration;
  final RouteTransitionsBuilder? _transitionsBuilder;

  /// The opening duration.
  Duration get duration => _preset?.duration ?? _duration!;

  /// The closing duration.
  Duration get reverseDuration => _preset?.reverseDuration ?? _reverseDuration!;

  /// Applies the transition to the sheet content.
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => (_transitionsBuilder ?? _preset!.buildTransitions)(context, animation, secondaryAnimation, child);
}

/// Describes visual effects for the page underneath a bottom sheet.
class NBottomSheetBackground {
  /// Creates a background transition from effects or a custom builder.
  const NBottomSheetBackground.custom({
    this.effects = const NRouteEffects(),
    ({double begin, double end})? blurSigma,
    ({Color begin, Color end})? overlayColor,
    this.cornerRadius = (begin: 0, end: 0),
    this.curve = Curves.linear,
    this.reverseCurve = Curves.linear,
    this.transitionsBuilder,
  }) : _blurSigma = blurSigma,
       _overlayColor = overlayColor;

  /// Adds a translucent black overlay to the background.
  static const NBottomSheetBackground dim = NBottomSheetBackground.custom(
    overlayColor: (begin: Color(0x00000000), end: Color(0x3D000000)),
  );

  /// Blurs the background as the sheet opens.
  static const NBottomSheetBackground blur = NBottomSheetBackground.custom(blurSigma: (begin: 0, end: 8));

  /// Scales the background down as the sheet opens.
  static const NBottomSheetBackground scaleDown = NBottomSheetBackground.custom(
    effects: NRouteEffects(scale: (begin: 1, end: 0.94)),
  );

  /// Moves the background upward by two percent of its height.
  static const NBottomSheetBackground lift = NBottomSheetBackground.custom(
    effects: NRouteEffects(offset: (begin: Offset.zero, end: Offset(0, -0.02))),
  );

  /// Blurs and darkens the background.
  static const NBottomSheetBackground blurAndDim = NBottomSheetBackground.custom(
    blurSigma: (begin: 0, end: 8),
    overlayColor: (begin: Color(0x00000000), end: Color(0x3D000000)),
  );

  /// Scales, lifts, and rounds the background for an iOS-style presentation.
  static const NBottomSheetBackground ios = NBottomSheetBackground.custom(
    effects: NRouteEffects(
      scale: (begin: 1, end: 0.94),
      offset: (begin: Offset.zero, end: Offset(0, -0.02)),
    ),
    cornerRadius: (begin: 0, end: 24),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeOutCubic,
  );

  /// The background opacity, scale, offset, and other visual effects.
  final NRouteEffects effects;
  final ({double begin, double end})? _blurSigma;
  /// The initial and final blur sigma, with the explicit override applied.
  ({double begin, double end}) get blurSigma => _blurSigma ?? effects.blurSigma;
  final ({Color begin, Color end})? _overlayColor;
  /// The initial and final overlay color, with the explicit override applied.
  ({Color begin, Color end}) get overlayColor => _overlayColor ?? effects.overlayColor;
  /// The initial and final corner radius in logical pixels.
  final ({double begin, double end}) cornerRadius;
  /// The curve applied while the sheet opens.
  final Curve curve;
  /// The curve applied while the sheet closes.
  final Curve reverseCurve;
  /// An optional builder that replaces the configured background effects.
  final NBottomSheetBackgroundBuilder? transitionsBuilder;

  /// Applies the background effects at the current animation progress.
  Widget buildTransitions(BuildContext context, Animation<double> animation, Widget child) {
    final Widget Function(BuildContext, Animation<double>, Widget)? builder = transitionsBuilder;

    if (builder != null) return builder(context, animation, child);

    final Curve effectiveCurve = animation.status == AnimationStatus.reverse ? reverseCurve : curve;
    final double progress = effectiveCurve.transform(animation.value.clamp(0.0, 1.0));
    Widget result = child;

    if (blurSigma.begin != 0 || blurSigma.end != 0) {
      final double sigma = lerpDouble(blurSigma.begin, blurSigma.end, progress)!.clamp(0.0, double.infinity);
      result = ImageFiltered(
        enabled: sigma > 0,
        imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: result,
      );
    }

    if (overlayColor.begin.a != 0 || overlayColor.end.a != 0) {
      result = Stack(
        fit: StackFit.passthrough,
        children: [
          result,
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(color: Color.lerp(overlayColor.begin, overlayColor.end, progress)!),
            ),
          ),
        ],
      );
    }

    if (cornerRadius.begin != 0 || cornerRadius.end != 0) {
      final double radius = lerpDouble(cornerRadius.begin, cornerRadius.end, progress)!.clamp(0.0, double.infinity);
      result = ClipRRect(borderRadius: BorderRadius.circular(radius), child: result);
    }

    if (effects.scale.begin != 1 || effects.scale.end != 1) {
      result = Transform.scale(
        scale: lerpDouble(effects.scale.begin, effects.scale.end, progress)!,
        child: result,
      );
    }

    if (effects.offset.begin != Offset.zero || effects.offset.end != Offset.zero) {
      result = FractionalTranslation(
        translation: Offset.lerp(effects.offset.begin, effects.offset.end, progress)!,
        child: result,
      );
    }

    if (effects.opacity.begin != 1 || effects.opacity.end != 1) {
      result = Opacity(
        opacity: lerpDouble(effects.opacity.begin, effects.opacity.end, progress)!.clamp(0.0, 1.0),
        child: result,
      );
    }

    return result;
  }
}
