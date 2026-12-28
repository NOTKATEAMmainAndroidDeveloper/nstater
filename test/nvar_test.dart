import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nstater/nstater.dart';

void main() {
  group('NVar', () {
    test('initializes with correct value', () {
      final NVar<int> nVar = NVar<int>(42);
      expect(nVar.value, 42);
    });

    test('notifies listeners when value changes', () {
      final NVar<int> nVar = NVar<int>(0);
      int callCount = 0;
      int? receivedValue;

      nVar.addListener((int newValue) {
        callCount++;
        receivedValue = newValue;
      });

      nVar.value = 42;

      expect(callCount, 1);
      expect(receivedValue, 42);
    });

    test('does not notify listeners when value is the same', () {
      final NVar<int> nVar = NVar<int>(42);
      int callCount = 0;

      nVar.addListener((int newValue) => callCount++);
      nVar.value = 42;

      expect(callCount, 0);
    });

    test('notifies multiple listeners', () {
      final NVar<int> nVar = NVar<int>(0);
      int callCount1 = 0;
      int callCount2 = 0;

      nVar.addListener((int _) => callCount1++);
      nVar.addListener((int _) => callCount2++);

      nVar.value = 1;

      expect(callCount1, 1);
      expect(callCount2, 1);
    });

    test('does not add duplicate listeners', () {
      final NVar<int> nVar = NVar<int>(0);
      int callCount = 0;
      void listener(int _) => callCount++;

      nVar.addListener(listener);
      nVar.addListener(listener);

      nVar.value = 1;

      expect(callCount, 1);
    });

    test('removes listener correctly', () {
      final NVar<int> nVar = NVar<int>(0);
      int callCount = 0;
      void listener(int _) => callCount++;

      nVar.addListener(listener);
      nVar.removeListener(listener);
      nVar.value = 1;

      expect(callCount, 0);
    });

    test('custom isEqual prevents notification', () {
      final NVar<List<int>> nVar = NVar<List<int>>([
        1,
        2,
        3,
      ], isEqual: (List<int> a, List<int> b) => a.length == b.length);
      int callCount = 0;

      nVar.addListener((List<int> _) => callCount++);
      nVar.value = [4, 5, 6]; // Same length, should not notify

      expect(callCount, 0);
    });

    test('custom isEqual allows notification when condition fails', () {
      final NVar<List<int>> nVar = NVar<List<int>>([
        1,
        2,
        3,
      ], isEqual: (List<int> a, List<int> b) => a.length == b.length);
      int callCount = 0;

      nVar.addListener((List<int> _) => callCount++);
      nVar.value = [1, 2, 3, 4]; // Different length, should notify

      expect(callCount, 1);
    });

    test('dispose clears all listeners', () {
      final NVar<int> nVar = NVar<int>(0);
      int callCount = 0;

      nVar.addListener((int _) => callCount++);
      nVar.dispose();
      nVar.value = 1;

      expect(callCount, 0);
    });

    test('handles errors in listeners gracefully', () {
      final NVar<int> nVar = NVar<int>(0);
      int safeCallCount = 0;
      final List<FlutterErrorDetails> reportedErrors = <FlutterErrorDetails>[];
      final void Function(FlutterErrorDetails)? previousOnError = FlutterError.onError;
      FlutterError.onError = reportedErrors.add;

      try {
        nVar.addListener((int _) => throw Exception('Test error'));
        nVar.addListener((int _) => safeCallCount++);

        nVar.value = 1;
      } finally {
        FlutterError.onError = previousOnError;
      }

      // Second listener should still be called despite first one throwing
      expect(safeCallCount, 1);
      expect(reportedErrors, hasLength(1));
      expect(reportedErrors.single.library, 'nstater');
    });

    test('cannot be changed or subscribed after dispose', () {
      final NVar<int> nVar = NVar<int>(0)..dispose();
      int callCount = 0;

      nVar.addListener((int _) => callCount++);
      nVar.value = 1;

      expect(nVar.isDisposed, true);
      expect(nVar.value, 0);
      expect(callCount, 0);
    });

    test('skips a listener removed during notification', () {
      final NVar<int> nVar = NVar<int>(0);
      int removedListenerCalls = 0;
      void removedListener(int _) => removedListenerCalls++;

      nVar.addListener((int _) => nVar.removeListener(removedListener));
      nVar.addListener(removedListener);
      nVar.value = 1;

      expect(removedListenerCalls, 0);
    });

    test('stops notification when disposed by a listener', () {
      final NVar<int> nVar = NVar<int>(0);
      int laterListenerCalls = 0;

      nVar.addListener((int _) => nVar.dispose());
      nVar.addListener((int _) => laterListenerCalls++);
      nVar.value = 1;

      expect(laterListenerCalls, 0);
      expect(nVar.isDisposed, true);
    });
  });
}
