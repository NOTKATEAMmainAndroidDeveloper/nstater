import 'package:flutter/widgets.dart';

import 'navigation/n_navigation/n_navigation.dart';
import 'services/n_services.dart';

/// Entry point for global NStater services.
abstract final class N {
  static final GlobalKey _contextKey = GlobalKey(debugLabel: 'N.applicationContext');

  /// The default application-wide service registry.
  static final NServices services = NServices();

  /// The default application-wide navigation facade.
  static final NNavigation navigation = NNavigation();

  /// The application context below `MaterialApp` inherited widgets.
  ///
  /// Attach [contextBuilder] to `MaterialApp.builder` before reading this
  /// value. It is available while the application subtree is mounted.
  static BuildContext? get context => _contextKey.currentContext;

  /// Whether the application context is currently mounted.
  static bool get isContextReady => context != null;

  /// Connects [context] to the subtree created by `MaterialApp`.
  ///
  /// Use this callback as `MaterialApp.builder`. The captured context is below
  /// `Localizations`, `MediaQuery`, and other application-level inherited
  /// widgets, and is available during the first build of route contents.
  static Widget contextBuilder(BuildContext context, Widget? child) =>
      KeyedSubtree(key: _contextKey, child: child ?? const SizedBox.shrink());
}
