import 'dart:async';
import 'dart:collection';

/// Exception thrown when scramble generation fails.
class ScrambleException implements Exception {
  final String message;

  const ScrambleException(this.message);

  @override
  String toString() => 'ScrambleException: $message';
}

/// Generates WCA-compliant 3x3 scrambles (`SPEC.md` §8).
abstract class ScrambleService {
  Future<String> next3x3();
}

/// Deterministic scramble service for unit and widget tests.
class FakeScrambleService implements ScrambleService {
  final List<String> _scrambles;
  final bool shouldFail;
  final Duration delay;
  int _index = 0;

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
}

/// Wraps a [ScrambleService] to keep [queueSize] scrambles prefetched ahead.
///
/// Never substitutes random moves on failure: errors surface directly to the
/// caller so the UI can display a retry action.
class QueuedScrambleService implements ScrambleService {
  final ScrambleService _delegate;
  final int queueSize;
  final Queue<String> _queue = Queue<String>();

  Future<void>? _activeTask;
  int _pendingWaiters = 0;
  bool _isRefilling = false;
  bool _disposed = false;

  QueuedScrambleService(
    this._delegate, {
    this.queueSize = 3,
  }) : assert(queueSize >= 1);

  int get queuedCount => _queue.length;

  /// Prefills the scramble buffer up to [queueSize].
  Future<void> warmUp() async {
    if (_disposed) {
      return;
    }
    await _refillQueue();
  }

  @override
  Future<String> next3x3() {
    if (_disposed) {
      return Future<String>.error(
        const ScrambleException('Scramble service disposed'),
      );
    }

    _pendingWaiters++;
    final previous = _activeTask;
    final completer = Completer<String>();

    Future<void> run() async {
      try {
        final scramble = await _takeOrGenerate();
        completer.complete(scramble);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      } finally {
        _pendingWaiters--;
        if (_pendingWaiters == 0 && !_disposed) {
          unawaited(_refillQueue());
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

  Future<String> _takeOrGenerate() async {
    if (_queue.isNotEmpty) {
      return _queue.removeFirst();
    }
    return _generateValidated();
  }

  Future<void> _refillQueue() async {
    if (_disposed || _isRefilling || _pendingWaiters > 0) {
      return;
    }
    _isRefilling = true;
    try {
      while (!_disposed &&
          _pendingWaiters == 0 &&
          _queue.length < queueSize) {
        final scramble = await _generateValidated();
        if (_disposed) {
          break;
        }
        _queue.addLast(scramble);
      }
    } catch (_) {
      // Refill failures are silent; foreground next3x3() will surface errors if queue is empty.
    } finally {
      _isRefilling = false;
    }
  }

  Future<String> _generateValidated() async {
    try {
      final raw = await _delegate.next3x3();
      final trimmed = raw.trim();
      if (trimmed.isEmpty) {
        throw const ScrambleException('Generated scramble was empty');
      }
      return trimmed;
    } on ScrambleException {
      rethrow;
    } catch (error) {
      throw ScrambleException(error.toString());
    }
  }

  void dispose() {
    _disposed = true;
    _queue.clear();
  }
}
