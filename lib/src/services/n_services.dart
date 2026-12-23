import 'dart:async';

import 'package:flutter/foundation.dart';

import '../interfaces/n_disposable.dart';
import 'n_service_mixin.dart';

/// Describes a change in an [NServices] registry.
@immutable
class NServiceEvent {
  /// Creates a service registry event.
  const NServiceEvent({required this.type, this.serviceType, this.name});

  /// The kind of registry change.
  final NServiceEventType type;

  /// The affected service type, or null for a full registry reset.
  final Type? serviceType;

  /// The optional registration name.
  final String? name;
}

/// Kinds of changes emitted by [NServices.events].
enum NServiceEventType {
  /// A new service was registered.
  registered,

  /// An existing or pending registration was replaced.
  replaced,

  /// A service was removed.
  unregistered,

  /// The complete registry was reset.
  reset,
}

/// A synchronous and asynchronous service registry.
class NServices {
  final Map<_ServiceKey, _ServiceEntry> _entries = {};
  final Map<_ServiceKey, Future<Object>> _pending = {};
  final Map<_ServiceKey, Object> _operationTokens = {};
  final StreamController<NServiceEvent> _eventsController = StreamController<NServiceEvent>.broadcast(sync: true);

  /// Registry changes without exposing registered service instances.
  Stream<NServiceEvent> get events => _eventsController.stream;

  /// Registers [service] as a singleton.
  ///
  /// If the same type and [name] are already registered, the old instance is
  /// disposed before it is replaced. Await the result when either registration
  /// uses asynchronous disposal.
  Future<void> register<T extends Object>(T service, {String? name, FutureOr<void> Function(T service)? dispose}) {
    final _ServiceKey key = _ServiceKey(T, name);
    final Object token = Object();
    final bool replaced = _entries.containsKey(key) || _pending.containsKey(key);
    _operationTokens[key] = token;

    final Future<void> operation = _register(key, token, service, dispose, replaced);
    _trackPending(key, token, operation.then<Object>((void _) => service));

    return operation;
  }

  /// Creates and registers an asynchronous singleton.
  ///
  /// The current service remains available while [create] is running. After a
  /// successful creation, the old service is disposed and atomically replaced.
  Future<T> registerAsync<T extends Object>(
    Future<T> Function() create, {
    String? name,
    FutureOr<void> Function(T service)? dispose,
  }) {
    final _ServiceKey key = _ServiceKey(T, name);
    final Object token = Object();
    final bool replaced = _entries.containsKey(key) || _pending.containsKey(key);
    _operationTokens[key] = token;

    final Future<T> operation = _registerAsync(key, token, create, dispose, replaced);
    _trackPending(key, token, operation);

    return operation;
  }

  /// Returns a ready service of type [T].
  ///
  /// Throws a [StateError] when the service is missing or is still being
  /// initialized without an older ready registration.
  T get<T extends Object>({String? name}) {
    final _ServiceKey key = _ServiceKey(T, name);
    final _ServiceEntry? entry = _entries[key];

    if (entry != null) return entry.service as T;

    if (_pending.containsKey(key)) throw StateError('$key is still initializing. Use getAsync<$T>() instead.');

    throw StateError('$key is not registered.');
  }

  /// Waits for a pending registration and returns the resulting service.
  Future<T> getAsync<T extends Object>({String? name}) async {
    final _ServiceKey key = _ServiceKey(T, name);
    final Future<Object>? pending = _pending[key];

    if (pending != null) return await pending as T;

    return get<T>(name: name);
  }

  /// Returns a ready service, or null when no ready registration exists.
  T? tryGet<T extends Object>({String? name}) => _entries[_ServiceKey(T, name)]?.service as T?;

  /// Whether a ready or pending registration exists.
  bool isRegistered<T extends Object>({String? name}) {
    final _ServiceKey key = _ServiceKey(T, name);

    return _entries.containsKey(key) || _pending.containsKey(key);
  }

  /// Removes and disposes a service registration.
  ///
  /// Returns false when neither a ready nor pending registration existed.
  Future<bool> unregister<T extends Object>({String? name}) async {
    final _ServiceKey key = _ServiceKey(T, name);
    final bool hadPending = _pending.remove(key) != null;
    _operationTokens.remove(key);
    final _ServiceEntry? entry = _entries.remove(key);

    if (entry == null && !hadPending) return false;

    if (entry != null) await _disposeEntry(entry, key);

    _emit(NServiceEventType.unregistered, key);

    return true;
  }

  /// Removes and disposes every service registration.
  Future<void> reset() async {
    _operationTokens.clear();
    _pending.clear();
    final Map<_ServiceKey, _ServiceEntry> entries = Map<_ServiceKey, _ServiceEntry>.from(_entries);
    _entries.clear();

    for (final MapEntry<_ServiceKey, _ServiceEntry> entry in entries.entries) {
      await _disposeEntry(entry.value, entry.key);
    }

    _eventsController.add(const NServiceEvent(type: NServiceEventType.reset));
  }

  Future<void> _register<T extends Object>(
    _ServiceKey key,
    Object token,
    T service,
    FutureOr<void> Function(T service)? dispose,
    bool replaced,
  ) async {
    final _ServiceEntry? oldEntry = _entries.remove(key);

    if (oldEntry != null) await _disposeEntry(oldEntry, key);

    if (_operationTokens[key] != token) {
      await _disposeEntry(_entryFor(service, dispose), key);

      return;
    }

    _markGlobal(service);
    _entries[key] = _entryFor(service, dispose);
    _emit(replaced ? NServiceEventType.replaced : NServiceEventType.registered, key);
  }

  Future<T> _registerAsync<T extends Object>(
    _ServiceKey key,
    Object token,
    Future<T> Function() create,
    FutureOr<void> Function(T service)? dispose,
    bool replaced,
  ) async {
    final T service = await create();

    if (_operationTokens[key] != token) {
      await _disposeEntry(_entryFor(service, dispose), key);
      throw StateError('$key registration was superseded.');
    }

    final _ServiceEntry? oldEntry = _entries.remove(key);

    if (oldEntry != null) await _disposeEntry(oldEntry, key);

    if (_operationTokens[key] != token) {
      await _disposeEntry(_entryFor(service, dispose), key);
      throw StateError('$key registration was superseded.');
    }

    _markGlobal(service);
    _entries[key] = _entryFor(service, dispose);
    _emit(replaced ? NServiceEventType.replaced : NServiceEventType.registered, key);

    return service;
  }

  _ServiceEntry _entryFor<T extends Object>(T service, FutureOr<void> Function(T service)? dispose) {
    FutureOr<void> Function()? disposer;

    if (dispose != null) {
      disposer = () => dispose(service);
    } else if (service is NDisposable) {
      disposer = service.dispose;
    }

    return _ServiceEntry(service, disposer);
  }

  void _markGlobal(Object service) {
    if (service is NServiceMixin) service.isGlobal = true;
  }

  void _trackPending(_ServiceKey key, Object token, Future<Object> operation) {
    _pending[key] = operation;
    operation.then<void>(
      (Object _) => _finishOperation(key, token, operation),
      onError: (dynamic _, dynamic _) => _finishOperation(key, token, operation),
    );
  }

  void _finishOperation(_ServiceKey key, Object token, Future<Object> operation) {
    if (_pending[key] == operation) _pending.remove(key);

    if (_operationTokens[key] == token) _operationTokens.remove(key);
  }

  Future<void> _disposeEntry(_ServiceEntry entry, _ServiceKey key) async {
    try {
      await entry.dispose?.call();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'nstater',
          context: ErrorDescription('while disposing $key'),
        ),
      );
    }
  }

  void _emit(NServiceEventType type, _ServiceKey key) {
    if (type == NServiceEventType.replaced) debugPrint('NServices: $key was replaced');

    _eventsController.add(NServiceEvent(type: type, serviceType: key.type, name: key.name));
  }
}

class _ServiceEntry {
  const _ServiceEntry(this.service, this.dispose);

  final Object service;
  final FutureOr<void> Function()? dispose;
}

@immutable
class _ServiceKey {
  const _ServiceKey(this.type, this.name);

  final Type type;
  final String? name;

  @override
  bool operator ==(Object other) => other is _ServiceKey && other.type == type && other.name == name;

  @override
  int get hashCode => Object.hash(type, name);

  @override
  String toString() => name == null ? '$type' : '$type "$name"';
}
