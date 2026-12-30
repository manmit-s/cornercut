import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:cornercut/features/learn/learn_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PllProgressSummary', () {
    test('counts all 21 PLL cases as not started when no rows exist', () {
      final summary = PllProgressSummary.fromProgressMap(const {});
      expect(summary.total, 21);
      expect(summary.mastered, 0);
      expect(summary.learning, 0);
      expect(summary.notStarted, 21);
      expect(summary.fraction, 0);
    });

    test('counts statuses only for PLL cases and ignores future set IDs', () {
      final summary = PllProgressSummary.fromProgressMap(const {
        'T': AlgProgress(caseId: 'T', status: AlgProgressStatus.mastered),
        'H': AlgProgress(caseId: 'H', status: AlgProgressStatus.learning),
        'Aa': AlgProgress(caseId: 'Aa', status: AlgProgressStatus.notStarted),
        'oll_1': AlgProgress(
          caseId: 'oll_1',
          status: AlgProgressStatus.mastered,
        ),
      });
      expect(summary.total, 21);
      expect(summary.mastered, 1);
      expect(summary.learning, 1);
      expect(summary.notStarted, 19);
      expect(summary.fraction, closeTo(1 / 21, 0.0001));
    });
  });

  group('filterPllCases', () {
    test('filters by group and search query across labels and algorithms', () {
      final edges = filterPllCases(pllCases, group: PllGroup.edges);
      expect(edges.map((c) => c.id).toSet(), {'H', 'Ua', 'Ub', 'Z'});

      final gPerms = filterPllCases(
        pllCases,
        query: '  GA ',
      );
      expect(gPerms.map((c) => c.id).toList(), ['Ga']);

      final byAlgorithm = filterPllCases(pllCases, query: 'm2 u m2');
      expect(byAlgorithm.map((c) => c.id), contains('H'));

      final combined = filterPllCases(
        pllCases,
        group: PllGroup.edges,
        query: 'ua',
      );
      expect(combined.map((c) => c.id).toSet(), {'Ua'});

      expect(filterPllCases(pllCases, query: 'not-a-case'), isEmpty);
    });
  });

  group('resolveAlgForCase', () {
    final tCase = pllCaseById('T');

    test('uses the built-in algorithm when nothing is selected', () {
      final resolved = resolveAlgForCase(
        pllCase: tCase,
        progress: AlgProgress.empty('T'),
        customAlgs: const [],
      );
      expect(resolved.isCustom, isFalse);
      expect(resolved.custom, isNull);
      expect(resolved.algorithm, tCase.standardAlgorithm);
    });

    test('uses the selected active custom algorithm for the same case', () {
      final custom = CustomAlg(
        id: 'c1',
        caseId: 'T',
        algorithm: 'R U',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      final resolved = resolveAlgForCase(
        pllCase: tCase,
        progress: const AlgProgress(
          caseId: 'T',
          status: AlgProgressStatus.learning,
          selectedAlgId: 'c1',
        ),
        customAlgs: [custom],
      );
      expect(resolved.isCustom, isTrue);
      expect(resolved.custom?.id, 'c1');
      expect(resolved.algorithm, 'R U');
    });

    test('falls back to built-in when the selected custom is missing or belongs to another case', () {
      final otherCaseCustom = CustomAlg(
        id: 'h1',
        caseId: 'H',
        algorithm: 'M2',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      for (final id in ['missing', 'h1']) {
        final resolved = resolveAlgForCase(
          pllCase: tCase,
          progress: AlgProgress(
            caseId: 'T',
            status: AlgProgressStatus.learning,
            selectedAlgId: id,
          ),
          customAlgs: [otherCaseCustom],
        );
        expect(resolved.isCustom, isFalse, reason: id);
        expect(resolved.algorithm, tCase.standardAlgorithm, reason: id);
      }
    });
  });
}
