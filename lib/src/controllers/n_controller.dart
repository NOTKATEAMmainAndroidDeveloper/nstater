import 'package:flutter/foundation.dart';

import '../interfaces/n_disposable.dart';
import '../services/n_service_mixin.dart';

/// Base controller
abstract class NController<T extends NController<T>> with NServiceMixin implements NDisposable {
  final List<void Function()> _listeners = [];
  bool _disposed = false;

  /// Whether this controller has already been disposed.
  bool get isDisposed => _disposed;

  /// Subscribe to changes with [listener]
  void addListener(void Function() listener) {
    if (_disposed) {
      _disposedWarning('Can\'t add a listener to a disposed controller');

      return;
    }

    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  /// Unsubscribe from changes with [listener]
  void removeListener(void Function() listener) => _listeners.remove(listener);

  /// Update all listeners
  @protected
  void update() {
    if (_disposed) {
      _disposedWarning('Can\'t update disposed controller');

      return;
    }

    final List<void Function()> snapshot = List<void Function()>.from(_listeners);

    for (final void Function() listener in snapshot) {
      if (_disposed) break;

      if (!_listeners.contains(listener)) continue;

      try {
        listener();
      } catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'nstater',
            context: ErrorDescription('while notifying listeners of $runtimeType'),
          ),
        );
      }
    }
  }

  /// First start [mutate] and then update listeners
  void setAndUpdate(void Function() mutate) {
    if (_disposed) {
      _disposedWarning('Can\'t update disposed controller');

      return;
    }

    mutate();
    update();
  }

  /// Call on widget start render
  @mustCallSuper
  void onInit() {}

  /// Call when widget is ready
  @mustCallSuper
  void onReady() {}

  /// Call on widget dispose
  @override
  @mustCallSuper
  void dispose() {
    if (_disposed) {
      _disposedWarning('NController already disposed');

      return;
    }

    _disposed = true;
    _listeners.clear();
  }

  /// Call before widget mount, its called before [onInit]
  @mustCallSuper
  void beforeMount() {}

  /// Internal method to print warning when try to call disposed controller
  void _disposedWarning(String message) =>
      debugPrint('❌ Try to call disposed NController with type: ${runtimeType.toString()}\n$message');
}
