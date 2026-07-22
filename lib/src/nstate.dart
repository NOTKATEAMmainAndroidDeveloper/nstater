import 'package:flutter/material.dart';

import 'ncontroller.dart';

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

  @override
  void mount(Element? parent, Object? newSlot) {
    _controller.beforeMount();
    _controller.onInit();
    _controller.addListener(_listener);
    super.mount(parent, newSlot);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.onReady();
    });
  }

  @override
  Widget build() => _widget.builder(_controller);

  @override
  void unmount() {
    _controller.removeListener(_listener);
    if (!_controller.isGlobal) _controller.dispose();
    super.unmount();
  }

  /// listener for controller that update widget when update was call from controller
  void _listener() {
    if (mounted) markNeedsBuild();
  }
}
