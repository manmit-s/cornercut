import 'package:cornercut/core/models/wca_event.dart';
import 'package:cornercut/features/timer/domain/scramble_service.dart';
import 'package:flutter/services.dart';

/// Generates official WCA scrambles and SVG diagrams via Android's TNoodle-lib
/// Kotlin [MethodChannel] across every supported [WcaEvent].
class PlatformScrambleService extends MultiEventScrambleService {
  static const String channelName = 'com.manmit.cornercut/scramble';
  static const String next3x3Method = 'next3x3';
  static const String nextScrambleMethod = 'nextScramble';
  static const String drawScrambleMethod = 'validateAndDrawScramble';

  final MethodChannel _channel;

  PlatformScrambleService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  @override
  Future<String> next3x3() async {
    final payload = await nextForEvent(WcaEvent.three33);
    return payload.scramble;
  }

  @override
  Future<ScramblePayload> nextForEvent(WcaEvent event) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        nextScrambleMethod,
        <String, dynamic>{'event': event.tnoodleKey},
      );
      final scramble = result?['scramble'] as String?;
      final svg = result?['svg'] as String?;
      if (scramble == null || scramble.trim().isEmpty) {
        throw const ScrambleException('Platform returned an empty scramble');
      }
      return ScramblePayload(scramble: scramble.trim(), svg: svg);
    } on PlatformException catch (error) {
      throw ScrambleException(
        error.message ?? 'Native scramble generation failed',
      );
    } on MissingPluginException catch (error) {
      throw ScrambleException(
        error.message ?? 'Scramble platform channel is unavailable',
      );
    }
  }

  @override
  Future<String?> validateAndDraw(WcaEvent event, String scramble) async {
    try {
      return await _channel.invokeMethod<String>(
        drawScrambleMethod,
        <String, dynamic>{
          'event': event.tnoodleKey,
          'scramble': scramble.trim(),
        },
      );
    } on PlatformException catch (error) {
      throw ScrambleException(
        error.message ?? 'Invalid scramble for ${event.label}',
      );
    } on MissingPluginException {
      return null;
    }
  }
}
