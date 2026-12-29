import 'package:cornercut/features/home/widgets/self_solving_cube.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('SelfSolvingCubeState', () {
    test('applying inverse scramble followed by solve moves restores exact solved stickers', () {
      final solved = buildCornerCutSolvedStickers();
      final scrambled = applyMoves(
        solved,
        invertMoves(kHeroCubeSolveMoves),
      );

      // Verify scrambled state actually differs visually from solved state.
      final differed = Iterable<int>.generate(solved.length).any(
        (i) =>
            scrambled[i].pos != solved[i].pos ||
            scrambled[i].normal != solved[i].normal,
      );
      expect(differed, isTrue);

      final restored = applyMoves(scrambled, kHeroCubeSolveMoves);
      expect(restored.length, solved.length);
      for (int i = 0; i < solved.length; i++) {
        expect(restored[i].pos, solved[i].pos, reason: 'Sticker $i pos');
        expect(restored[i].normal, solved[i].normal,
            reason: 'Sticker $i normal');
        expect(restored[i].color, solved[i].color, reason: 'Sticker $i color');
      }
    });

    test('quarter turn preserves orthogonality and unit normal length', () {
      const sample = CubeSticker3D(
        pos: IntVec3(1, 0, -1),
        normal: IntVec3(1, 0, 0),
        color: Color(0xFF00E5A0),
      );

      for (final axis in CubeAxis.values) {
        for (final dir in const [1, -1]) {
          final rotated = rotateStickerQuarterTurn(sample, axis, dir);
          final lenSq = rotated.normal.x * rotated.normal.x +
              rotated.normal.y * rotated.normal.y +
              rotated.normal.z * rotated.normal.z;
          expect(lenSq, 1);

          // 4 quarter turns around the same axis must be identity.
          var loop = sample;
          for (int k = 0; k < 4; k++) {
            loop = rotateStickerQuarterTurn(loop, axis, dir);
          }
          expect(loop.pos, sample.pos);
          expect(loop.normal, sample.normal);
        }
      }
    });
  });

  group('SelfSolvingCubeMark widget', () {
    testWidgets('renders statically under reduced motion without throwing', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SelfSolvingCubeMark(
                size: 80,
                progress: 0.35,
                reduceMotion: true,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(SelfSolvingCubeMark), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
    });
  });
}
