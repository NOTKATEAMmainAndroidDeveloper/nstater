import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'n_controller.dart';

/// Bridge used by `NState` to apply the surrounding `TickerMode`.
abstract interface class NControllerTickerProvider {
  /// Enables or mutes tickers created by this controller.
  void setTickerModeEnabled({required bool enabled});
}

/// Gives a controller a single ticker for `AnimationController(vsync: this)`.
mixin NSingleTickerProviderMixin<C extends NController<C>> on NController<C>
    implements TickerProvider, NControllerTickerProvider {
  Ticker? _ticker;
  bool _tickerModeEnabled = true;

  @override
  Ticker createTicker(TickerCallback onTick) {
    if (_ticker != null) {
      throw FlutterError.fromParts([
        ErrorSummary('$runtimeType created more than one ticker.'),
        ErrorDescription('NSingleTickerProviderMixin can provide only one ticker.'),
        ErrorHint('Use NTickerProviderMixin when the controller owns multiple AnimationControllers.'),
      ]);
    }

    final _NControllerTicker ticker = _NControllerTicker(
      onTick,
      debugLabel: kDebugMode ? 'created by $runtimeType' : null,
    );
    ticker
      ..muted = !_tickerModeEnabled
      ..whenDisposed = () => _ticker = null;
    _ticker = ticker;

    return ticker;
  }

  @override
  void setTickerModeEnabled({required bool enabled}) {
    _tickerModeEnabled = enabled;
    _ticker?.muted = !enabled;
  }

  @override
  @mustCallSuper
  void dispose() {
    _ticker?.dispose();
    _ticker = null;
    super.dispose();
  }
}

/// Gives a controller multiple tickers for `AnimationController(vsync: this)`.
mixin NTickerProviderMixin<C extends NController<C>> on NController<C>
    implements TickerProvider, NControllerTickerProvider {
  final Set<_NControllerTicker> _tickers = {};
  bool _tickerModeEnabled = true;

  @override
  Ticker createTicker(TickerCallback onTick) {
    late final _NControllerTicker ticker;
    ticker = _NControllerTicker(onTick, debugLabel: kDebugMode ? 'created by $runtimeType' : null)
      ..muted = !_tickerModeEnabled
      ..whenDisposed = () => _tickers.remove(ticker);
    _tickers.add(ticker);

    return ticker;
  }

  @override
  void setTickerModeEnabled({required bool enabled}) {
    _tickerModeEnabled = enabled;

    for (final _NControllerTicker ticker in _tickers) {
      ticker.muted = !enabled;
    }
  }

  @override
  @mustCallSuper
  void dispose() {
    for (final _NControllerTicker ticker in _tickers.toList(growable: false)) {
      ticker.dispose();
    }

    _tickers.clear();
    super.dispose();
  }
}

class _NControllerTicker extends Ticker {
  _NControllerTicker(super.onTick, {super.debugLabel});

  VoidCallback? whenDisposed;

  @override
  void dispose() {
    whenDisposed?.call();
    whenDisposed = null;
    super.dispose();
  }
}
