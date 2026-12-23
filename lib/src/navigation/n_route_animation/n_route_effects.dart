import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Visual effects driven by one route animation.
@immutable
class NRouteEffects {
  /// Creates effects with no opacity, scale, or position change by default.
  const NRouteEffects({
    this.opacity = (begin: 1, end: 1),
    this.scale = (begin: 1, end: 1),
    this.offset = (begin: Offset.zero, end: Offset.zero),
    this.overlayColor = (begin: const Color(0x00000000), end: const Color(0x00000000)),
    this.blurSigma = (begin: 0, end: 0),
  });

  /// Begin and end opacity.
  final ({double begin, double end}) opacity;

  /// Begin and end scale.
  final ({double begin, double end}) scale;

  /// Begin and end fractional offset.
  final ({Offset begin, Offset end}) offset;

  /// The initial and final colors painted over the route content.
  final ({Color begin, Color end}) overlayColor;

  /// The initial and final Gaussian blur sigma.
  final ({double begin, double end}) blurSigma;
}
