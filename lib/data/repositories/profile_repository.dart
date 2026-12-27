import 'dart:io';

import 'package:chronospin/data/database/app_database.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Maximum allowed size in bytes for a picked local avatar image (2 MB).
const int kMaxAvatarSizeBytes = 2 * 1024 * 1024;

/// Repository for the local user profile (`SPEC.md` §4 & §7).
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

    return Profile(
      id: current.id,
      displayName: resolved,
      avatarPath: current.avatarPath,
    );
  }

  /// Copies [sourceFilePath] into persistent app storage and updates `avatarPath`.
  ///
  /// Passing `null` clears the saved avatar. Returns an error message on failure,
  /// or `null` on success.
  Future<String?> updateAvatar(String? sourceFilePath) async {
    final current = await _ensureProfileRow();

    if (sourceFilePath == null) {
      await _deleteFileIfExists(current.avatarPath);
      await (_db.update(_db.profiles)..where((t) => t.id.equals(current.id)))
          .write(const ProfilesCompanion(avatarPath: Value(null)));
      return null;
    }

    final sourceFile = File(sourceFilePath);
    if (!await sourceFile.exists()) {
      return 'Selected image could not be found.';
    }

    final sizeBytes = await sourceFile.length();
    if (sizeBytes > kMaxAvatarSizeBytes) {
      final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
      return 'Image is too large (max 2 MB). Selected: $sizeMb MB.';
    }

    final dir = await _getAvatarDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final ext = p.extension(sourceFilePath);
    final safeExt = ext.isEmpty ? '.jpg' : ext;
    final targetPath = p.join(
      dir.path,
      'avatar_${DateTime.now().millisecondsSinceEpoch}$safeExt',
    );
    await sourceFile.copy(targetPath);
    await _deleteFileIfExists(current.avatarPath);

    await (_db.update(_db.profiles)..where((t) => t.id.equals(current.id)))
        .write(ProfilesCompanion(avatarPath: Value(targetPath)));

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
            avatarPath: const Value(null),
          ),
        );
    return (_db.select(_db.profiles)..where((t) => t.id.equals(newId)))
        .getSingle();
  }

  Future<void> _deleteFileIfExists(String? path) async {
    if (path == null || path.isEmpty) {
      return;
    }
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Profile _fromRow(ProfileRow row) {
    return Profile(
      id: row.id,
      displayName: row.displayName,
      avatarPath: row.avatarPath,
    );
  }
}
