import 'package:cornercut/core/utils/stats_calculator.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/models/solve.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/features/home/home_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

/// Abstraction over local gallery picking for avatar and banner selection.
abstract class AvatarPickerService {
  Future<String?> pickImageFromGallery();
}

/// Device implementation backed by `image_picker`.
class DeviceAvatarPickerService implements AvatarPickerService {
  final ImagePicker _picker;

  DeviceAvatarPickerService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  @override
  Future<String?> pickImageFromGallery() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    return file?.path;
  }
}

final avatarPickerServiceProvider = Provider<AvatarPickerService>((ref) {
  return DeviceAvatarPickerService();
});

/// One local calendar day's group of solves.
class HistoryDayGroup {
  final DateTime localDay;
  final String label;
  final List<Solve> solves;

  const HistoryDayGroup({
    required this.localDay,
    required this.label,
    required this.solves,
  });
}

/// Groups newest-first [solvesNewestFirst] by local calendar day.
List<HistoryDayGroup> groupSolvesByLocalDay(
  List<Solve> solvesNewestFirst,
  DateTime now,
) {
  if (solvesNewestFirst.isEmpty) {
    return const [];
  }

  final localNow = now.toLocal();
  final today = DateTime(localNow.year, localNow.month, localNow.day);
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  final formatter = DateFormat('d MMM yyyy');

  final grouped = <DateTime, List<Solve>>{};
  final orderedDays = <DateTime>[];

  for (final solve in solvesNewestFirst) {
    final local = solve.createdAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    final list = grouped[day];
    if (list == null) {
      orderedDays.add(day);
      grouped[day] = [solve];
    } else {
      list.add(solve);
    }
  }

  return orderedDays.map((day) {
    final String label;
    if (day == today) {
      label = 'Today';
    } else if (day == yesterday) {
      label = 'Yesterday';
    } else {
      label = formatter.format(day);
    }
    return HistoryDayGroup(
      localDay: day,
      label: label,
      solves: grouped[day]!,
    );
  }).toList();
}

/// Derived snapshot rendered by [ProfileScreen].
class ProfileViewData {
  final Profile profile;
  final StatsSummary summary;
  final int streakDays;
  final int totalSolves;
  final List<HistoryDayGroup> historyGroups;
  final bool inspectionEnabled;

  const ProfileViewData({
    required this.profile,
    required this.summary,
    required this.streakDays,
    required this.totalSolves,
    required this.historyGroups,
    required this.inspectionEnabled,
  });
}

final profileViewDataProvider = Provider<ProfileViewData>((ref) {
  final solvesNewestFirst =
      ref.watch(activeSolvesStreamProvider).value ?? const <Solve>[];
  final allSolvesNewestFirst =
      ref.watch(allActiveSolvesStreamProvider).value ?? const <Solve>[];
  final profile = ref.watch(profileStreamProvider).value ??
      const Profile(id: 'default', displayName: 'Cuber', username: 'cuber');
  final inspectionEnabled =
      ref.watch(settingsStreamProvider).value?.inspectionEnabled ?? true;
  final now = ref.watch(homeNowProvider)();

  final chronological = solvesNewestFirst.reversed.toList();
  final summary = StatsCalculator.computeSummary(
    chronological.map((s) => s.toStatSolve()).toList(),
  );
  // Streak is unified across all WCA events (any solve keeps it alive).
  final streakDays = StatsCalculator.computeStreakDays(
    allSolvesNewestFirst.reversed.map((s) => s.toStreakSolve()).toList(),
    now: now,
  );
  final historyGroups = groupSolvesByLocalDay(solvesNewestFirst, now);

  return ProfileViewData(
    profile: profile,
    summary: summary,
    streakDays: streakDays,
    totalSolves: solvesNewestFirst.length,
    historyGroups: historyGroups,
    inspectionEnabled: inspectionEnabled,
  );
});
