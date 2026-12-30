import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Abstraction over haptic feedback and screen-reader announcements (`UI-FLOW.md` §5 & §7).
abstract class FeedbackService {
  Future<void> vibrateReady();
  Future<void> vibrateStart();
  Future<void> vibrateStop();
  Future<void> vibrateInspectionAlert();
  Future<void> announce(BuildContext context, String message);
}

/// Device implementation backed by [HapticFeedback] and [SemanticsService].
class DeviceFeedbackService implements FeedbackService {
  const DeviceFeedbackService();

  @override
  Future<void> vibrateReady() => HapticFeedback.mediumImpact();

  @override
  Future<void> vibrateStart() => HapticFeedback.lightImpact();

  @override
  Future<void> vibrateStop() => HapticFeedback.heavyImpact();

  @override
  Future<void> vibrateInspectionAlert() => HapticFeedback.vibrate();

  @override
  Future<void> announce(BuildContext context, String message) async {
    if (!context.mounted) {
      return;
    }
    final view = View.of(context);
    await SemanticsService.sendAnnouncement(
      view,
      message,
      Directionality.of(context),
    );
  }
}

/// Abstraction over screen wakelock (see `docs/archive/SPEC.md` §5).
abstract class WakelockService {
  Future<void> enable();
  Future<void> disable();
}

/// Device implementation backed by `wakelock_plus`.
class DeviceWakelockService implements WakelockService {
  const DeviceWakelockService();

  @override
  Future<void> enable() => WakelockPlus.enable();

  @override
  Future<void> disable() => WakelockPlus.disable();
}
