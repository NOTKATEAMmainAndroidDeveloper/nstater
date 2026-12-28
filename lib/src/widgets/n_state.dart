import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../controllers/n_ticker_provider_mixin.dart';
import '../controllers/n_controller.dart';

/// NState — widget that creates a controller and manages its lifecycle
class NState<C extends NController<C>> extends StatelessWidget {
  /// Method for creating a controller
  ///
  /// This callback is read once when the element is mounted. Use a different
  /// [key] when a new controller instance is required. Controllers registered
  /// in a service registry are global and remain owned by that registry.
  final C Function() create;

  /// Widget builder that pass a [controller]
  final Widget Function(C controller) builder;

  /// NState — widget that creates a controller and manages its lifecycle
  const NState({required this.create, required this.builder, super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();

  @override
  StatelessElement createElement() => _NStateElement<C>(this);
}

class _NStateElement<C extends NController<C>> extends StatelessElement {
  _NStateElement(NState<C> super.widget);

  NState<C> get _widget => widget as NState<C>;

  late final C _controller = _widget.create();
  ValueListenable<TickerModeData>? _tickerModeNotifier;

  @override
  void mount(Element? parent, Object? newSlot) {
    _controller.beforeMount();
    _controller.onInit();
    _controller.addListener(_listener);
    super.mount(parent, newSlot);
    _bindTickerMode();

    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) _controller.onReady();
    });
  }

  @override
  Widget build() => _widget.builder(_controller);

  @override
  void unmount() {
    _tickerModeNotifier?.removeListener(_updateTickerMode);
    _controller.removeListener(_listener);

    if (!_controller.isGlobal) _controller.dispose();

    super.unmount();
  }

  /// listener for controller that update widget when update was call from controller
  void _listener() {
    if (mounted) markNeedsBuild();
  }

  void _bindTickerMode() {
    if (_controller is! NControllerTickerProvider) return;

    _tickerModeNotifier = TickerMode.getValuesNotifier(this)..addListener(_updateTickerMode);
    _updateTickerMode();
  }

  void _updateTickerMode() {
    (_controller as NControllerTickerProvider).setTickerModeEnabled(
      enabled: _tickerModeNotifier?.value.enabled ?? true,
    );
  }
}
