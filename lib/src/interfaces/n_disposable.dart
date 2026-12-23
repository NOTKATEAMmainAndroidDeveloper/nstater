/// A service whose resources can be released by [NServices].
abstract interface class NDisposable {
  /// Releases resources owned by this object.
  void dispose();
}
