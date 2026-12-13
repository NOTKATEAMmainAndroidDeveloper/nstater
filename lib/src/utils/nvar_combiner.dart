import '../nvar.dart';

/// Derives a reactive value from one or more [NVar] sources.
///
/// The result is recomputed whenever a source changes.
///
/// ```dart
/// final count = NVar(2);
/// final unitPrice = NVar(5);
/// final total = NVarCombiner<int>(
///   [count, unitPrice],
///   () => count.value * unitPrice.value,
/// );
/// count.value = 3;
/// assert(total.value == 15);
///
/// total.dispose();
/// count.dispose();
/// unitPrice.dispose();
/// ```
class NVarCombiner<R> extends NVar<R> {
  final List<NVar<dynamic>> _sources;
  final R Function() _combiner;

  /// Subscribes to [sources] and uses [combiner] to compute the current value.
  NVarCombiner(Iterable<NVar<dynamic>> sources, R Function() combiner, {bool Function(R oldValue, R newValue)? isEqual})
    : _sources = List<NVar<dynamic>>.unmodifiable(sources),
      _combiner = combiner,
      super(combiner(), isEqual: isEqual) {
    for (final source in _sources) {
      source.addListener(_onUpdate);
    }
  }

  void _onUpdate(_) {
    value = _combiner();
  }

  @override
  void dispose() {
    for (final source in _sources) {
      source.removeListener(_onUpdate);
    }
    super.dispose();
  }
}
