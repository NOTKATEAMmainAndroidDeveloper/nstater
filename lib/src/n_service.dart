/// Marks an object whose lifetime can be owned by a service registry.
mixin NServiceMixin {
  /// Whether this object has been registered as a global service.
  ///
  /// Once set by a service registry, this remains true for the lifetime of the
  /// object so consumers never take ownership of it accidentally.
  bool isGlobal = false;
}
