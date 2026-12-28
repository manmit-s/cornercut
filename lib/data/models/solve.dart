import 'package:chronospin/core/utils/stats_calculator.dart';
import 'package:chronospin/core/utils/time_formatter.dart';

/// Domain model for a single speedcubing solve.
class Solve {
  final String id;
  final String event;
  final int rawMs;
  final SolvePenalty penalty;
  final String scramble;
  final String? comment;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const Solve({
    required this.id,
    this.event = '333',
    required this.rawMs,
    this.penalty = SolvePenalty.none,
    required this.scramble,
    this.comment,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  StatSolve toStatSolve() => StatSolve(rawMs: rawMs, penalty: penalty);

  StreakSolve toStreakSolve() => StreakSolve(
        createdAt: createdAt,
        isDeleted: isDeleted,
      );

  Solve copyWith({
    String? id,
    String? event,
    int? rawMs,
    SolvePenalty? penalty,
    String? scramble,
    String? comment,
    bool clearComment = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Solve(
      id: id ?? this.id,
      event: event ?? this.event,
      rawMs: rawMs ?? this.rawMs,
      penalty: penalty ?? this.penalty,
      scramble: scramble ?? this.scramble,
      comment: clearComment ? null : (comment ?? this.comment),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }
}
