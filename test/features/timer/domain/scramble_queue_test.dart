import 'dart:async';

import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _ControlledFakeScrambleService implements ScrambleService {
  int callCount = 0;
  bool shouldFail = false;
  final List<Completer<String>> pendingCompleters = [];
  final bool manualComplete;
  final String Function(int index)? builder;

  _ControlledFakeScrambleService({
    this.manualComplete = false,
    this.builder,
  });

  @override
  Future<String> next3x3() async {
    callCount++;
    final index = callCount;
    if (manualComplete) {
      final completer = Completer<String>();
      pendingCompleters.add(completer);
      return completer.future;
    }
    if (shouldFail) {
      throw const ScrambleException('Simulated scramble failure');
    }
    return builder?.call(index) ?? "R U F' D2 L' B $index";
  }
}

void main() {
  group('FakeScrambleService', () {
    test('cycles deterministic scrambles and throws when configured to fail', () async {
      final fake = FakeScrambleService(
        scrambles: ["R U R' U'", "F R U' R' F'"],
      );
      expect(await fake.next3x3(), "R U R' U'");
      expect(await fake.next3x3(), "F R U' R' F'");
      expect(await fake.next3x3(), "R U R' U'");

      final failing = FakeScrambleService(shouldFail: true);
      await expectLater(failing.next3x3(), throwsA(isA<ScrambleException>()));
    });
  });

  group('QueuedScrambleService', () {
    test('keeps scrambles queued ahead and serves subsequent calls from queue', () async {
      final delegate = _ControlledFakeScrambleService();
      final queued = QueuedScrambleService(delegate, queueSize: 3);

      await queued.warmUp();
      expect(queued.queuedCount, 3);
      expect(delegate.callCount, 3);

      // Returning a queued scramble immediately schedules top-up back to 3
      final s1 = await queued.next3x3();
      expect(s1, "R U F' D2 L' B 1");

      // Allow microtasks/async refill to settle
      await Future<void>.delayed(Duration.zero);
      expect(queued.queuedCount, 3);
      expect(delegate.callCount, 4);

      final s2 = await queued.next3x3();
      expect(s2, "R U F' D2 L' B 2");
      queued.dispose();
    });

    test('surfaces failure instead of falling back to random moves, and supports retry', () async {
      final delegate = _ControlledFakeScrambleService()..shouldFail = true;
      final queued = QueuedScrambleService(delegate, queueSize: 2);

      await expectLater(queued.next3x3(), throwsA(isA<ScrambleException>()));
      expect(queued.queuedCount, 0);

      // Recovery on retry once delegate succeeds
      delegate.shouldFail = false;
      final recovered = await queued.next3x3();
      expect(recovered, isNotEmpty);
      expect(recovered, contains('R U'));

      await Future<void>.delayed(Duration.zero);
      expect(queued.queuedCount, 2);
      queued.dispose();
    });

    test('rejects blank scramble strings as ScrambleException', () async {
      final delegate = _ControlledFakeScrambleService(builder: (_) => '   ');
      final queued = QueuedScrambleService(delegate, queueSize: 1);

      await expectLater(queued.next3x3(), throwsA(isA<ScrambleException>()));
      queued.dispose();
    });

    test('deduplicates concurrent next3x3 calls when queue is empty', () async {
      final delegate = _ControlledFakeScrambleService(manualComplete: true);
      final queued = QueuedScrambleService(delegate, queueSize: 2);

      final f1 = queued.next3x3();
      final f2 = queued.next3x3();
      expect(delegate.callCount, 1);

      delegate.pendingCompleters.first.complete("R U2 F' L D");
      // Second caller triggers next generation after first completes/refills
      await Future<void>.delayed(Duration.zero);
      while (delegate.pendingCompleters.length < 2) {
        await Future<void>.delayed(Duration.zero);
      }
      delegate.pendingCompleters[1].complete("B2 R' U F2 D'");

      expect(await f1, "R U2 F' L D");
      expect(await f2, "B2 R' U F2 D'");
      queued.dispose();
    });
  });
}
