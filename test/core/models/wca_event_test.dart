import 'package:cornercut/core/models/wca_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WcaEvent catalog', () {
    test('has 13 primary events and 3 extra events with unique WCA IDs', () {
      expect(WcaEvent.primaryEvents.length, 13);
      expect(WcaEvent.extraEvents.length, 3);
      final ids = WcaEvent.values.map((e) => e.id).toSet();
      expect(ids.length, WcaEvent.values.length);
    });

    test('fromId resolves known IDs and falls back to 3x3 for unknown values', () {
      expect(WcaEvent.fromId('minx'), WcaEvent.minx);
      expect(WcaEvent.fromId('333oh'), WcaEvent.threeOh);
      expect(WcaEvent.fromId('sq1'), WcaEvent.sq1);
      expect(WcaEvent.fromId('unknown'), WcaEvent.three33);
      expect(WcaEvent.fromId(null), WcaEvent.three33);
    });

    test('assigns Mo3 rank format to big cubes (6x6, 7x7), BLD, and FMC', () {
      expect(WcaEvent.six66.rankFormat, WcaRankFormat.mo3);
      expect(WcaEvent.seven77.rankFormat, WcaRankFormat.mo3);
      expect(WcaEvent.threeBf.rankFormat, WcaRankFormat.mo3);
      expect(WcaEvent.fourBf.rankFormat, WcaRankFormat.mo3);
      expect(WcaEvent.fiveBf.rankFormat, WcaRankFormat.mo3);
      expect(WcaEvent.threeFm.rankFormat, WcaRankFormat.mo3);
      expect(WcaEvent.three33.rankFormat, WcaRankFormat.ao5);
      expect(WcaEvent.four44.rankFormat, WcaRankFormat.ao5);
      expect(WcaEvent.minx.rankFormat, WcaRankFormat.ao5);
    });

    test('formats Megaminx scrambles into crisp WCA lines split after U/U\'', () {
      const sample = "R++ D-- R-- D++ R++ D-- R++ D++ R-- D-- U' "
          'R-- D++ R++ D-- R-- D-- R++ D++ R++ D-- U';
      final lines = formatScrambleForEvent(WcaEvent.minx, sample).split('\n');
      expect(lines.length, 2);
      expect(lines[0], "R++ D-- R-- D++ R++ D-- R++ D++ R-- D-- U'");
      expect(lines[1], 'R-- D++ R++ D-- R-- D-- R++ D++ R++ D-- U');
    });
  });
}
