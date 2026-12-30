/// Learning progress state for an algorithm case.
enum AlgProgressStatus {
  notStarted,
  learning,
  mastered,
}

/// Persisted progress for one algorithm case (for example, PLL "T").
class AlgProgress {
  final String caseId;
  final AlgProgressStatus status;
  final String? note;
  final String? selectedAlgId;
  final DateTime? updatedAt;

  const AlgProgress({
    required this.caseId,
    required this.status,
    this.note,
    this.selectedAlgId,
    this.updatedAt,
  });

  factory AlgProgress.empty(String caseId) {
    return AlgProgress(caseId: caseId, status: AlgProgressStatus.notStarted);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AlgProgress &&
            other.caseId == caseId &&
            other.status == status &&
            other.note == note &&
            other.selectedAlgId == selectedAlgId &&
            other.updatedAt == updatedAt;
  }

  @override
  int get hashCode =>
      Object.hash(caseId, status, note, selectedAlgId, updatedAt);
}

/// A user-created algorithm variant for a case.
class CustomAlg {
  final String id;
  final String caseId;
  final String algorithm;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CustomAlg({
    required this.id,
    required this.caseId,
    required this.algorithm,
    required this.createdAt,
    required this.updatedAt,
  });
}

/// Snapshot returned when soft-deleting a custom algorithm so Undo can restore
/// selection state as well as the row.
class DeletedCustomAlg {
  final String id;
  final String caseId;
  final bool wasSelected;

  const DeletedCustomAlg({
    required this.id,
    required this.caseId,
    required this.wasSelected,
  });
}
