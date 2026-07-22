import 'services/n_services.dart';

/// Entry point for global NStater services.
abstract final class N {
  /// The default application-wide service registry.
  static final NServices services = NServices();
}
