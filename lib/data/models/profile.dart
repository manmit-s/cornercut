/// Domain model for the local user profile (`SPEC.md` §7).
class Profile {
  final String id;
  final String displayName;
  final String? avatarPath;

  const Profile({
    required this.id,
    this.displayName = 'Cuber',
    this.avatarPath,
  });

  /// Returns the uppercase initial used as default avatar placeholder.
  String get initial {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      return 'C';
    }
    return trimmed[0].toUpperCase();
  }

  Profile copyWith({
    String? id,
    String? displayName,
    String? avatarPath,
    bool clearAvatarPath = false,
  }) {
    return Profile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
    );
  }
}
