import 'package:drift/drift.dart';

/// Drift table definition for the local user profile.
@DataClassName('ProfileRow')
class Profiles extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text().withDefault(const Constant('Cuber'))();
  TextColumn get username => text().withDefault(const Constant('cuber'))();
  TextColumn get avatarPath => text().nullable()();
  TextColumn get bannerPath => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
