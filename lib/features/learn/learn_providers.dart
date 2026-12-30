import 'package:cornercut/data/models/alg_progress.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/learn/domain/oll_cases.dart';
import 'package:cornercut/features/learn/domain/pll_cases.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Streams persisted progress rows keyed by case ID.
final algProgressMapProvider = StreamProvider<Map<String, AlgProgress>>((ref) {
  return ref.watch(algRepositoryProvider).watchProgressMap();
});

/// Streams all active (non-deleted) custom algorithms across every case.
final customAlgsProvider = StreamProvider<List<CustomAlg>>((ref) {
  return ref.watch(algRepositoryProvider).watchCustomAlgs();
});

/// Counts mastered/learning/not-started PLL cases for hub progress summaries.
class PllProgressSummary {
  final int total;
  final int mastered;
  final int learning;
  final int notStarted;

  const PllProgressSummary({
    required this.total,
    required this.mastered,
    required this.learning,
    required this.notStarted,
  });

  factory PllProgressSummary.forCaseIds(
    Iterable<String> caseIds,
    Map<String, AlgProgress> progressMap,
  ) {
    int total = 0;
    int mastered = 0;
    int learning = 0;
    int notStarted = 0;
    for (final id in caseIds) {
      total++;
      final status = progressMap[id]?.status ?? AlgProgressStatus.notStarted;
      switch (status) {
        case AlgProgressStatus.mastered:
          mastered++;
        case AlgProgressStatus.learning:
          learning++;
        case AlgProgressStatus.notStarted:
          notStarted++;
      }
    }
    return PllProgressSummary(
      total: total,
      mastered: mastered,
      learning: learning,
      notStarted: notStarted,
    );
  }

  factory PllProgressSummary.fromProgressMap(
    Map<String, AlgProgress> progressMap,
  ) {
    return PllProgressSummary.forCaseIds(
      pllCases.map((c) => c.id),
      progressMap,
    );
  }

  factory PllProgressSummary.fromOllProgressMap(
    Map<String, AlgProgress> progressMap,
  ) {
    return PllProgressSummary.forCaseIds(
      ollCases.map((c) => c.id),
      progressMap,
    );
  }

  /// Fraction of cases marked mastered (0..1).
  double get fraction => total == 0 ? 0 : mastered / total;
}

final pllProgressSummaryProvider = Provider<PllProgressSummary>((ref) {
  final progressMap =
      ref.watch(algProgressMapProvider).value ?? const <String, AlgProgress>{};
  return PllProgressSummary.fromProgressMap(progressMap);
});

final ollProgressSummaryProvider = Provider<PllProgressSummary>((ref) {
  final progressMap =
      ref.watch(algProgressMapProvider).value ?? const <String, AlgProgress>{};
  return PllProgressSummary.fromOllProgressMap(progressMap);
});

/// Short human-readable label for a PLL family filter chip.
String pllGroupLabel(PllGroup group) {
  return switch (group) {
    PllGroup.edges => 'Edges',
    PllGroup.corners => 'Corners',
    PllGroup.adjacent => 'Adjacent',
    PllGroup.diagonal => 'Diagonal',
    PllGroup.gPerms => 'G-Perms',
  };
}

/// Short human-readable label for an OLL shape filter chip.
String ollGroupLabel(OllGroup group) {
  return switch (group) {
    OllGroup.cross => 'Cross',
    OllGroup.dot => 'Dot',
    OllGroup.line => 'Line',
    OllGroup.cornersOriented => 'Edges',
    OllGroup.square => 'Square',
    OllGroup.tShape => 'T-Shape',
    OllGroup.cShape => 'C-Shape',
    OllGroup.wShape => 'W-Shape',
    OllGroup.pShape => 'P-Shape',
    OllGroup.fish => 'Fish',
    OllGroup.knight => 'Knight',
    OllGroup.lShape => 'L-Shape',
    OllGroup.lightning => 'Lightning',
    OllGroup.awkward => 'Awkward',
  };
}

/// Algorithm resolved for a case: its selected custom variant, or the built-in.
class ResolvedAlg {
  final String algorithm;
  final CustomAlg? custom;

  const ResolvedAlg({
    required this.algorithm,
    this.custom,
  });

  bool get isCustom => custom != null;
}

/// Resolves which algorithm is active for [pllCase].
///
/// Falls back to the immutable built-in algorithm when nothing is selected or
/// when the selected custom algorithm is missing or belongs to another case.
ResolvedAlg resolveAlgForCase({
  required PllCase pllCase,
  required AlgProgress progress,
  required List<CustomAlg> customAlgs,
}) {
  final selectedId = progress.selectedAlgId;
  if (selectedId != null) {
    for (final custom in customAlgs) {
      if (custom.id == selectedId && custom.caseId == pllCase.id) {
        return ResolvedAlg(algorithm: custom.algorithm, custom: custom);
      }
    }
  }
  return ResolvedAlg(algorithm: pllCase.standardAlgorithm);
}

/// Resolves which algorithm is active for [ollCase].
ResolvedAlg resolveOllAlgForCase({
  required OllCase ollCase,
  required AlgProgress progress,
  required List<CustomAlg> customAlgs,
}) {
  final selectedId = progress.selectedAlgId;
  if (selectedId != null) {
    for (final custom in customAlgs) {
      if (custom.id == selectedId && custom.caseId == ollCase.id) {
        return ResolvedAlg(algorithm: custom.algorithm, custom: custom);
      }
    }
  }
  return ResolvedAlg(algorithm: ollCase.standardAlgorithm);
}

/// Filters PLL cases by optional [group] and case-insensitive [query].
///
/// The query matches the case label or stored standard algorithm notation.
List<PllCase> filterPllCases(
  List<PllCase> cases, {
  PllGroup? group,
  String query = '',
}) {
  final normalizedQuery = query.trim().toLowerCase();
  return cases.where((pllCase) {
    if (group != null && pllCase.group != group) {
      return false;
    }
    if (normalizedQuery.isEmpty) {
      return true;
    }
    return pllCase.label.toLowerCase().contains(normalizedQuery) ||
        pllCase.standardAlgorithm.toLowerCase().contains(normalizedQuery);
  }).toList();
}

/// Filters OLL cases by optional [group] and case-insensitive [query].
List<OllCase> filterOllCases(
  List<OllCase> cases, {
  OllGroup? group,
  String query = '',
}) {
  final normalizedQuery = query.trim().toLowerCase();
  return cases.where((ollCase) {
    if (group != null && ollCase.group != group) {
      return false;
    }
    if (normalizedQuery.isEmpty) {
      return true;
    }
    return ollCase.label.toLowerCase().contains(normalizedQuery) ||
        ollCase.number.toString() == normalizedQuery ||
        ollCase.standardAlgorithm.toLowerCase().contains(normalizedQuery);
  }).toList();
}
