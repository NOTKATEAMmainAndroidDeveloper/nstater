import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

/// Provides a console logger to controllers and services.
mixin NLoggerMixin {
  /// Returns a logger for this object.
  NLogger logger() => const NLogger();
}

/// Writes messages to Flutter's debug console.
class NLogger {
  /// Creates a console logger.
  const NLogger();

  static const String _escape = '\x1B[';
  static const String _divider = '---------------';

  /// Logs a critical error with the runtime type of [obj].
  Future<void> critical({required Object obj, String? error, StackTrace? trace}) => log(
    [
      'Critical error in ${obj.runtimeType}',
      _divider,
      if (error != null) ...['Error: $error', _divider],
      if (trace != null) ...['Stack trace:', trace.toString(), _divider],
    ].join('\n'),
    color: const Color(0xFFFF0000),
  );

  /// Logs [text] in green.
  Future<void> green({required String text}) => log(text, color: const Color(0xFF00FF00));

  /// Logs [text], optionally using an RGB foreground [color].
  ///
  /// The alpha channel is ignored. Color requires ANSI support in the console.
  Future<void> log(String text, {Color? color}) async {
    if (color == null) {
      debugPrint(text);

      return;
    }

    final int rgb = color.toARGB32();
    final String foreground = '38;2;${(rgb >> 16) & 0xFF};${(rgb >> 8) & 0xFF};${rgb & 0xFF}m';
    debugPrint('$_escape$foreground$text${_escape}0m');
  }
}
