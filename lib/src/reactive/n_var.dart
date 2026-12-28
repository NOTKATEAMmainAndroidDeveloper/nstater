import 'package:flutter/foundation.dart';

import '../interfaces/n_disposable.dart';

/// [NVar] is reactive value with subscribe / unsubscribe
class NVar<T> implements NDisposable {
  /// Custom equality function used to notify listeners when result is false
  /// if null uses == operator
  /// other use result of [isEqual] function that give to compare [oldValue] and [newValue]
  ///
  /// Be cautious to use with NField because it has shouldRebuild method
  final bool Function(T oldValue, T newValue)? isEqual;

  final List<void Function(T newValue)> _listeners = [];
  T _value;
  bool _disposed = false;

  /// [NVar] is reactive value with subscribe / unsubscribe
  NVar(T initialValue, {this.isEqual}) : _value = initialValue;

  /// Get current value
  T get value => _value;

  /// Whether this reactive value has already been disposed.
  bool get isDisposed => _disposed;

  set value(T newValue) {
    if (_disposed) {
      _disposedWarning('Can\'t change the value of a disposed NVar');

      return;
    }

    if (isEqual?.call(_value, newValue) ?? (_value == newValue)) return;

    _value = newValue;
    final List<void Function(T)> snapshot = List<void Function(T newValue)>.from(_listeners);

    for (final void Function(T) listener in snapshot) {
      if (_disposed) break;

      if (!_listeners.contains(listener)) continue;

      try {
        listener(newValue);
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

  /// Add new [listener] to [NVar]
  void addListener(void Function(T newValue) listener) {
    if (_disposed) {
      _disposedWarning('Can\'t add a listener to a disposed NVar');

      return;
    }

    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  /// Remove [listener] from [NVar]
  void removeListener(void Function(T newValue) listener) => _listeners.remove(listener);

  /// Clear all listeners
  @override
  void dispose() {
    if (_disposed) return;

    _disposed = true;
    _listeners.clear();
  }

  void _disposedWarning(String message) => debugPrint('❌ $message (${runtimeType.toString()})');
}
