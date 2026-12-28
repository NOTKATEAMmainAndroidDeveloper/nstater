import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

class TestService with NServiceMixin implements NDisposable {
  TestService(this.id);

  final int id;
  bool disposed = false;

  @override
  void dispose() {
    disposed = true;
  }
}

void main() {
  group('NServices', () {
    test('is exposed through N.services', () {
      expect(N.services, isA<NServices>());
    });

    test('registers and retrieves a service', () async {
      final NServices services = NServices();
      final TestService service = TestService(1);

      await services.register<TestService>(service);

      expect(services.get<TestService>(), same(service));
      expect(services.tryGet<TestService>(), same(service));
      expect(services.isRegistered<TestService>(), true);
      expect(service.isGlobal, true);
      expect(await services.getAsync<TestService>(), same(service));
    });

    test('reports missing services consistently', () async {
      final NServices services = NServices();

      expect(() => services.get<TestService>(), throwsStateError);
      await expectLater(services.getAsync<TestService>(), throwsStateError);
      expect(services.tryGet<TestService>(), null);
      expect(await services.unregister<TestService>(), false);
    });

    test('supports named registrations', () async {
      final NServices services = NServices();
      final TestService primary = TestService(1);
      final TestService secondary = TestService(2);

      await services.register<TestService>(primary);
      await services.register<TestService>(secondary, name: 'secondary');

      expect(services.get<TestService>(), same(primary));
      expect(services.get<TestService>(name: 'secondary'), same(secondary));
    });

    test('replaces and disposes an existing service', () async {
      final NServices services = NServices();
      final List<NServiceEvent> events = <NServiceEvent>[];
      final StreamSubscription<NServiceEvent> subscription = services.events.listen(events.add);
      final TestService first = TestService(1);
      final TestService second = TestService(2);

      await services.register<TestService>(first);
      await services.register<TestService>(second);

      expect(first.disposed, true);
      expect(second.disposed, false);
      expect(services.get<TestService>(), same(second));
      expect(events.map((NServiceEvent event) => event.type), [
        NServiceEventType.registered,
        NServiceEventType.replaced,
      ]);
      await subscription.cancel();
    });

    test('uses an explicit asynchronous disposer', () async {
      final NServices services = NServices();
      final List<int> disposedIds = <int>[];
      final TestService first = TestService(1);

      await services.register<TestService>(
        first,
        dispose: (TestService service) async {
          await Future<void>.delayed(Duration.zero);
          disposedIds.add(service.id);
        },
      );
      await services.register<TestService>(TestService(2));

      expect(disposedIds, [1]);
      expect(first.disposed, false);
    });

    test('registerAsync can be awaited through getAsync', () async {
      final NServices services = NServices();
      final Completer<TestService> completer = Completer<TestService>();

      final Future<TestService> registration = services.registerAsync<TestService>(() => completer.future);

      expect(services.isRegistered<TestService>(), true);
      expect(() => services.get<TestService>(), throwsStateError);
      final Future<TestService> lookup = services.getAsync<TestService>();

      final TestService service = TestService(1);
      completer.complete(service);

      expect(await registration, same(service));
      expect(await lookup, same(service));
      expect(services.get<TestService>(), same(service));
    });

    test('registerAsync keeps the old service until replacement is ready', () async {
      final NServices services = NServices();
      final TestService first = TestService(1);
      final TestService second = TestService(2);
      final Completer<TestService> completer = Completer<TestService>();
      await services.register<TestService>(first);

      final Future<TestService> registration = services.registerAsync<TestService>(() => completer.future);
      expect(services.get<TestService>(), same(first));

      completer.complete(second);
      expect(await registration, same(second));
      expect(first.disposed, true);
      expect(services.get<TestService>(), same(second));
    });

    test('failed async replacement keeps the old service', () async {
      final NServices services = NServices();
      final TestService first = TestService(1);
      await services.register<TestService>(first);

      final Future<TestService> registration = services.registerAsync<TestService>(
        () async => throw Exception('creation failed'),
      );

      await expectLater(registration, throwsException);
      expect(first.disposed, false);
      expect(services.get<TestService>(), same(first));
    });

    test('a newer registration supersedes pending async creation', () async {
      final NServices services = NServices();
      final Completer<TestService> completer = Completer<TestService>();
      final TestService pendingService = TestService(1);
      final TestService latestService = TestService(2);

      final Future<TestService> pendingRegistration = services.registerAsync<TestService>(() => completer.future);
      await services.register<TestService>(latestService);
      completer.complete(pendingService);

      await expectLater(pendingRegistration, throwsStateError);
      expect(pendingService.disposed, true);
      expect(services.get<TestService>(), same(latestService));
    });

    test('the latest registration wins during asynchronous disposal', () async {
      final NServices services = NServices();
      final Completer<void> allowDisposal = Completer<void>();
      final TestService first = TestService(1);
      final TestService superseded = TestService(2);
      final TestService latest = TestService(3);

      await services.register<TestService>(first, dispose: (TestService _) => allowDisposal.future);
      final Future<void> firstReplacement = services.register<TestService>(superseded);
      await services.register<TestService>(latest);
      allowDisposal.complete();
      await firstReplacement;

      expect(superseded.disposed, true);
      expect(services.get<TestService>(), same(latest));
    });

    test('async replacement cannot overwrite a newer registration while disposing', () async {
      final NServices services = NServices();
      final Completer<void> allowDisposal = Completer<void>();
      final TestService first = TestService(1);
      final TestService superseded = TestService(2);
      final TestService latest = TestService(3);

      await services.register<TestService>(first, dispose: (TestService _) => allowDisposal.future);
      final Future<TestService> asyncReplacement = services.registerAsync<TestService>(() async => superseded);
      await Future<void>.delayed(Duration.zero);
      await services.register<TestService>(latest);
      allowDisposal.complete();

      await expectLater(asyncReplacement, throwsStateError);
      expect(superseded.disposed, true);
      expect(services.get<TestService>(), same(latest));
    });

    test('disposal failures are reported and do not block replacement', () async {
      final NServices services = NServices();
      final List<FlutterErrorDetails> errors = <FlutterErrorDetails>[];
      final void Function(FlutterErrorDetails)? previousOnError = FlutterError.onError;
      FlutterError.onError = errors.add;

      try {
        await services.register<TestService>(
          TestService(1),
          dispose: (TestService _) => throw Exception('dispose failed'),
        );
        final TestService replacement = TestService(2);
        await services.register<TestService>(replacement);

        expect(services.get<TestService>(), same(replacement));
        expect(errors, hasLength(1));
        expect(errors.single.library, 'nstater');
      } finally {
        FlutterError.onError = previousOnError;
      }
    });

    test('unregister disposes the service and emits an event', () async {
      final NServices services = NServices();
      final List<NServiceEvent> events = <NServiceEvent>[];
      final StreamSubscription<NServiceEvent> subscription = services.events.listen(events.add);
      final TestService service = TestService(1);
      await services.register<TestService>(service, name: 'named');

      final bool removed = await services.unregister<TestService>(name: 'named');

      expect(removed, true);
      expect(service.disposed, true);
      expect(services.tryGet<TestService>(name: 'named'), null);
      expect(events.last.type, NServiceEventType.unregistered);
      expect(events.last.serviceType, TestService);
      expect(events.last.name, 'named');
      await subscription.cancel();
    });

    test('reset disposes all ready services', () async {
      final NServices services = NServices();
      final List<NServiceEvent> events = <NServiceEvent>[];
      final StreamSubscription<NServiceEvent> subscription = services.events.listen(events.add);
      final TestService first = TestService(1);
      final TestService second = TestService(2);
      await services.register<TestService>(first);
      await services.register<TestService>(second, name: 'second');

      await services.reset();

      expect(first.disposed, true);
      expect(second.disposed, true);
      expect(services.isRegistered<TestService>(), false);
      expect(events.last.type, NServiceEventType.reset);
      expect(events.last.serviceType, null);
      await subscription.cancel();
    });
  });
}
