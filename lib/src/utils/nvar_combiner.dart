import '../nvar.dart';

/// Universal combiner for any count NVar
class NVarCombiner<R> extends NVar<R> {
  final List<NVar<dynamic>> _sources;
  final R Function() _combiner;

  /// Universal combiner for any count NVar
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
