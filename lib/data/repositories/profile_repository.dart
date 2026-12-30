import 'dart:io';

import 'package:cornercut/data/database/app_database.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Maximum allowed size in bytes for a picked local avatar image (2 MB).
const int kMaxAvatarSizeBytes = 2 * 1024 * 1024;

/// Maximum allowed size in bytes for a picked local banner image (4 MB).
const int kMaxBannerSizeBytes = 4 * 1024 * 1024;

const Set<String> _reservedUsernames = {
  'admin',
  'administrator',
  'cornercut',
  'mod',
  'moderator',
  'official',
  'support',
  'system',
};

/// Validates a local `@handle` format without claiming global uniqueness.
///
/// Returns `null` when valid, or a short inline error message otherwise.
/// Blank input is treated as optional (`null`) unless [allowEmpty] is false.
String? validateUsernameFormat(String raw, {bool allowEmpty = true}) {
  final stripped = raw.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();
  if (stripped.isEmpty) {
    return allowEmpty ? null : 'Enter a handle (3–20 characters).';
  }
  if (stripped.length < 3 || stripped.length > 20) {
    return 'Handle must be 3–20 characters.';
  }
  if (!RegExp(r'^[a-z0-9._]+$').hasMatch(stripped)) {
    return 'Use only lowercase letters, numbers, dots, or underscores.';
  }
  if (stripped.startsWith('.') ||
      stripped.endsWith('.') ||
      stripped.contains('..')) {
    return 'Handle cannot start, end, or repeat dots.';
  }
  if (_reservedUsernames.contains(stripped)) {
    return 'That handle is reserved.';
  }
  return null;
}

/// Normalizes a raw username into a lowercase handle without leading `@` or spaces.
String normalizeUsername(String raw) {
  final cleaned = raw
      .trim()
      .replaceFirst(RegExp(r'^@+'), '')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9._]'), '');
  return cleaned.isEmpty ? 'cuber' : cleaned;
}

/// Repository for the local user profile.
class ProfileRepository {
  final AppDatabase _db;
  final Uuid _uuid;
  final Future<Directory> Function() _getAvatarDirectory;

  ProfileRepository(
    this._db, {
    Uuid? uuid,
    Future<Directory> Function()? getAvatarDirectory,
  })  : _uuid = uuid ?? const Uuid(),
        _getAvatarDirectory =
            getAvatarDirectory ?? getApplicationSupportDirectory;

  /// Watches the local profile, creating the default `"Cuber"` row on first access.
  Stream<Profile> watchProfile() async* {
    await _ensureProfileRow();
    yield* (_db.select(_db.profiles)..limit(1)).watchSingle().map(_fromRow);
  }

  /// Fetches the local profile, creating the default `"Cuber"` row if missing.
  Future<Profile> getProfile() async {
    final row = await _ensureProfileRow();
    return _fromRow(row);
  }

  /// Updates the profile's display name (falling back to `"Cuber"` when blank).
  Future<Profile> updateDisplayName(String displayName) async {
    final current = await _ensureProfileRow();
    final trimmed = displayName.trim();
    final resolved = trimmed.isEmpty ? 'Cuber' : trimmed;

    await (_db.update(_db.profiles)..where((t) => t.id.equals(current.id)))
        .write(ProfilesCompanion(displayName: Value(resolved)));

    return _fromRow(current).copyWith(displayName: resolved);
  }

  /// Updates both display name and username handle together.
  Future<Profile> updateProfileDetails({
    required String displayName,
    required String username,
  }) async {
    final current = await _ensureProfileRow();
    final trimmedName = displayName.trim();
    final resolvedName = trimmedName.isEmpty ? 'Cuber' : trimmedName;
    final resolvedUsername = normalizeUsername(username);

    await (_db.update(_db.profiles)..where((t) => t.id.equals(current.id)))
        .write(
      ProfilesCompanion(
        displayName: Value(resolvedName),
        username: Value(resolvedUsername),
      ),
    );

    return _fromRow(current).copyWith(
      displayName: resolvedName,
      username: resolvedUsername,
    );
  }

  /// Copies [sourceFilePath] into persistent app storage and updates `avatarPath`.
  ///
  /// Passing `null` clears the saved avatar. Returns an error message on failure,
  /// or `null` on success.
  Future<String?> updateAvatar(String? sourceFilePath) {
    return _updateImageField(
      sourceFilePath: sourceFilePath,
      prefix: 'avatar',
      maxBytes: kMaxAvatarSizeBytes,
      maxLabel: '2 MB',
      isBanner: false,
    );
  }

  /// Copies [sourceFilePath] into persistent app storage and updates `bannerPath`.
  ///
  /// Passing `null` clears the saved banner. Returns an error message on failure,
  /// or `null` on success.
  Future<String?> updateBanner(String? sourceFilePath) {
    return _updateImageField(
      sourceFilePath: sourceFilePath,
      prefix: 'banner',
      maxBytes: kMaxBannerSizeBytes,
      maxLabel: '4 MB',
      isBanner: true,
    );
  }

  Future<String?> _updateImageField({
    required String? sourceFilePath,
    required String prefix,
    required int maxBytes,
    required String maxLabel,
    required bool isBanner,
  }) async {
    final current = await _ensureProfileRow();
    final oldPath = isBanner ? current.bannerPath : current.avatarPath;

    if (sourceFilePath == null) {
      _deleteFileIfExists(oldPath);
      await (_db.update(_db.profiles)..where((t) => t.id.equals(current.id)))
          .write(
        isBanner
            ? const ProfilesCompanion(bannerPath: Value(null))
            : const ProfilesCompanion(avatarPath: Value(null)),
      );
      return null;
    }

    final sourceFile = File(sourceFilePath);
    if (!sourceFile.existsSync()) {
      return 'Selected image could not be found.';
    }

    final sizeBytes = sourceFile.lengthSync();
    if (sizeBytes > maxBytes) {
      final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
      return 'Image is too large (max $maxLabel). Selected: $sizeMb MB.';
    }

    final dir = await _getAvatarDirectory();
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }

    final ext = p.extension(sourceFilePath);
    final safeExt = ext.isEmpty ? '.jpg' : ext;
    final targetPath = p.join(
      dir.path,
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}$safeExt',
    );
    sourceFile.copySync(targetPath);
    _deleteFileIfExists(oldPath);

    await (_db.update(_db.profiles)..where((t) => t.id.equals(current.id)))
        .write(
      isBanner
          ? ProfilesCompanion(bannerPath: Value(targetPath))
          : ProfilesCompanion(avatarPath: Value(targetPath)),
    );

    return null;
  }

  Future<ProfileRow> _ensureProfileRow() async {
    final existing =
        await (_db.select(_db.profiles)..limit(1)).getSingleOrNull();
    if (existing != null) {
      return existing;
    }

    final newId = _uuid.v4();
    await _db.into(_db.profiles).insertOnConflictUpdate(
          ProfilesCompanion.insert(
            id: newId,
            displayName: const Value('Cuber'),
            username: const Value('cuber'),
            avatarPath: const Value(null),
            bannerPath: const Value(null),
          ),
        );
    return (_db.select(_db.profiles)..where((t) => t.id.equals(newId)))
        .getSingle();
  }

  void _deleteFileIfExists(String? path) {
    if (path == null || path.isEmpty) {
      return;
    }
    final file = File(path);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }

  static Profile _fromRow(ProfileRow row) {
    return Profile(
      id: row.id,
      displayName: row.displayName,
      username: row.username,
      avatarPath: row.avatarPath,
      bannerPath: row.bannerPath,
    );
  }
}
