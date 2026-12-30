import 'dart:async';
import 'dart:collection';

import 'package:cornercut/core/models/wca_event.dart';

/// Exception thrown when scramble generation or validation fails.
class ScrambleException implements Exception {
  final String message;

  const ScrambleException(this.message);

  @override
  String toString() => 'ScrambleException: $message';
}

/// Generated scramble text paired with optional official WCA SVG XML.
class ScramblePayload {
  final String scramble;
  final String? svg;

  const ScramblePayload({
    required this.scramble,
    this.svg,
  });
}

/// Generates WCA-compliant 3x3 scrambles (see `docs/archive/SPEC.md` §8).
abstract class ScrambleService {
  Future<String> next3x3();
}

/// Extended scramble service supporting all official WCA events and SVG diagrams.
abstract class MultiEventScrambleService implements ScrambleService {
  Future<ScramblePayload> nextForEvent(WcaEvent event);

  /// Validates [scramble] for [event] and returns its SVG XML diagram, if supported.
  Future<String?> validateAndDraw(WcaEvent event, String scramble) async => null;
}

/// Deterministic multi-event scramble service for unit and widget tests.
class FakeScrambleService extends MultiEventScrambleService {
  final List<String> _scrambles;
  final bool shouldFail;
  final Duration delay;
  int _index = 0;

  static const Map<WcaEvent, List<String>> _eventSamples = {
    WcaEvent.two22: [
      "R U' F2 R2 U' R F R2 U'",
      "F R U2 R' F U2 F' R U",
    ],
    WcaEvent.four44: [
      "R2 F' U' L2 B2 R U2 Fw2 Rw' D' B R2 U2 Fw' D Rw2 U' B2 L Fw U2 R' B' D2 Rw F2 U L2 Bw' R U' D2 F2",
    ],
    WcaEvent.five55: [
      "Rw2 U Bw' F2 Lw D2 Rw' B2 Fw D Lw2 U2 Rw' F2 Bw' Dw L2 Rw U' Fw2 Dw' Bw2 Rw' U2 Lw' F2 Bw Rw Dw2 F' Uw L2 Rw' Bw2",
    ],
    WcaEvent.pyram: [
      "U L R' B L' R B' U' l r' b",
      "R B' U L' R' B U L r b'",
    ],
    WcaEvent.skewb: [
      "R L' B U' R' B L' U",
      "U R' B' L R U' B L'",
    ],
    WcaEvent.minx: [
      "R++ D-- R-- D++ R++ D-- R++ D++ R-- D-- U' "
          "R-- D++ R++ D-- R-- D-- R++ D++ R++ D-- U "
          "R++ D++ R-- D-- R++ D++ R-- D++ R++ D++ U' "
          "R-- D-- R++ D++ R-- D++ R++ D-- R-- D++ U "
          "R++ D-- R++ D-- R-- D++ R++ D-- R++ D-- U' "
          "R-- D++ R-- D++ R++ D-- R-- D++ R-- D++ U "
          "R++ D++ R-- D++ R++ D-- R++ D++ R-- D-- U'",
    ],
    WcaEvent.sq1: [
      "(1,0)/ (0,3)/ (3,0)/ (-1,-1)/ (1,-2)/ (-3,0)/ (-3,-3)/ (3,0)/ (4,0)/ (0,-2)/ (0,-4)/ (2,0)",
    ],
    WcaEvent.clock: [
      "UR2+ DR1- DL4+ UL3- U5+ R2- D1+ L3- ALL4+ y2 U1- R3+ D2- L1+ ALL0+ UR UL",
    ],
    WcaEvent.six66: [
      "3Rw2 Fw2 U2 Bw' Lw2 R2 F' Uw2 3Fw' Dw Rw2 U2 B2 Lw' 3Uw2 Fw2 R' D2 Bw' Lw2 U Fw2 Rw' 3Rw2 D' B2 Lw U2 Rw2 Fw' Dw2",
    ],
    WcaEvent.seven77: [
      "3Rw2 3Fw2 U2 3Bw' 3Lw2 R2 F' 3Uw2 3Fw' Dw Rw2 U2 B2 3Lw' 3Uw2 Fw2 R' D2 Bw' 3Lw2 U Fw2 Rw' 3Rw2 D' B2 Lw U2 Rw2 Fw' Dw2",
    ],
  };

  FakeScrambleService({
    List<String>? scrambles,
    this.shouldFail = false,
    this.delay = Duration.zero,
  }) : _scrambles = scrambles ??
            const [
              "R U2 F' L D B2 R' U F2 D' L2 B U' R2 F D2 L' U2 B' R",
              "F R' U2 L B2 D' R U2 F' L2 D B' R2 U' L F2 D2 B R' U",
              "U2 L' F D2 R B' U' L2 F2 D R' B2 U L' F' D2 R2 B U' L",
            ];

  @override
  Future<String> next3x3() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (shouldFail) {
      throw const ScrambleException('Fake scramble generation failed');
    }
    final scramble = _scrambles[_index % _scrambles.length];
    _index++;
    return scramble;
  }

  @override
  Future<ScramblePayload> nextForEvent(WcaEvent event) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (shouldFail) {
      throw const ScrambleException('Fake scramble generation failed');
    }
    if (event.uses3x3Net) {
      final s = _scrambles[_index % _scrambles.length];
      _index++;
      return ScramblePayload(scramble: s);
    }
    final samples = _eventSamples[event] ?? _scrambles;
    final s = samples[_index % samples.length];
    _index++;
    return ScramblePayload(scramble: s);
  }
}

/// Keeps a small prefetched buffer of scrambles ready per [WcaEvent].
///
/// Never substitutes random moves on failure: errors surface directly to the
/// caller so the UI can display a retry action.
class QueuedScrambleService extends MultiEventScrambleService {
  final ScrambleService _delegate;
  final int queueSize;
  final Map<WcaEvent, Queue<ScramblePayload>> _queues = {};
  final Set<WcaEvent> _refilling = {};

  Future<void>? _activeTask;
  int _pendingWaiters = 0;
  bool _disposed = false;

  QueuedScrambleService(
    this._delegate, {
    this.queueSize = 3,
  }) : assert(queueSize >= 1);

  int get queuedCount => queuedCountFor(WcaEvent.three33);

  int queuedCountFor(WcaEvent event) => _queues[event]?.length ?? 0;

  /// Prefills the scramble buffer for [event] (defaulting to 3×3).
  Future<void> warmUp([WcaEvent event = WcaEvent.three33]) async {
    if (_disposed) {
      return;
    }
    await _refillQueue(event);
  }

  @override
  Future<String> next3x3() async {
    final payload = await nextForEvent(WcaEvent.three33);
    return payload.scramble;
  }

  @override
  Future<ScramblePayload> nextForEvent(WcaEvent event) {
    if (_disposed) {
      return Future<ScramblePayload>.error(
        const ScrambleException('Scramble service disposed'),
      );
    }

    _pendingWaiters++;
    final previous = _activeTask;
    final completer = Completer<ScramblePayload>();

    Future<void> run() async {
      try {
        final payload = await _takeOrGenerate(event);
        completer.complete(payload);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      } finally {
        _pendingWaiters--;
        if (_pendingWaiters == 0 && !_disposed) {
          unawaited(_refillQueue(event));
        }
      }
    }

    late final Future<void> currentTask;
    if (previous == null) {
      currentTask = run();
    } else {
      currentTask = previous.whenComplete(run);
    }

    _activeTask = currentTask.whenComplete(() {
      if (identical(_activeTask, currentTask)) {
        _activeTask = null;
      }
    });

    return completer.future;
  }

  @override
  Future<String?> validateAndDraw(WcaEvent event, String scramble) async {
    final delegate = _delegate;
    if (delegate is MultiEventScrambleService) {
      return delegate.validateAndDraw(event, scramble);
    }
    return null;
  }

  Future<ScramblePayload> _takeOrGenerate(WcaEvent event) async {
    final queue = _queues[event];
    if (queue != null && queue.isNotEmpty) {
      return queue.removeFirst();
    }
    return _generateValidated(event);
  }

  Future<void> _refillQueue(WcaEvent event) async {
    if (_disposed || _refilling.contains(event) || _pendingWaiters > 0) {
      return;
    }
    final target = event.queueSize < queueSize ? event.queueSize : queueSize;
    final queue = _queues.putIfAbsent(event, Queue<ScramblePayload>.new);
    _refilling.add(event);
    try {
      while (!_disposed && _pendingWaiters == 0 && queue.length < target) {
        final payload = await _generateValidated(event);
        if (_disposed) {
          break;
        }
        queue.addLast(payload);
      }
    } catch (_) {
      // Refill failures are silent; foreground nextForEvent() surfaces errors.
    } finally {
      _refilling.remove(event);
    }
  }

  Future<ScramblePayload> _generateValidated(WcaEvent event) async {
    try {
      final delegate = _delegate;
      final ScramblePayload payload;
      if (delegate is MultiEventScrambleService) {
        payload = await delegate.nextForEvent(event);
      } else {
        final raw = await delegate.next3x3();
        payload = ScramblePayload(scramble: raw);
      }
      final trimmed = payload.scramble.trim();
      if (trimmed.isEmpty) {
        throw const ScrambleException('Generated scramble was empty');
      }
      return ScramblePayload(scramble: trimmed, svg: payload.svg);
    } on ScrambleException {
      rethrow;
    } catch (error) {
      throw ScrambleException(error.toString());
    }
  }

  void dispose() {
    _disposed = true;
    _queues.clear();
  }
}
