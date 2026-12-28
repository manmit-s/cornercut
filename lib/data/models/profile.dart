/// Domain model for the local user profile.
class Profile {
  final String id;
  final String displayName;
  final String username;
  final String? avatarPath;
  final String? bannerPath;

  const Profile({
    required this.id,
    this.displayName = 'Cuber',
    this.username = 'cuber',
    this.avatarPath,
    this.bannerPath,
  });

  /// Returns the normalized `@handle` for display.
  String get handle {
    final cleaned = username.trim().replaceFirst(RegExp(r'^@+'), '');
    return '@${cleaned.isEmpty ? 'cuber' : cleaned}';
  }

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
    String? username,
    String? avatarPath,
    bool clearAvatarPath = false,
    String? bannerPath,
    bool clearBannerPath = false,
  }) {
    return Profile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
      bannerPath: clearBannerPath ? null : (bannerPath ?? this.bannerPath),
    );
  }
}
