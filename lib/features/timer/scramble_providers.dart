import 'dart:async';

import 'package:chronospin/features/timer/data/platform_scramble_service.dart';
import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Underlying scramble service (overridable in tests with [FakeScrambleService]).
final rawScrambleServiceProvider = Provider<ScrambleService>((ref) {
  return PlatformScrambleService();
});

/// Queued scramble service that keeps up to 3 scrambles ready off the main thread.
final scrambleServiceProvider = Provider<QueuedScrambleService>((ref) {
  final raw = ref.watch(rawScrambleServiceProvider);
  final queued = QueuedScrambleService(raw, queueSize: 3);
  unawaited(queued.warmUp());
  ref.onDispose(queued.dispose);
  return queued;
});

/// Async controller holding the active 3x3 scramble with retry support on failure.
class ScrambleController extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    return ref.watch(scrambleServiceProvider).next3x3();
  }

  /// Advances to the next queued scramble (or retries after an error).
  Future<void> loadNext() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(scrambleServiceProvider).next3x3(),
    );
  }

  /// Replaces the active scramble with a validated user-provided scramble.
  void setCustomScramble(String scramble) {
    state = AsyncData(scramble);
  }
}

final scrambleControllerProvider =
    AsyncNotifierProvider<ScrambleController, String>(
  ScrambleController.new,
  retry: (_, _) => null,
);
