import 'package:chronospin/features/timer/domain/scramble_service.dart';
import 'package:flutter/services.dart';

/// Generates WCA 3x3 scrambles via Android's TNoodle-lib Kotlin [MethodChannel].
class PlatformScrambleService implements ScrambleService {
  static const String channelName = 'com.example.chronospin/scramble';
  static const String next3x3Method = 'next3x3';

  final MethodChannel _channel;

  PlatformScrambleService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(channelName);

  @override
  Future<String> next3x3() async {
    try {
      final scramble = await _channel.invokeMethod<String>(next3x3Method);
      if (scramble == null || scramble.trim().isEmpty) {
        throw const ScrambleException('Platform returned an empty scramble');
      }
      return scramble.trim();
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
}
