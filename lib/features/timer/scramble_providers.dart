import 'dart:async';

import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/timer/data/platform_scramble_service.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Underlying scramble service (overridable in tests with [FakeScrambleService]).
final rawScrambleServiceProvider = Provider<ScrambleService>((ref) {
  return PlatformScrambleService();
});

/// Queued multi-event scramble service keeping prefetched scrambles per [WcaEvent].
final scrambleServiceProvider = Provider<QueuedScrambleService>((ref) {
  final raw = ref.watch(rawScrambleServiceProvider);
  final queued = QueuedScrambleService(raw, queueSize: 3);
  unawaited(queued.warmUp(WcaEvent.three33));
  ref.onDispose(queued.dispose);
  return queued;
});

/// Holds the official TNoodle SVG diagram XML matching the active scramble (if any).
class ActiveScrambleSvgNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setSvg(String? svg) => state = svg;
}

final activeScrambleSvgProvider =
    NotifierProvider<ActiveScrambleSvgNotifier, String?>(
  ActiveScrambleSvgNotifier.new,
);

/// Async controller holding the active scramble for [activeEventProvider],
/// guarding against stale responses when the user switches events rapidly.
class ScrambleController extends AsyncNotifier<String> {
  int _requestToken = 0;

  @override
  Future<String> build() async {
    final event = ref.watch(activeEventProvider);
    final token = ++_requestToken;
    final payload = await ref.watch(scrambleServiceProvider).nextForEvent(event);
    if (token == _requestToken && ref.mounted) {
      ref.read(activeScrambleSvgProvider.notifier).setSvg(payload.svg);
    }
    return payload.scramble;
  }

  /// Advances to the next queued scramble for the active event (or retries on error).
  Future<void> loadNext() async {
    final event = ref.read(activeEventProvider);
    final token = ++_requestToken;
    state = const AsyncLoading();
    ref.read(activeScrambleSvgProvider.notifier).setSvg(null);

    try {
      final payload =
          await ref.read(scrambleServiceProvider).nextForEvent(event);
      if (token != _requestToken || !ref.mounted) {
        return;
      }
      ref.read(activeScrambleSvgProvider.notifier).setSvg(payload.svg);
      state = AsyncData(payload.scramble);
    } catch (error, stackTrace) {
      if (token != _requestToken || !ref.mounted) {
        return;
      }
      state = AsyncError(error, stackTrace);
    }
  }

  /// Replaces the active scramble with a validated user-provided scramble and optional SVG.
  void setCustomScramble(String scramble, {String? svg}) {
    _requestToken++;
    ref.read(activeScrambleSvgProvider.notifier).setSvg(svg);
    state = AsyncData(scramble);
  }
}

final scrambleControllerProvider =
    AsyncNotifierProvider<ScrambleController, String>(
  ScrambleController.new,
  retry: (_, _) => null,
);
