// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SolvesTable extends Solves with TableInfo<$SolvesTable, SolveRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SolvesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventMeta = const VerificationMeta('event');
  @override
  late final GeneratedColumn<String> event = GeneratedColumn<String>(
    'event',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('333'),
  );
  static const VerificationMeta _rawMsMeta = const VerificationMeta('rawMs');
  @override
  late final GeneratedColumn<int> rawMs = GeneratedColumn<int>(
    'raw_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SolvePenalty, String> penalty =
      GeneratedColumn<String>(
        'penalty',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SolvePenalty>($SolvesTable.$converterpenalty);
  static const VerificationMeta _scrambleMeta = const VerificationMeta(
    'scramble',
  );
  @override
  late final GeneratedColumn<String> scramble = GeneratedColumn<String>(
    'scramble',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commentMeta = const VerificationMeta(
    'comment',
  );
  @override
  late final GeneratedColumn<String> comment = GeneratedColumn<String>(
    'comment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SolvesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SolvesTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SolvesTable.$converterdeletedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    event,
    rawMs,
    penalty,
    scramble,
    comment,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'solves';
  @override
  VerificationContext validateIntegrity(
    Insertable<SolveRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('event')) {
      context.handle(
        _eventMeta,
        event.isAcceptableOrUnknown(data['event']!, _eventMeta),
      );
    }
    if (data.containsKey('raw_ms')) {
      context.handle(
        _rawMsMeta,
        rawMs.isAcceptableOrUnknown(data['raw_ms']!, _rawMsMeta),
      );
    } else if (isInserting) {
      context.missing(_rawMsMeta);
    }
    if (data.containsKey('scramble')) {
      context.handle(
        _scrambleMeta,
        scramble.isAcceptableOrUnknown(data['scramble']!, _scrambleMeta),
      );
    } else if (isInserting) {
      context.missing(_scrambleMeta);
    }
    if (data.containsKey('comment')) {
      context.handle(
        _commentMeta,
        comment.isAcceptableOrUnknown(data['comment']!, _commentMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SolveRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SolveRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      event: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event'],
      )!,
      rawMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}raw_ms'],
      )!,
      penalty: $SolvesTable.$converterpenalty.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}penalty'],
        )!,
      ),
      scramble: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scramble'],
      )!,
      comment: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comment'],
      ),
      createdAt: $SolvesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SolvesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $SolvesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
    );
  }

  @override
  $SolvesTable createAlias(String alias) {
    return $SolvesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SolvePenalty, String, String> $converterpenalty =
      const EnumNameConverter<SolvePenalty>(SolvePenalty.values);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class SolveRow extends DataClass implements Insertable<SolveRow> {
  final String id;
  final String event;
  final int rawMs;
  final SolvePenalty penalty;
  final String scramble;
  final String? comment;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const SolveRow({
    required this.id,
    required this.event,
    required this.rawMs,
    required this.penalty,
    required this.scramble,
    this.comment,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['event'] = Variable<String>(event);
    map['raw_ms'] = Variable<int>(rawMs);
    {
      map['penalty'] = Variable<String>(
        $SolvesTable.$converterpenalty.toSql(penalty),
      );
    }
    map['scramble'] = Variable<String>(scramble);
    if (!nullToAbsent || comment != null) {
      map['comment'] = Variable<String>(comment);
    }
    {
      map['created_at'] = Variable<int>(
        $SolvesTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SolvesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $SolvesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    return map;
  }

  SolvesCompanion toCompanion(bool nullToAbsent) {
    return SolvesCompanion(
      id: Value(id),
      event: Value(event),
      rawMs: Value(rawMs),
      penalty: Value(penalty),
      scramble: Value(scramble),
      comment: comment == null && nullToAbsent
          ? const Value.absent()
          : Value(comment),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory SolveRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SolveRow(
      id: serializer.fromJson<String>(json['id']),
      event: serializer.fromJson<String>(json['event']),
      rawMs: serializer.fromJson<int>(json['rawMs']),
      penalty: $SolvesTable.$converterpenalty.fromJson(
        serializer.fromJson<String>(json['penalty']),
      ),
      scramble: serializer.fromJson<String>(json['scramble']),
      comment: serializer.fromJson<String?>(json['comment']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'event': serializer.toJson<String>(event),
      'rawMs': serializer.toJson<int>(rawMs),
      'penalty': serializer.toJson<String>(
        $SolvesTable.$converterpenalty.toJson(penalty),
      ),
      'scramble': serializer.toJson<String>(scramble),
      'comment': serializer.toJson<String?>(comment),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  SolveRow copyWith({
    String? id,
    String? event,
    int? rawMs,
    SolvePenalty? penalty,
    String? scramble,
    Value<String?> comment = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => SolveRow(
    id: id ?? this.id,
    event: event ?? this.event,
    rawMs: rawMs ?? this.rawMs,
    penalty: penalty ?? this.penalty,
    scramble: scramble ?? this.scramble,
    comment: comment.present ? comment.value : this.comment,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  SolveRow copyWithCompanion(SolvesCompanion data) {
    return SolveRow(
      id: data.id.present ? data.id.value : this.id,
      event: data.event.present ? data.event.value : this.event,
      rawMs: data.rawMs.present ? data.rawMs.value : this.rawMs,
      penalty: data.penalty.present ? data.penalty.value : this.penalty,
      scramble: data.scramble.present ? data.scramble.value : this.scramble,
      comment: data.comment.present ? data.comment.value : this.comment,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SolveRow(')
          ..write('id: $id, ')
          ..write('event: $event, ')
          ..write('rawMs: $rawMs, ')
          ..write('penalty: $penalty, ')
          ..write('scramble: $scramble, ')
          ..write('comment: $comment, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    event,
    rawMs,
    penalty,
    scramble,
    comment,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SolveRow &&
          other.id == this.id &&
          other.event == this.event &&
          other.rawMs == this.rawMs &&
          other.penalty == this.penalty &&
          other.scramble == this.scramble &&
          other.comment == this.comment &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class SolvesCompanion extends UpdateCompanion<SolveRow> {
  final Value<String> id;
  final Value<String> event;
  final Value<int> rawMs;
  final Value<SolvePenalty> penalty;
  final Value<String> scramble;
  final Value<String?> comment;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const SolvesCompanion({
    this.id = const Value.absent(),
    this.event = const Value.absent(),
    this.rawMs = const Value.absent(),
    this.penalty = const Value.absent(),
    this.scramble = const Value.absent(),
    this.comment = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SolvesCompanion.insert({
    required String id,
    this.event = const Value.absent(),
    required int rawMs,
    required SolvePenalty penalty,
    required String scramble,
    this.comment = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       rawMs = Value(rawMs),
       penalty = Value(penalty),
       scramble = Value(scramble),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SolveRow> custom({
    Expression<String>? id,
    Expression<String>? event,
    Expression<int>? rawMs,
    Expression<String>? penalty,
    Expression<String>? scramble,
    Expression<String>? comment,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (event != null) 'event': event,
      if (rawMs != null) 'raw_ms': rawMs,
      if (penalty != null) 'penalty': penalty,
      if (scramble != null) 'scramble': scramble,
      if (comment != null) 'comment': comment,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SolvesCompanion copyWith({
    Value<String>? id,
    Value<String>? event,
    Value<int>? rawMs,
    Value<SolvePenalty>? penalty,
    Value<String>? scramble,
    Value<String?>? comment,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return SolvesCompanion(
      id: id ?? this.id,
      event: event ?? this.event,
      rawMs: rawMs ?? this.rawMs,
      penalty: penalty ?? this.penalty,
      scramble: scramble ?? this.scramble,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (event.present) {
      map['event'] = Variable<String>(event.value);
    }
    if (rawMs.present) {
      map['raw_ms'] = Variable<int>(rawMs.value);
    }
    if (penalty.present) {
      map['penalty'] = Variable<String>(
        $SolvesTable.$converterpenalty.toSql(penalty.value),
      );
    }
    if (scramble.present) {
      map['scramble'] = Variable<String>(scramble.value);
    }
    if (comment.present) {
      map['comment'] = Variable<String>(comment.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SolvesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SolvesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $SolvesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SolvesCompanion(')
          ..write('id: $id, ')
          ..write('event: $event, ')
          ..write('rawMs: $rawMs, ')
          ..write('penalty: $penalty, ')
          ..write('scramble: $scramble, ')
          ..write('comment: $comment, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProfilesTable extends Profiles
    with TableInfo<$ProfilesTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Cuber'),
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('cuber'),
  );
  static const VerificationMeta _avatarPathMeta = const VerificationMeta(
    'avatarPath',
  );
  @override
  late final GeneratedColumn<String> avatarPath = GeneratedColumn<String>(
    'avatar_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bannerPathMeta = const VerificationMeta(
    'bannerPath',
  );
  @override
  late final GeneratedColumn<String> bannerPath = GeneratedColumn<String>(
    'banner_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    username,
    avatarPath,
    bannerPath,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    }
    if (data.containsKey('avatar_path')) {
      context.handle(
        _avatarPathMeta,
        avatarPath.isAcceptableOrUnknown(data['avatar_path']!, _avatarPathMeta),
      );
    }
    if (data.containsKey('banner_path')) {
      context.handle(
        _bannerPathMeta,
        bannerPath.isAcceptableOrUnknown(data['banner_path']!, _bannerPathMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      avatarPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}avatar_path'],
      ),
      bannerPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}banner_path'],
      ),
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final String id;
  final String displayName;
  final String username;
  final String? avatarPath;
  final String? bannerPath;
  const ProfileRow({
    required this.id,
    required this.displayName,
    required this.username,
    this.avatarPath,
    this.bannerPath,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['username'] = Variable<String>(username);
    if (!nullToAbsent || avatarPath != null) {
      map['avatar_path'] = Variable<String>(avatarPath);
    }
    if (!nullToAbsent || bannerPath != null) {
      map['banner_path'] = Variable<String>(bannerPath);
    }
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      displayName: Value(displayName),
      username: Value(username),
      avatarPath: avatarPath == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarPath),
      bannerPath: bannerPath == null && nullToAbsent
          ? const Value.absent()
          : Value(bannerPath),
    );
  }

  factory ProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      username: serializer.fromJson<String>(json['username']),
      avatarPath: serializer.fromJson<String?>(json['avatarPath']),
      bannerPath: serializer.fromJson<String?>(json['bannerPath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'username': serializer.toJson<String>(username),
      'avatarPath': serializer.toJson<String?>(avatarPath),
      'bannerPath': serializer.toJson<String?>(bannerPath),
    };
  }

  ProfileRow copyWith({
    String? id,
    String? displayName,
    String? username,
    Value<String?> avatarPath = const Value.absent(),
    Value<String?> bannerPath = const Value.absent(),
  }) => ProfileRow(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    username: username ?? this.username,
    avatarPath: avatarPath.present ? avatarPath.value : this.avatarPath,
    bannerPath: bannerPath.present ? bannerPath.value : this.bannerPath,
  );
  ProfileRow copyWithCompanion(ProfilesCompanion data) {
    return ProfileRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      username: data.username.present ? data.username.value : this.username,
      avatarPath: data.avatarPath.present
          ? data.avatarPath.value
          : this.avatarPath,
      bannerPath: data.bannerPath.present
          ? data.bannerPath.value
          : this.bannerPath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('username: $username, ')
          ..write('avatarPath: $avatarPath, ')
          ..write('bannerPath: $bannerPath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, displayName, username, avatarPath, bannerPath);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.username == this.username &&
          other.avatarPath == this.avatarPath &&
          other.bannerPath == this.bannerPath);
}

class ProfilesCompanion extends UpdateCompanion<ProfileRow> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> username;
  final Value<String?> avatarPath;
  final Value<String?> bannerPath;
  final Value<int> rowid;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.username = const Value.absent(),
    this.avatarPath = const Value.absent(),
    this.bannerPath = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilesCompanion.insert({
    required String id,
    this.displayName = const Value.absent(),
    this.username = const Value.absent(),
    this.avatarPath = const Value.absent(),
    this.bannerPath = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<ProfileRow> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? username,
    Expression<String>? avatarPath,
    Expression<String>? bannerPath,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (username != null) 'username': username,
      if (avatarPath != null) 'avatar_path': avatarPath,
      if (bannerPath != null) 'banner_path': bannerPath,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilesCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? username,
    Value<String?>? avatarPath,
    Value<String?>? bannerPath,
    Value<int>? rowid,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      avatarPath: avatarPath ?? this.avatarPath,
      bannerPath: bannerPath ?? this.bannerPath,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (avatarPath.present) {
      map['avatar_path'] = Variable<String>(avatarPath.value);
    }
    if (bannerPath.present) {
      map['banner_path'] = Variable<String>(bannerPath.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('username: $username, ')
          ..write('avatarPath: $avatarPath, ')
          ..write('bannerPath: $bannerPath, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inspectionEnabledMeta = const VerificationMeta(
    'inspectionEnabled',
  );
  @override
  late final GeneratedColumn<bool> inspectionEnabled = GeneratedColumn<bool>(
    'inspection_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("inspection_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _lastStreakCelebratedDateMeta =
      const VerificationMeta('lastStreakCelebratedDate');
  @override
  late final GeneratedColumn<String> lastStreakCelebratedDate =
      GeneratedColumn<String>(
        'last_streak_celebrated_date',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastStreakCelebratedCountMeta =
      const VerificationMeta('lastStreakCelebratedCount');
  @override
  late final GeneratedColumn<int> lastStreakCelebratedCount =
      GeneratedColumn<int>(
        'last_streak_celebrated_count',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(0),
      );
  static const VerificationMeta _activeEventMeta = const VerificationMeta(
    'activeEvent',
  );
  @override
  late final GeneratedColumn<String> activeEvent = GeneratedColumn<String>(
    'active_event',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('333'),
  );
  static const VerificationMeta _focusEventMeta = const VerificationMeta(
    'focusEvent',
  );
  @override
  late final GeneratedColumn<String> focusEvent = GeneratedColumn<String>(
    'focus_event',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('333'),
  );
  static const VerificationMeta _onboardingCompletedMeta =
      const VerificationMeta('onboardingCompleted');
  @override
  late final GeneratedColumn<bool> onboardingCompleted = GeneratedColumn<bool>(
    'onboarding_completed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("onboarding_completed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dismissedAnnouncementIdsMeta =
      const VerificationMeta('dismissedAnnouncementIds');
  @override
  late final GeneratedColumn<String> dismissedAnnouncementIds =
      GeneratedColumn<String>(
        'dismissed_announcement_ids',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _cachedMetaJsonMeta = const VerificationMeta(
    'cachedMetaJson',
  );
  @override
  late final GeneratedColumn<String> cachedMetaJson = GeneratedColumn<String>(
    'cached_meta_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastMetaFetchMsMeta = const VerificationMeta(
    'lastMetaFetchMs',
  );
  @override
  late final GeneratedColumn<int> lastMetaFetchMs = GeneratedColumn<int>(
    'last_meta_fetch_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    inspectionEnabled,
    lastStreakCelebratedDate,
    lastStreakCelebratedCount,
    activeEvent,
    focusEvent,
    onboardingCompleted,
    dismissedAnnouncementIds,
    cachedMetaJson,
    lastMetaFetchMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('inspection_enabled')) {
      context.handle(
        _inspectionEnabledMeta,
        inspectionEnabled.isAcceptableOrUnknown(
          data['inspection_enabled']!,
          _inspectionEnabledMeta,
        ),
      );
    }
    if (data.containsKey('last_streak_celebrated_date')) {
      context.handle(
        _lastStreakCelebratedDateMeta,
        lastStreakCelebratedDate.isAcceptableOrUnknown(
          data['last_streak_celebrated_date']!,
          _lastStreakCelebratedDateMeta,
        ),
      );
    }
    if (data.containsKey('last_streak_celebrated_count')) {
      context.handle(
        _lastStreakCelebratedCountMeta,
        lastStreakCelebratedCount.isAcceptableOrUnknown(
          data['last_streak_celebrated_count']!,
          _lastStreakCelebratedCountMeta,
        ),
      );
    }
    if (data.containsKey('active_event')) {
      context.handle(
        _activeEventMeta,
        activeEvent.isAcceptableOrUnknown(
          data['active_event']!,
          _activeEventMeta,
        ),
      );
    }
    if (data.containsKey('focus_event')) {
      context.handle(
        _focusEventMeta,
        focusEvent.isAcceptableOrUnknown(data['focus_event']!, _focusEventMeta),
      );
    }
    if (data.containsKey('onboarding_completed')) {
      context.handle(
        _onboardingCompletedMeta,
        onboardingCompleted.isAcceptableOrUnknown(
          data['onboarding_completed']!,
          _onboardingCompletedMeta,
        ),
      );
    }
    if (data.containsKey('dismissed_announcement_ids')) {
      context.handle(
        _dismissedAnnouncementIdsMeta,
        dismissedAnnouncementIds.isAcceptableOrUnknown(
          data['dismissed_announcement_ids']!,
          _dismissedAnnouncementIdsMeta,
        ),
      );
    }
    if (data.containsKey('cached_meta_json')) {
      context.handle(
        _cachedMetaJsonMeta,
        cachedMetaJson.isAcceptableOrUnknown(
          data['cached_meta_json']!,
          _cachedMetaJsonMeta,
        ),
      );
    }
    if (data.containsKey('last_meta_fetch_ms')) {
      context.handle(
        _lastMetaFetchMsMeta,
        lastMetaFetchMs.isAcceptableOrUnknown(
          data['last_meta_fetch_ms']!,
          _lastMetaFetchMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      inspectionEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}inspection_enabled'],
      )!,
      lastStreakCelebratedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_streak_celebrated_date'],
      ),
      lastStreakCelebratedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_streak_celebrated_count'],
      )!,
      activeEvent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_event'],
      )!,
      focusEvent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}focus_event'],
      )!,
      onboardingCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}onboarding_completed'],
      )!,
      dismissedAnnouncementIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dismissed_announcement_ids'],
      )!,
      cachedMetaJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cached_meta_json'],
      ),
      lastMetaFetchMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_meta_fetch_ms'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingsRow extends DataClass implements Insertable<SettingsRow> {
  final int id;
  final bool inspectionEnabled;
  final String? lastStreakCelebratedDate;
  final int lastStreakCelebratedCount;
  final String activeEvent;
  final String focusEvent;
  final bool onboardingCompleted;
  final String dismissedAnnouncementIds;
  final String? cachedMetaJson;
  final int lastMetaFetchMs;
  const SettingsRow({
    required this.id,
    required this.inspectionEnabled,
    this.lastStreakCelebratedDate,
    required this.lastStreakCelebratedCount,
    required this.activeEvent,
    required this.focusEvent,
    required this.onboardingCompleted,
    required this.dismissedAnnouncementIds,
    this.cachedMetaJson,
    required this.lastMetaFetchMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['inspection_enabled'] = Variable<bool>(inspectionEnabled);
    if (!nullToAbsent || lastStreakCelebratedDate != null) {
      map['last_streak_celebrated_date'] = Variable<String>(
        lastStreakCelebratedDate,
      );
    }
    map['last_streak_celebrated_count'] = Variable<int>(
      lastStreakCelebratedCount,
    );
    map['active_event'] = Variable<String>(activeEvent);
    map['focus_event'] = Variable<String>(focusEvent);
    map['onboarding_completed'] = Variable<bool>(onboardingCompleted);
    map['dismissed_announcement_ids'] = Variable<String>(
      dismissedAnnouncementIds,
    );
    if (!nullToAbsent || cachedMetaJson != null) {
      map['cached_meta_json'] = Variable<String>(cachedMetaJson);
    }
    map['last_meta_fetch_ms'] = Variable<int>(lastMetaFetchMs);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(
      id: Value(id),
      inspectionEnabled: Value(inspectionEnabled),
      lastStreakCelebratedDate: lastStreakCelebratedDate == null && nullToAbsent
          ? const Value.absent()
          : Value(lastStreakCelebratedDate),
      lastStreakCelebratedCount: Value(lastStreakCelebratedCount),
      activeEvent: Value(activeEvent),
      focusEvent: Value(focusEvent),
      onboardingCompleted: Value(onboardingCompleted),
      dismissedAnnouncementIds: Value(dismissedAnnouncementIds),
      cachedMetaJson: cachedMetaJson == null && nullToAbsent
          ? const Value.absent()
          : Value(cachedMetaJson),
      lastMetaFetchMs: Value(lastMetaFetchMs),
    );
  }

  factory SettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsRow(
      id: serializer.fromJson<int>(json['id']),
      inspectionEnabled: serializer.fromJson<bool>(json['inspectionEnabled']),
      lastStreakCelebratedDate: serializer.fromJson<String?>(
        json['lastStreakCelebratedDate'],
      ),
      lastStreakCelebratedCount: serializer.fromJson<int>(
        json['lastStreakCelebratedCount'],
      ),
      activeEvent: serializer.fromJson<String>(json['activeEvent']),
      focusEvent: serializer.fromJson<String>(json['focusEvent']),
      onboardingCompleted: serializer.fromJson<bool>(
        json['onboardingCompleted'],
      ),
      dismissedAnnouncementIds: serializer.fromJson<String>(
        json['dismissedAnnouncementIds'],
      ),
      cachedMetaJson: serializer.fromJson<String?>(json['cachedMetaJson']),
      lastMetaFetchMs: serializer.fromJson<int>(json['lastMetaFetchMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'inspectionEnabled': serializer.toJson<bool>(inspectionEnabled),
      'lastStreakCelebratedDate': serializer.toJson<String?>(
        lastStreakCelebratedDate,
      ),
      'lastStreakCelebratedCount': serializer.toJson<int>(
        lastStreakCelebratedCount,
      ),
      'activeEvent': serializer.toJson<String>(activeEvent),
      'focusEvent': serializer.toJson<String>(focusEvent),
      'onboardingCompleted': serializer.toJson<bool>(onboardingCompleted),
      'dismissedAnnouncementIds': serializer.toJson<String>(
        dismissedAnnouncementIds,
      ),
      'cachedMetaJson': serializer.toJson<String?>(cachedMetaJson),
      'lastMetaFetchMs': serializer.toJson<int>(lastMetaFetchMs),
    };
  }

  SettingsRow copyWith({
    int? id,
    bool? inspectionEnabled,
    Value<String?> lastStreakCelebratedDate = const Value.absent(),
    int? lastStreakCelebratedCount,
    String? activeEvent,
    String? focusEvent,
    bool? onboardingCompleted,
    String? dismissedAnnouncementIds,
    Value<String?> cachedMetaJson = const Value.absent(),
    int? lastMetaFetchMs,
  }) => SettingsRow(
    id: id ?? this.id,
    inspectionEnabled: inspectionEnabled ?? this.inspectionEnabled,
    lastStreakCelebratedDate: lastStreakCelebratedDate.present
        ? lastStreakCelebratedDate.value
        : this.lastStreakCelebratedDate,
    lastStreakCelebratedCount:
        lastStreakCelebratedCount ?? this.lastStreakCelebratedCount,
    activeEvent: activeEvent ?? this.activeEvent,
    focusEvent: focusEvent ?? this.focusEvent,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    dismissedAnnouncementIds:
        dismissedAnnouncementIds ?? this.dismissedAnnouncementIds,
    cachedMetaJson: cachedMetaJson.present
        ? cachedMetaJson.value
        : this.cachedMetaJson,
    lastMetaFetchMs: lastMetaFetchMs ?? this.lastMetaFetchMs,
  );
  SettingsRow copyWithCompanion(SettingsCompanion data) {
    return SettingsRow(
      id: data.id.present ? data.id.value : this.id,
      inspectionEnabled: data.inspectionEnabled.present
          ? data.inspectionEnabled.value
          : this.inspectionEnabled,
      lastStreakCelebratedDate: data.lastStreakCelebratedDate.present
          ? data.lastStreakCelebratedDate.value
          : this.lastStreakCelebratedDate,
      lastStreakCelebratedCount: data.lastStreakCelebratedCount.present
          ? data.lastStreakCelebratedCount.value
          : this.lastStreakCelebratedCount,
      activeEvent: data.activeEvent.present
          ? data.activeEvent.value
          : this.activeEvent,
      focusEvent: data.focusEvent.present
          ? data.focusEvent.value
          : this.focusEvent,
      onboardingCompleted: data.onboardingCompleted.present
          ? data.onboardingCompleted.value
          : this.onboardingCompleted,
      dismissedAnnouncementIds: data.dismissedAnnouncementIds.present
          ? data.dismissedAnnouncementIds.value
          : this.dismissedAnnouncementIds,
      cachedMetaJson: data.cachedMetaJson.present
          ? data.cachedMetaJson.value
          : this.cachedMetaJson,
      lastMetaFetchMs: data.lastMetaFetchMs.present
          ? data.lastMetaFetchMs.value
          : this.lastMetaFetchMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsRow(')
          ..write('id: $id, ')
          ..write('inspectionEnabled: $inspectionEnabled, ')
          ..write('lastStreakCelebratedDate: $lastStreakCelebratedDate, ')
          ..write('lastStreakCelebratedCount: $lastStreakCelebratedCount, ')
          ..write('activeEvent: $activeEvent, ')
          ..write('focusEvent: $focusEvent, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('dismissedAnnouncementIds: $dismissedAnnouncementIds, ')
          ..write('cachedMetaJson: $cachedMetaJson, ')
          ..write('lastMetaFetchMs: $lastMetaFetchMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    inspectionEnabled,
    lastStreakCelebratedDate,
    lastStreakCelebratedCount,
    activeEvent,
    focusEvent,
    onboardingCompleted,
    dismissedAnnouncementIds,
    cachedMetaJson,
    lastMetaFetchMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsRow &&
          other.id == this.id &&
          other.inspectionEnabled == this.inspectionEnabled &&
          other.lastStreakCelebratedDate == this.lastStreakCelebratedDate &&
          other.lastStreakCelebratedCount == this.lastStreakCelebratedCount &&
          other.activeEvent == this.activeEvent &&
          other.focusEvent == this.focusEvent &&
          other.onboardingCompleted == this.onboardingCompleted &&
          other.dismissedAnnouncementIds == this.dismissedAnnouncementIds &&
          other.cachedMetaJson == this.cachedMetaJson &&
          other.lastMetaFetchMs == this.lastMetaFetchMs);
}

class SettingsCompanion extends UpdateCompanion<SettingsRow> {
  final Value<int> id;
  final Value<bool> inspectionEnabled;
  final Value<String?> lastStreakCelebratedDate;
  final Value<int> lastStreakCelebratedCount;
  final Value<String> activeEvent;
  final Value<String> focusEvent;
  final Value<bool> onboardingCompleted;
  final Value<String> dismissedAnnouncementIds;
  final Value<String?> cachedMetaJson;
  final Value<int> lastMetaFetchMs;
  const SettingsCompanion({
    this.id = const Value.absent(),
    this.inspectionEnabled = const Value.absent(),
    this.lastStreakCelebratedDate = const Value.absent(),
    this.lastStreakCelebratedCount = const Value.absent(),
    this.activeEvent = const Value.absent(),
    this.focusEvent = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.dismissedAnnouncementIds = const Value.absent(),
    this.cachedMetaJson = const Value.absent(),
    this.lastMetaFetchMs = const Value.absent(),
  });
  SettingsCompanion.insert({
    this.id = const Value.absent(),
    this.inspectionEnabled = const Value.absent(),
    this.lastStreakCelebratedDate = const Value.absent(),
    this.lastStreakCelebratedCount = const Value.absent(),
    this.activeEvent = const Value.absent(),
    this.focusEvent = const Value.absent(),
    this.onboardingCompleted = const Value.absent(),
    this.dismissedAnnouncementIds = const Value.absent(),
    this.cachedMetaJson = const Value.absent(),
    this.lastMetaFetchMs = const Value.absent(),
  });
  static Insertable<SettingsRow> custom({
    Expression<int>? id,
    Expression<bool>? inspectionEnabled,
    Expression<String>? lastStreakCelebratedDate,
    Expression<int>? lastStreakCelebratedCount,
    Expression<String>? activeEvent,
    Expression<String>? focusEvent,
    Expression<bool>? onboardingCompleted,
    Expression<String>? dismissedAnnouncementIds,
    Expression<String>? cachedMetaJson,
    Expression<int>? lastMetaFetchMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (inspectionEnabled != null) 'inspection_enabled': inspectionEnabled,
      if (lastStreakCelebratedDate != null)
        'last_streak_celebrated_date': lastStreakCelebratedDate,
      if (lastStreakCelebratedCount != null)
        'last_streak_celebrated_count': lastStreakCelebratedCount,
      if (activeEvent != null) 'active_event': activeEvent,
      if (focusEvent != null) 'focus_event': focusEvent,
      if (onboardingCompleted != null)
        'onboarding_completed': onboardingCompleted,
      if (dismissedAnnouncementIds != null)
        'dismissed_announcement_ids': dismissedAnnouncementIds,
      if (cachedMetaJson != null) 'cached_meta_json': cachedMetaJson,
      if (lastMetaFetchMs != null) 'last_meta_fetch_ms': lastMetaFetchMs,
    });
  }

  SettingsCompanion copyWith({
    Value<int>? id,
    Value<bool>? inspectionEnabled,
    Value<String?>? lastStreakCelebratedDate,
    Value<int>? lastStreakCelebratedCount,
    Value<String>? activeEvent,
    Value<String>? focusEvent,
    Value<bool>? onboardingCompleted,
    Value<String>? dismissedAnnouncementIds,
    Value<String?>? cachedMetaJson,
    Value<int>? lastMetaFetchMs,
  }) {
    return SettingsCompanion(
      id: id ?? this.id,
      inspectionEnabled: inspectionEnabled ?? this.inspectionEnabled,
      lastStreakCelebratedDate:
          lastStreakCelebratedDate ?? this.lastStreakCelebratedDate,
      lastStreakCelebratedCount:
          lastStreakCelebratedCount ?? this.lastStreakCelebratedCount,
      activeEvent: activeEvent ?? this.activeEvent,
      focusEvent: focusEvent ?? this.focusEvent,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      dismissedAnnouncementIds:
          dismissedAnnouncementIds ?? this.dismissedAnnouncementIds,
      cachedMetaJson: cachedMetaJson ?? this.cachedMetaJson,
      lastMetaFetchMs: lastMetaFetchMs ?? this.lastMetaFetchMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (inspectionEnabled.present) {
      map['inspection_enabled'] = Variable<bool>(inspectionEnabled.value);
    }
    if (lastStreakCelebratedDate.present) {
      map['last_streak_celebrated_date'] = Variable<String>(
        lastStreakCelebratedDate.value,
      );
    }
    if (lastStreakCelebratedCount.present) {
      map['last_streak_celebrated_count'] = Variable<int>(
        lastStreakCelebratedCount.value,
      );
    }
    if (activeEvent.present) {
      map['active_event'] = Variable<String>(activeEvent.value);
    }
    if (focusEvent.present) {
      map['focus_event'] = Variable<String>(focusEvent.value);
    }
    if (onboardingCompleted.present) {
      map['onboarding_completed'] = Variable<bool>(onboardingCompleted.value);
    }
    if (dismissedAnnouncementIds.present) {
      map['dismissed_announcement_ids'] = Variable<String>(
        dismissedAnnouncementIds.value,
      );
    }
    if (cachedMetaJson.present) {
      map['cached_meta_json'] = Variable<String>(cachedMetaJson.value);
    }
    if (lastMetaFetchMs.present) {
      map['last_meta_fetch_ms'] = Variable<int>(lastMetaFetchMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('id: $id, ')
          ..write('inspectionEnabled: $inspectionEnabled, ')
          ..write('lastStreakCelebratedDate: $lastStreakCelebratedDate, ')
          ..write('lastStreakCelebratedCount: $lastStreakCelebratedCount, ')
          ..write('activeEvent: $activeEvent, ')
          ..write('focusEvent: $focusEvent, ')
          ..write('onboardingCompleted: $onboardingCompleted, ')
          ..write('dismissedAnnouncementIds: $dismissedAnnouncementIds, ')
          ..write('cachedMetaJson: $cachedMetaJson, ')
          ..write('lastMetaFetchMs: $lastMetaFetchMs')
          ..write(')'))
        .toString();
  }
}

class $AlgCaseProgressTable extends AlgCaseProgress
    with TableInfo<$AlgCaseProgressTable, AlgCaseProgressRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlgCaseProgressTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _caseIdMeta = const VerificationMeta('caseId');
  @override
  late final GeneratedColumn<String> caseId = GeneratedColumn<String>(
    'case_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AlgProgressStatus, String>
  status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<AlgProgressStatus>($AlgCaseProgressTable.$converterstatus);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _selectedAlgIdMeta = const VerificationMeta(
    'selectedAlgId',
  );
  @override
  late final GeneratedColumn<String> selectedAlgId = GeneratedColumn<String>(
    'selected_alg_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($AlgCaseProgressTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    caseId,
    status,
    note,
    selectedAlgId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'alg_case_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlgCaseProgressRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('case_id')) {
      context.handle(
        _caseIdMeta,
        caseId.isAcceptableOrUnknown(data['case_id']!, _caseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_caseIdMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('selected_alg_id')) {
      context.handle(
        _selectedAlgIdMeta,
        selectedAlgId.isAcceptableOrUnknown(
          data['selected_alg_id']!,
          _selectedAlgIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {caseId};
  @override
  AlgCaseProgressRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlgCaseProgressRow(
      caseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}case_id'],
      )!,
      status: $AlgCaseProgressTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      selectedAlgId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selected_alg_id'],
      ),
      updatedAt: $AlgCaseProgressTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $AlgCaseProgressTable createAlias(String alias) {
    return $AlgCaseProgressTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AlgProgressStatus, String, String>
  $converterstatus = const EnumNameConverter<AlgProgressStatus>(
    AlgProgressStatus.values,
  );
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMillisConverter();
}

class AlgCaseProgressRow extends DataClass
    implements Insertable<AlgCaseProgressRow> {
  final String caseId;
  final AlgProgressStatus status;
  final String? note;
  final String? selectedAlgId;
  final DateTime updatedAt;
  const AlgCaseProgressRow({
    required this.caseId,
    required this.status,
    this.note,
    this.selectedAlgId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['case_id'] = Variable<String>(caseId);
    {
      map['status'] = Variable<String>(
        $AlgCaseProgressTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || selectedAlgId != null) {
      map['selected_alg_id'] = Variable<String>(selectedAlgId);
    }
    {
      map['updated_at'] = Variable<int>(
        $AlgCaseProgressTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    return map;
  }

  AlgCaseProgressCompanion toCompanion(bool nullToAbsent) {
    return AlgCaseProgressCompanion(
      caseId: Value(caseId),
      status: Value(status),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      selectedAlgId: selectedAlgId == null && nullToAbsent
          ? const Value.absent()
          : Value(selectedAlgId),
      updatedAt: Value(updatedAt),
    );
  }

  factory AlgCaseProgressRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlgCaseProgressRow(
      caseId: serializer.fromJson<String>(json['caseId']),
      status: $AlgCaseProgressTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      note: serializer.fromJson<String?>(json['note']),
      selectedAlgId: serializer.fromJson<String?>(json['selectedAlgId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'caseId': serializer.toJson<String>(caseId),
      'status': serializer.toJson<String>(
        $AlgCaseProgressTable.$converterstatus.toJson(status),
      ),
      'note': serializer.toJson<String?>(note),
      'selectedAlgId': serializer.toJson<String?>(selectedAlgId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  AlgCaseProgressRow copyWith({
    String? caseId,
    AlgProgressStatus? status,
    Value<String?> note = const Value.absent(),
    Value<String?> selectedAlgId = const Value.absent(),
    DateTime? updatedAt,
  }) => AlgCaseProgressRow(
    caseId: caseId ?? this.caseId,
    status: status ?? this.status,
    note: note.present ? note.value : this.note,
    selectedAlgId: selectedAlgId.present
        ? selectedAlgId.value
        : this.selectedAlgId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AlgCaseProgressRow copyWithCompanion(AlgCaseProgressCompanion data) {
    return AlgCaseProgressRow(
      caseId: data.caseId.present ? data.caseId.value : this.caseId,
      status: data.status.present ? data.status.value : this.status,
      note: data.note.present ? data.note.value : this.note,
      selectedAlgId: data.selectedAlgId.present
          ? data.selectedAlgId.value
          : this.selectedAlgId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlgCaseProgressRow(')
          ..write('caseId: $caseId, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('selectedAlgId: $selectedAlgId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(caseId, status, note, selectedAlgId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlgCaseProgressRow &&
          other.caseId == this.caseId &&
          other.status == this.status &&
          other.note == this.note &&
          other.selectedAlgId == this.selectedAlgId &&
          other.updatedAt == this.updatedAt);
}

class AlgCaseProgressCompanion extends UpdateCompanion<AlgCaseProgressRow> {
  final Value<String> caseId;
  final Value<AlgProgressStatus> status;
  final Value<String?> note;
  final Value<String?> selectedAlgId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const AlgCaseProgressCompanion({
    this.caseId = const Value.absent(),
    this.status = const Value.absent(),
    this.note = const Value.absent(),
    this.selectedAlgId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AlgCaseProgressCompanion.insert({
    required String caseId,
    required AlgProgressStatus status,
    this.note = const Value.absent(),
    this.selectedAlgId = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : caseId = Value(caseId),
       status = Value(status),
       updatedAt = Value(updatedAt);
  static Insertable<AlgCaseProgressRow> custom({
    Expression<String>? caseId,
    Expression<String>? status,
    Expression<String>? note,
    Expression<String>? selectedAlgId,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (caseId != null) 'case_id': caseId,
      if (status != null) 'status': status,
      if (note != null) 'note': note,
      if (selectedAlgId != null) 'selected_alg_id': selectedAlgId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AlgCaseProgressCompanion copyWith({
    Value<String>? caseId,
    Value<AlgProgressStatus>? status,
    Value<String?>? note,
    Value<String?>? selectedAlgId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return AlgCaseProgressCompanion(
      caseId: caseId ?? this.caseId,
      status: status ?? this.status,
      note: note ?? this.note,
      selectedAlgId: selectedAlgId ?? this.selectedAlgId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (caseId.present) {
      map['case_id'] = Variable<String>(caseId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $AlgCaseProgressTable.$converterstatus.toSql(status.value),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (selectedAlgId.present) {
      map['selected_alg_id'] = Variable<String>(selectedAlgId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $AlgCaseProgressTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlgCaseProgressCompanion(')
          ..write('caseId: $caseId, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('selectedAlgId: $selectedAlgId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomAlgsTable extends CustomAlgs
    with TableInfo<$CustomAlgsTable, CustomAlgRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomAlgsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _caseIdMeta = const VerificationMeta('caseId');
  @override
  late final GeneratedColumn<String> caseId = GeneratedColumn<String>(
    'case_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _algorithmMeta = const VerificationMeta(
    'algorithm',
  );
  @override
  late final GeneratedColumn<String> algorithm = GeneratedColumn<String>(
    'algorithm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CustomAlgsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CustomAlgsTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CustomAlgsTable.$converterdeletedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    caseId,
    algorithm,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_algs';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomAlgRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('case_id')) {
      context.handle(
        _caseIdMeta,
        caseId.isAcceptableOrUnknown(data['case_id']!, _caseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_caseIdMeta);
    }
    if (data.containsKey('algorithm')) {
      context.handle(
        _algorithmMeta,
        algorithm.isAcceptableOrUnknown(data['algorithm']!, _algorithmMeta),
      );
    } else if (isInserting) {
      context.missing(_algorithmMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomAlgRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomAlgRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      caseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}case_id'],
      )!,
      algorithm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algorithm'],
      )!,
      createdAt: $CustomAlgsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $CustomAlgsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $CustomAlgsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
    );
  }

  @override
  $CustomAlgsTable createAlias(String alias) {
    return $CustomAlgsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcMillisConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class CustomAlgRow extends DataClass implements Insertable<CustomAlgRow> {
  final String id;
  final String caseId;
  final String algorithm;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const CustomAlgRow({
    required this.id,
    required this.caseId,
    required this.algorithm,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['case_id'] = Variable<String>(caseId);
    map['algorithm'] = Variable<String>(algorithm);
    {
      map['created_at'] = Variable<int>(
        $CustomAlgsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $CustomAlgsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $CustomAlgsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    return map;
  }

  CustomAlgsCompanion toCompanion(bool nullToAbsent) {
    return CustomAlgsCompanion(
      id: Value(id),
      caseId: Value(caseId),
      algorithm: Value(algorithm),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory CustomAlgRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomAlgRow(
      id: serializer.fromJson<String>(json['id']),
      caseId: serializer.fromJson<String>(json['caseId']),
      algorithm: serializer.fromJson<String>(json['algorithm']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'caseId': serializer.toJson<String>(caseId),
      'algorithm': serializer.toJson<String>(algorithm),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  CustomAlgRow copyWith({
    String? id,
    String? caseId,
    String? algorithm,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => CustomAlgRow(
    id: id ?? this.id,
    caseId: caseId ?? this.caseId,
    algorithm: algorithm ?? this.algorithm,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  CustomAlgRow copyWithCompanion(CustomAlgsCompanion data) {
    return CustomAlgRow(
      id: data.id.present ? data.id.value : this.id,
      caseId: data.caseId.present ? data.caseId.value : this.caseId,
      algorithm: data.algorithm.present ? data.algorithm.value : this.algorithm,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomAlgRow(')
          ..write('id: $id, ')
          ..write('caseId: $caseId, ')
          ..write('algorithm: $algorithm, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, caseId, algorithm, createdAt, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomAlgRow &&
          other.id == this.id &&
          other.caseId == this.caseId &&
          other.algorithm == this.algorithm &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class CustomAlgsCompanion extends UpdateCompanion<CustomAlgRow> {
  final Value<String> id;
  final Value<String> caseId;
  final Value<String> algorithm;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const CustomAlgsCompanion({
    this.id = const Value.absent(),
    this.caseId = const Value.absent(),
    this.algorithm = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomAlgsCompanion.insert({
    required String id,
    required String caseId,
    required String algorithm,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       caseId = Value(caseId),
       algorithm = Value(algorithm),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CustomAlgRow> custom({
    Expression<String>? id,
    Expression<String>? caseId,
    Expression<String>? algorithm,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (caseId != null) 'case_id': caseId,
      if (algorithm != null) 'algorithm': algorithm,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomAlgsCompanion copyWith({
    Value<String>? id,
    Value<String>? caseId,
    Value<String>? algorithm,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return CustomAlgsCompanion(
      id: id ?? this.id,
      caseId: caseId ?? this.caseId,
      algorithm: algorithm ?? this.algorithm,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (caseId.present) {
      map['case_id'] = Variable<String>(caseId.value);
    }
    if (algorithm.present) {
      map['algorithm'] = Variable<String>(algorithm.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $CustomAlgsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $CustomAlgsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $CustomAlgsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomAlgsCompanion(')
          ..write('id: $id, ')
          ..write('caseId: $caseId, ')
          ..write('algorithm: $algorithm, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SolvesTable solves = $SolvesTable(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $AlgCaseProgressTable algCaseProgress = $AlgCaseProgressTable(
    this,
  );
  late final $CustomAlgsTable customAlgs = $CustomAlgsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    solves,
    profiles,
    settings,
    algCaseProgress,
    customAlgs,
  ];
}

typedef $$SolvesTableCreateCompanionBuilder =
    SolvesCompanion Function({
      required String id,
      Value<String> event,
      required int rawMs,
      required SolvePenalty penalty,
      required String scramble,
      Value<String?> comment,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$SolvesTableUpdateCompanionBuilder =
    SolvesCompanion Function({
      Value<String> id,
      Value<String> event,
      Value<int> rawMs,
      Value<SolvePenalty> penalty,
      Value<String> scramble,
      Value<String?> comment,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$SolvesTableFilterComposer
    extends Composer<_$AppDatabase, $SolvesTable> {
  $$SolvesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rawMs => $composableBuilder(
    column: $table.rawMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SolvePenalty, SolvePenalty, String>
  get penalty => $composableBuilder(
    column: $table.penalty,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get scramble => $composableBuilder(
    column: $table.scramble,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$SolvesTableOrderingComposer
    extends Composer<_$AppDatabase, $SolvesTable> {
  $$SolvesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get event => $composableBuilder(
    column: $table.event,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rawMs => $composableBuilder(
    column: $table.rawMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get penalty => $composableBuilder(
    column: $table.penalty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scramble => $composableBuilder(
    column: $table.scramble,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get comment => $composableBuilder(
    column: $table.comment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SolvesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SolvesTable> {
  $$SolvesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get event =>
      $composableBuilder(column: $table.event, builder: (column) => column);

  GeneratedColumn<int> get rawMs =>
      $composableBuilder(column: $table.rawMs, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SolvePenalty, String> get penalty =>
      $composableBuilder(column: $table.penalty, builder: (column) => column);

  GeneratedColumn<String> get scramble =>
      $composableBuilder(column: $table.scramble, builder: (column) => column);

  GeneratedColumn<String> get comment =>
      $composableBuilder(column: $table.comment, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$SolvesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SolvesTable,
          SolveRow,
          $$SolvesTableFilterComposer,
          $$SolvesTableOrderingComposer,
          $$SolvesTableAnnotationComposer,
          $$SolvesTableCreateCompanionBuilder,
          $$SolvesTableUpdateCompanionBuilder,
          (SolveRow, BaseReferences<_$AppDatabase, $SolvesTable, SolveRow>),
          SolveRow,
          PrefetchHooks Function()
        > {
  $$SolvesTableTableManager(_$AppDatabase db, $SolvesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SolvesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SolvesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SolvesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> event = const Value.absent(),
                Value<int> rawMs = const Value.absent(),
                Value<SolvePenalty> penalty = const Value.absent(),
                Value<String> scramble = const Value.absent(),
                Value<String?> comment = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SolvesCompanion(
                id: id,
                event: event,
                rawMs: rawMs,
                penalty: penalty,
                scramble: scramble,
                comment: comment,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> event = const Value.absent(),
                required int rawMs,
                required SolvePenalty penalty,
                required String scramble,
                Value<String?> comment = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SolvesCompanion.insert(
                id: id,
                event: event,
                rawMs: rawMs,
                penalty: penalty,
                scramble: scramble,
                comment: comment,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SolvesTable, SolveRow>(table),
                  BaseReferences<_$AppDatabase, $SolvesTable, SolveRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SolvesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SolvesTable,
      SolveRow,
      $$SolvesTableFilterComposer,
      $$SolvesTableOrderingComposer,
      $$SolvesTableAnnotationComposer,
      $$SolvesTableCreateCompanionBuilder,
      $$SolvesTableUpdateCompanionBuilder,
      (SolveRow, BaseReferences<_$AppDatabase, $SolvesTable, SolveRow>),
      SolveRow,
      PrefetchHooks Function()
    >;
typedef $$ProfilesTableCreateCompanionBuilder =
    ProfilesCompanion Function({
      required String id,
      Value<String> displayName,
      Value<String> username,
      Value<String?> avatarPath,
      Value<String?> bannerPath,
      Value<int> rowid,
    });
typedef $$ProfilesTableUpdateCompanionBuilder =
    ProfilesCompanion Function({
      Value<String> id,
      Value<String> displayName,
      Value<String> username,
      Value<String?> avatarPath,
      Value<String?> bannerPath,
      Value<int> rowid,
    });

class $$ProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bannerPath => $composableBuilder(
    column: $table.bannerPath,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bannerPath => $composableBuilder(
    column: $table.bannerPath,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bannerPath => $composableBuilder(
    column: $table.bannerPath,
    builder: (column) => column,
  );
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfilesTable,
          ProfileRow,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (
            ProfileRow,
            BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>,
          ),
          ProfileRow,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$AppDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String?> avatarPath = const Value.absent(),
                Value<String?> bannerPath = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion(
                id: id,
                displayName: displayName,
                username: username,
                avatarPath: avatarPath,
                bannerPath: bannerPath,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> displayName = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String?> avatarPath = const Value.absent(),
                Value<String?> bannerPath = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion.insert(
                id: id,
                displayName: displayName,
                username: username,
                avatarPath: avatarPath,
                bannerPath: bannerPath,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfilesTable, ProfileRow>(table),
                  BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfilesTable,
      ProfileRow,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (ProfileRow, BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>),
      ProfileRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder =
    SettingsCompanion Function({
      Value<int> id,
      Value<bool> inspectionEnabled,
      Value<String?> lastStreakCelebratedDate,
      Value<int> lastStreakCelebratedCount,
      Value<String> activeEvent,
      Value<String> focusEvent,
      Value<bool> onboardingCompleted,
      Value<String> dismissedAnnouncementIds,
      Value<String?> cachedMetaJson,
      Value<int> lastMetaFetchMs,
    });
typedef $$SettingsTableUpdateCompanionBuilder =
    SettingsCompanion Function({
      Value<int> id,
      Value<bool> inspectionEnabled,
      Value<String?> lastStreakCelebratedDate,
      Value<int> lastStreakCelebratedCount,
      Value<String> activeEvent,
      Value<String> focusEvent,
      Value<bool> onboardingCompleted,
      Value<String> dismissedAnnouncementIds,
      Value<String?> cachedMetaJson,
      Value<int> lastMetaFetchMs,
    });

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get inspectionEnabled => $composableBuilder(
    column: $table.inspectionEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastStreakCelebratedDate => $composableBuilder(
    column: $table.lastStreakCelebratedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastStreakCelebratedCount => $composableBuilder(
    column: $table.lastStreakCelebratedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activeEvent => $composableBuilder(
    column: $table.activeEvent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get focusEvent => $composableBuilder(
    column: $table.focusEvent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dismissedAnnouncementIds => $composableBuilder(
    column: $table.dismissedAnnouncementIds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cachedMetaJson => $composableBuilder(
    column: $table.cachedMetaJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastMetaFetchMs => $composableBuilder(
    column: $table.lastMetaFetchMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get inspectionEnabled => $composableBuilder(
    column: $table.inspectionEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastStreakCelebratedDate => $composableBuilder(
    column: $table.lastStreakCelebratedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastStreakCelebratedCount => $composableBuilder(
    column: $table.lastStreakCelebratedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activeEvent => $composableBuilder(
    column: $table.activeEvent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get focusEvent => $composableBuilder(
    column: $table.focusEvent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dismissedAnnouncementIds => $composableBuilder(
    column: $table.dismissedAnnouncementIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cachedMetaJson => $composableBuilder(
    column: $table.cachedMetaJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastMetaFetchMs => $composableBuilder(
    column: $table.lastMetaFetchMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get inspectionEnabled => $composableBuilder(
    column: $table.inspectionEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastStreakCelebratedDate => $composableBuilder(
    column: $table.lastStreakCelebratedDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastStreakCelebratedCount => $composableBuilder(
    column: $table.lastStreakCelebratedCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activeEvent => $composableBuilder(
    column: $table.activeEvent,
    builder: (column) => column,
  );

  GeneratedColumn<String> get focusEvent => $composableBuilder(
    column: $table.focusEvent,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get onboardingCompleted => $composableBuilder(
    column: $table.onboardingCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dismissedAnnouncementIds => $composableBuilder(
    column: $table.dismissedAnnouncementIds,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cachedMetaJson => $composableBuilder(
    column: $table.cachedMetaJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastMetaFetchMs => $composableBuilder(
    column: $table.lastMetaFetchMs,
    builder: (column) => column,
  );
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingsRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingsRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingsRow>,
          ),
          SettingsRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> inspectionEnabled = const Value.absent(),
                Value<String?> lastStreakCelebratedDate = const Value.absent(),
                Value<int> lastStreakCelebratedCount = const Value.absent(),
                Value<String> activeEvent = const Value.absent(),
                Value<String> focusEvent = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<String> dismissedAnnouncementIds = const Value.absent(),
                Value<String?> cachedMetaJson = const Value.absent(),
                Value<int> lastMetaFetchMs = const Value.absent(),
              }) => SettingsCompanion(
                id: id,
                inspectionEnabled: inspectionEnabled,
                lastStreakCelebratedDate: lastStreakCelebratedDate,
                lastStreakCelebratedCount: lastStreakCelebratedCount,
                activeEvent: activeEvent,
                focusEvent: focusEvent,
                onboardingCompleted: onboardingCompleted,
                dismissedAnnouncementIds: dismissedAnnouncementIds,
                cachedMetaJson: cachedMetaJson,
                lastMetaFetchMs: lastMetaFetchMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<bool> inspectionEnabled = const Value.absent(),
                Value<String?> lastStreakCelebratedDate = const Value.absent(),
                Value<int> lastStreakCelebratedCount = const Value.absent(),
                Value<String> activeEvent = const Value.absent(),
                Value<String> focusEvent = const Value.absent(),
                Value<bool> onboardingCompleted = const Value.absent(),
                Value<String> dismissedAnnouncementIds = const Value.absent(),
                Value<String?> cachedMetaJson = const Value.absent(),
                Value<int> lastMetaFetchMs = const Value.absent(),
              }) => SettingsCompanion.insert(
                id: id,
                inspectionEnabled: inspectionEnabled,
                lastStreakCelebratedDate: lastStreakCelebratedDate,
                lastStreakCelebratedCount: lastStreakCelebratedCount,
                activeEvent: activeEvent,
                focusEvent: focusEvent,
                onboardingCompleted: onboardingCompleted,
                dismissedAnnouncementIds: dismissedAnnouncementIds,
                cachedMetaJson: cachedMetaJson,
                lastMetaFetchMs: lastMetaFetchMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingsRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingsRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingsRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingsRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingsRow>),
      SettingsRow,
      PrefetchHooks Function()
    >;
typedef $$AlgCaseProgressTableCreateCompanionBuilder =
    AlgCaseProgressCompanion Function({
      required String caseId,
      required AlgProgressStatus status,
      Value<String?> note,
      Value<String?> selectedAlgId,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$AlgCaseProgressTableUpdateCompanionBuilder =
    AlgCaseProgressCompanion Function({
      Value<String> caseId,
      Value<AlgProgressStatus> status,
      Value<String?> note,
      Value<String?> selectedAlgId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$AlgCaseProgressTableFilterComposer
    extends Composer<_$AppDatabase, $AlgCaseProgressTable> {
  $$AlgCaseProgressTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get caseId => $composableBuilder(
    column: $table.caseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AlgProgressStatus, AlgProgressStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectedAlgId => $composableBuilder(
    column: $table.selectedAlgId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$AlgCaseProgressTableOrderingComposer
    extends Composer<_$AppDatabase, $AlgCaseProgressTable> {
  $$AlgCaseProgressTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get caseId => $composableBuilder(
    column: $table.caseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectedAlgId => $composableBuilder(
    column: $table.selectedAlgId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AlgCaseProgressTableAnnotationComposer
    extends Composer<_$AppDatabase, $AlgCaseProgressTable> {
  $$AlgCaseProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get caseId =>
      $composableBuilder(column: $table.caseId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AlgProgressStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get selectedAlgId => $composableBuilder(
    column: $table.selectedAlgId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AlgCaseProgressTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AlgCaseProgressTable,
          AlgCaseProgressRow,
          $$AlgCaseProgressTableFilterComposer,
          $$AlgCaseProgressTableOrderingComposer,
          $$AlgCaseProgressTableAnnotationComposer,
          $$AlgCaseProgressTableCreateCompanionBuilder,
          $$AlgCaseProgressTableUpdateCompanionBuilder,
          (
            AlgCaseProgressRow,
            BaseReferences<
              _$AppDatabase,
              $AlgCaseProgressTable,
              AlgCaseProgressRow
            >,
          ),
          AlgCaseProgressRow,
          PrefetchHooks Function()
        > {
  $$AlgCaseProgressTableTableManager(
    _$AppDatabase db,
    $AlgCaseProgressTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlgCaseProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlgCaseProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlgCaseProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> caseId = const Value.absent(),
                Value<AlgProgressStatus> status = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> selectedAlgId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AlgCaseProgressCompanion(
                caseId: caseId,
                status: status,
                note: note,
                selectedAlgId: selectedAlgId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String caseId,
                required AlgProgressStatus status,
                Value<String?> note = const Value.absent(),
                Value<String?> selectedAlgId = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AlgCaseProgressCompanion.insert(
                caseId: caseId,
                status: status,
                note: note,
                selectedAlgId: selectedAlgId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AlgCaseProgressTable, AlgCaseProgressRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AlgCaseProgressTable,
                    AlgCaseProgressRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AlgCaseProgressTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AlgCaseProgressTable,
      AlgCaseProgressRow,
      $$AlgCaseProgressTableFilterComposer,
      $$AlgCaseProgressTableOrderingComposer,
      $$AlgCaseProgressTableAnnotationComposer,
      $$AlgCaseProgressTableCreateCompanionBuilder,
      $$AlgCaseProgressTableUpdateCompanionBuilder,
      (
        AlgCaseProgressRow,
        BaseReferences<
          _$AppDatabase,
          $AlgCaseProgressTable,
          AlgCaseProgressRow
        >,
      ),
      AlgCaseProgressRow,
      PrefetchHooks Function()
    >;
typedef $$CustomAlgsTableCreateCompanionBuilder =
    CustomAlgsCompanion Function({
      required String id,
      required String caseId,
      required String algorithm,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$CustomAlgsTableUpdateCompanionBuilder =
    CustomAlgsCompanion Function({
      Value<String> id,
      Value<String> caseId,
      Value<String> algorithm,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$CustomAlgsTableFilterComposer
    extends Composer<_$AppDatabase, $CustomAlgsTable> {
  $$CustomAlgsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get caseId => $composableBuilder(
    column: $table.caseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$CustomAlgsTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomAlgsTable> {
  $$CustomAlgsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get caseId => $composableBuilder(
    column: $table.caseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CustomAlgsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomAlgsTable> {
  $$CustomAlgsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get caseId =>
      $composableBuilder(column: $table.caseId, builder: (column) => column);

  GeneratedColumn<String> get algorithm =>
      $composableBuilder(column: $table.algorithm, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$CustomAlgsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomAlgsTable,
          CustomAlgRow,
          $$CustomAlgsTableFilterComposer,
          $$CustomAlgsTableOrderingComposer,
          $$CustomAlgsTableAnnotationComposer,
          $$CustomAlgsTableCreateCompanionBuilder,
          $$CustomAlgsTableUpdateCompanionBuilder,
          (
            CustomAlgRow,
            BaseReferences<_$AppDatabase, $CustomAlgsTable, CustomAlgRow>,
          ),
          CustomAlgRow,
          PrefetchHooks Function()
        > {
  $$CustomAlgsTableTableManager(_$AppDatabase db, $CustomAlgsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomAlgsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomAlgsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomAlgsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> caseId = const Value.absent(),
                Value<String> algorithm = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomAlgsCompanion(
                id: id,
                caseId: caseId,
                algorithm: algorithm,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String caseId,
                required String algorithm,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomAlgsCompanion.insert(
                id: id,
                caseId: caseId,
                algorithm: algorithm,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomAlgsTable, CustomAlgRow>(table),
                  BaseReferences<_$AppDatabase, $CustomAlgsTable, CustomAlgRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomAlgsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomAlgsTable,
      CustomAlgRow,
      $$CustomAlgsTableFilterComposer,
      $$CustomAlgsTableOrderingComposer,
      $$CustomAlgsTableAnnotationComposer,
      $$CustomAlgsTableCreateCompanionBuilder,
      $$CustomAlgsTableUpdateCompanionBuilder,
      (
        CustomAlgRow,
        BaseReferences<_$AppDatabase, $CustomAlgsTable, CustomAlgRow>,
      ),
      CustomAlgRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SolvesTableTableManager get solves =>
      $$SolvesTableTableManager(_db, _db.solves);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$AlgCaseProgressTableTableManager get algCaseProgress =>
      $$AlgCaseProgressTableTableManager(_db, _db.algCaseProgress);
  $$CustomAlgsTableTableManager get customAlgs =>
      $$CustomAlgsTableTableManager(_db, _db.customAlgs);
}
