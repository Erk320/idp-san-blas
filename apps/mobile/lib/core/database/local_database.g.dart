// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $LocalNotesTable extends LocalNotes
    with TableInfo<$LocalNotesTable, LocalNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _usernameMeta =
      const VerificationMeta('username');
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
      'username', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetTypeMeta =
      const VerificationMeta('targetType');
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
      'target_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetIdMeta =
      const VerificationMeta('targetId');
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
      'target_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [id, userId, username, targetType, targetId, body, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_notes';
  @override
  VerificationContext validateIntegrity(Insertable<LocalNote> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('username')) {
      context.handle(_usernameMeta,
          username.isAcceptableOrUnknown(data['username']!, _usernameMeta));
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('target_type')) {
      context.handle(
          _targetTypeMeta,
          targetType.isAcceptableOrUnknown(
              data['target_type']!, _targetTypeMeta));
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(_targetIdMeta,
          targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta));
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalNote(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      username: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}username'])!,
      targetType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_type'])!,
      targetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_id'])!,
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $LocalNotesTable createAlias(String alias) {
    return $LocalNotesTable(attachedDatabase, alias);
  }
}

class LocalNote extends DataClass implements Insertable<LocalNote> {
  final int id;
  final String userId;
  final String username;

  /// `song`, `setlist` o `day`, igual que los comentarios de la nube.
  final String targetType;
  final String targetId;
  final String body;
  final DateTime createdAt;
  const LocalNote(
      {required this.id,
      required this.userId,
      required this.username,
      required this.targetType,
      required this.targetId,
      required this.body,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<String>(userId);
    map['username'] = Variable<String>(username);
    map['target_type'] = Variable<String>(targetType);
    map['target_id'] = Variable<String>(targetId);
    map['body'] = Variable<String>(body);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalNotesCompanion toCompanion(bool nullToAbsent) {
    return LocalNotesCompanion(
      id: Value(id),
      userId: Value(userId),
      username: Value(username),
      targetType: Value(targetType),
      targetId: Value(targetId),
      body: Value(body),
      createdAt: Value(createdAt),
    );
  }

  factory LocalNote.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalNote(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      username: serializer.fromJson<String>(json['username']),
      targetType: serializer.fromJson<String>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      body: serializer.fromJson<String>(json['body']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<String>(userId),
      'username': serializer.toJson<String>(username),
      'targetType': serializer.toJson<String>(targetType),
      'targetId': serializer.toJson<String>(targetId),
      'body': serializer.toJson<String>(body),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalNote copyWith(
          {int? id,
          String? userId,
          String? username,
          String? targetType,
          String? targetId,
          String? body,
          DateTime? createdAt}) =>
      LocalNote(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        username: username ?? this.username,
        targetType: targetType ?? this.targetType,
        targetId: targetId ?? this.targetId,
        body: body ?? this.body,
        createdAt: createdAt ?? this.createdAt,
      );
  LocalNote copyWithCompanion(LocalNotesCompanion data) {
    return LocalNote(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      username: data.username.present ? data.username.value : this.username,
      targetType:
          data.targetType.present ? data.targetType.value : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      body: data.body.present ? data.body.value : this.body,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalNote(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, userId, username, targetType, targetId, body, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalNote &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.username == this.username &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId &&
          other.body == this.body &&
          other.createdAt == this.createdAt);
}

class LocalNotesCompanion extends UpdateCompanion<LocalNote> {
  final Value<int> id;
  final Value<String> userId;
  final Value<String> username;
  final Value<String> targetType;
  final Value<String> targetId;
  final Value<String> body;
  final Value<DateTime> createdAt;
  const LocalNotesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.username = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.body = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LocalNotesCompanion.insert({
    this.id = const Value.absent(),
    required String userId,
    required String username,
    required String targetType,
    required String targetId,
    required String body,
    this.createdAt = const Value.absent(),
  })  : userId = Value(userId),
        username = Value(username),
        targetType = Value(targetType),
        targetId = Value(targetId),
        body = Value(body);
  static Insertable<LocalNote> custom({
    Expression<int>? id,
    Expression<String>? userId,
    Expression<String>? username,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<String>? body,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (username != null) 'username': username,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (body != null) 'body': body,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LocalNotesCompanion copyWith(
      {Value<int>? id,
      Value<String>? userId,
      Value<String>? username,
      Value<String>? targetType,
      Value<String>? targetId,
      Value<String>? body,
      Value<DateTime>? createdAt}) {
    return LocalNotesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalNotesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('username: $username, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PersonalKeysTable extends PersonalKeys
    with TableInfo<$PersonalKeysTable, PersonalKey> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PersonalKeysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
      'song_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _semitonesMeta =
      const VerificationMeta('semitones');
  @override
  late final GeneratedColumn<int> semitones = GeneratedColumn<int>(
      'semitones', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [userId, songId, semitones];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'personal_keys';
  @override
  VerificationContext validateIntegrity(Insertable<PersonalKey> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(_songIdMeta,
          songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta));
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('semitones')) {
      context.handle(_semitonesMeta,
          semitones.isAcceptableOrUnknown(data['semitones']!, _semitonesMeta));
    } else if (isInserting) {
      context.missing(_semitonesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, songId};
  @override
  PersonalKey map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonalKey(
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      songId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}song_id'])!,
      semitones: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}semitones'])!,
    );
  }

  @override
  $PersonalKeysTable createAlias(String alias) {
    return $PersonalKeysTable(attachedDatabase, alias);
  }
}

class PersonalKey extends DataClass implements Insertable<PersonalKey> {
  final String userId;
  final String songId;
  final int semitones;
  const PersonalKey(
      {required this.userId, required this.songId, required this.semitones});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['song_id'] = Variable<String>(songId);
    map['semitones'] = Variable<int>(semitones);
    return map;
  }

  PersonalKeysCompanion toCompanion(bool nullToAbsent) {
    return PersonalKeysCompanion(
      userId: Value(userId),
      songId: Value(songId),
      semitones: Value(semitones),
    );
  }

  factory PersonalKey.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonalKey(
      userId: serializer.fromJson<String>(json['userId']),
      songId: serializer.fromJson<String>(json['songId']),
      semitones: serializer.fromJson<int>(json['semitones']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'songId': serializer.toJson<String>(songId),
      'semitones': serializer.toJson<int>(semitones),
    };
  }

  PersonalKey copyWith({String? userId, String? songId, int? semitones}) =>
      PersonalKey(
        userId: userId ?? this.userId,
        songId: songId ?? this.songId,
        semitones: semitones ?? this.semitones,
      );
  PersonalKey copyWithCompanion(PersonalKeysCompanion data) {
    return PersonalKey(
      userId: data.userId.present ? data.userId.value : this.userId,
      songId: data.songId.present ? data.songId.value : this.songId,
      semitones: data.semitones.present ? data.semitones.value : this.semitones,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonalKey(')
          ..write('userId: $userId, ')
          ..write('songId: $songId, ')
          ..write('semitones: $semitones')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, songId, semitones);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonalKey &&
          other.userId == this.userId &&
          other.songId == this.songId &&
          other.semitones == this.semitones);
}

class PersonalKeysCompanion extends UpdateCompanion<PersonalKey> {
  final Value<String> userId;
  final Value<String> songId;
  final Value<int> semitones;
  final Value<int> rowid;
  const PersonalKeysCompanion({
    this.userId = const Value.absent(),
    this.songId = const Value.absent(),
    this.semitones = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PersonalKeysCompanion.insert({
    required String userId,
    required String songId,
    required int semitones,
    this.rowid = const Value.absent(),
  })  : userId = Value(userId),
        songId = Value(songId),
        semitones = Value(semitones);
  static Insertable<PersonalKey> custom({
    Expression<String>? userId,
    Expression<String>? songId,
    Expression<int>? semitones,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (songId != null) 'song_id': songId,
      if (semitones != null) 'semitones': semitones,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PersonalKeysCompanion copyWith(
      {Value<String>? userId,
      Value<String>? songId,
      Value<int>? semitones,
      Value<int>? rowid}) {
    return PersonalKeysCompanion(
      userId: userId ?? this.userId,
      songId: songId ?? this.songId,
      semitones: semitones ?? this.semitones,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (semitones.present) {
      map['semitones'] = Variable<int>(semitones.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PersonalKeysCompanion(')
          ..write('userId: $userId, ')
          ..write('songId: $songId, ')
          ..write('semitones: $semitones, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxCommentsTable extends OutboxComments
    with TableInfo<$OutboxCommentsTable, OutboxComment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxCommentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientIdMeta =
      const VerificationMeta('clientId');
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
      'client_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetTypeMeta =
      const VerificationMeta('targetType');
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
      'target_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _targetIdMeta =
      const VerificationMeta('targetId');
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
      'target_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
      'body', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
      'error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [clientId, userId, targetType, targetId, body, createdAt, error];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_comments';
  @override
  VerificationContext validateIntegrity(Insertable<OutboxComment> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_id')) {
      context.handle(_clientIdMeta,
          clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta));
    } else if (isInserting) {
      context.missing(_clientIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('target_type')) {
      context.handle(
          _targetTypeMeta,
          targetType.isAcceptableOrUnknown(
              data['target_type']!, _targetTypeMeta));
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(_targetIdMeta,
          targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta));
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
          _bodyMeta, body.isAcceptableOrUnknown(data['body']!, _bodyMeta));
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('error')) {
      context.handle(
          _errorMeta, error.isAcceptableOrUnknown(data['error']!, _errorMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientId};
  @override
  OutboxComment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxComment(
      clientId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}client_id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      targetType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_type'])!,
      targetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_id'])!,
      body: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}body'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      error: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}error']),
    );
  }

  @override
  $OutboxCommentsTable createAlias(String alias) {
    return $OutboxCommentsTable(attachedDatabase, alias);
  }
}

class OutboxComment extends DataClass implements Insertable<OutboxComment> {
  final String clientId;
  final String userId;
  final String targetType;
  final String targetId;
  final String body;
  final DateTime createdAt;

  /// Mensaje si la API lo rechazó (no por falta de señal): ya no se reintenta solo.
  final String? error;
  const OutboxComment(
      {required this.clientId,
      required this.userId,
      required this.targetType,
      required this.targetId,
      required this.body,
      required this.createdAt,
      this.error});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_id'] = Variable<String>(clientId);
    map['user_id'] = Variable<String>(userId);
    map['target_type'] = Variable<String>(targetType);
    map['target_id'] = Variable<String>(targetId);
    map['body'] = Variable<String>(body);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    return map;
  }

  OutboxCommentsCompanion toCompanion(bool nullToAbsent) {
    return OutboxCommentsCompanion(
      clientId: Value(clientId),
      userId: Value(userId),
      targetType: Value(targetType),
      targetId: Value(targetId),
      body: Value(body),
      createdAt: Value(createdAt),
      error:
          error == null && nullToAbsent ? const Value.absent() : Value(error),
    );
  }

  factory OutboxComment.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxComment(
      clientId: serializer.fromJson<String>(json['clientId']),
      userId: serializer.fromJson<String>(json['userId']),
      targetType: serializer.fromJson<String>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      body: serializer.fromJson<String>(json['body']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      error: serializer.fromJson<String?>(json['error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientId': serializer.toJson<String>(clientId),
      'userId': serializer.toJson<String>(userId),
      'targetType': serializer.toJson<String>(targetType),
      'targetId': serializer.toJson<String>(targetId),
      'body': serializer.toJson<String>(body),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'error': serializer.toJson<String?>(error),
    };
  }

  OutboxComment copyWith(
          {String? clientId,
          String? userId,
          String? targetType,
          String? targetId,
          String? body,
          DateTime? createdAt,
          Value<String?> error = const Value.absent()}) =>
      OutboxComment(
        clientId: clientId ?? this.clientId,
        userId: userId ?? this.userId,
        targetType: targetType ?? this.targetType,
        targetId: targetId ?? this.targetId,
        body: body ?? this.body,
        createdAt: createdAt ?? this.createdAt,
        error: error.present ? error.value : this.error,
      );
  OutboxComment copyWithCompanion(OutboxCommentsCompanion data) {
    return OutboxComment(
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      userId: data.userId.present ? data.userId.value : this.userId,
      targetType:
          data.targetType.present ? data.targetType.value : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      body: data.body.present ? data.body.value : this.body,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      error: data.error.present ? data.error.value : this.error,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxComment(')
          ..write('clientId: $clientId, ')
          ..write('userId: $userId, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      clientId, userId, targetType, targetId, body, createdAt, error);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxComment &&
          other.clientId == this.clientId &&
          other.userId == this.userId &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId &&
          other.body == this.body &&
          other.createdAt == this.createdAt &&
          other.error == this.error);
}

class OutboxCommentsCompanion extends UpdateCompanion<OutboxComment> {
  final Value<String> clientId;
  final Value<String> userId;
  final Value<String> targetType;
  final Value<String> targetId;
  final Value<String> body;
  final Value<DateTime> createdAt;
  final Value<String?> error;
  final Value<int> rowid;
  const OutboxCommentsCompanion({
    this.clientId = const Value.absent(),
    this.userId = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.body = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCommentsCompanion.insert({
    required String clientId,
    required String userId,
    required String targetType,
    required String targetId,
    required String body,
    this.createdAt = const Value.absent(),
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : clientId = Value(clientId),
        userId = Value(userId),
        targetType = Value(targetType),
        targetId = Value(targetId),
        body = Value(body);
  static Insertable<OutboxComment> custom({
    Expression<String>? clientId,
    Expression<String>? userId,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<String>? body,
    Expression<DateTime>? createdAt,
    Expression<String>? error,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientId != null) 'client_id': clientId,
      if (userId != null) 'user_id': userId,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (body != null) 'body': body,
      if (createdAt != null) 'created_at': createdAt,
      if (error != null) 'error': error,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCommentsCompanion copyWith(
      {Value<String>? clientId,
      Value<String>? userId,
      Value<String>? targetType,
      Value<String>? targetId,
      Value<String>? body,
      Value<DateTime>? createdAt,
      Value<String?>? error,
      Value<int>? rowid}) {
    return OutboxCommentsCompanion(
      clientId: clientId ?? this.clientId,
      userId: userId ?? this.userId,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      error: error ?? this.error,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCommentsCompanion(')
          ..write('clientId: $clientId, ')
          ..write('userId: $userId, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt, ')
          ..write('error: $error, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $LocalNotesTable localNotes = $LocalNotesTable(this);
  late final $PersonalKeysTable personalKeys = $PersonalKeysTable(this);
  late final $OutboxCommentsTable outboxComments = $OutboxCommentsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [localNotes, personalKeys, outboxComments];
}

typedef $$LocalNotesTableCreateCompanionBuilder = LocalNotesCompanion Function({
  Value<int> id,
  required String userId,
  required String username,
  required String targetType,
  required String targetId,
  required String body,
  Value<DateTime> createdAt,
});
typedef $$LocalNotesTableUpdateCompanionBuilder = LocalNotesCompanion Function({
  Value<int> id,
  Value<String> userId,
  Value<String> username,
  Value<String> targetType,
  Value<String> targetId,
  Value<String> body,
  Value<DateTime> createdAt,
});

class $$LocalNotesTableFilterComposer
    extends Composer<_$LocalDatabase, $LocalNotesTable> {
  $$LocalNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get username => $composableBuilder(
      column: $table.username, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetType => $composableBuilder(
      column: $table.targetType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetId => $composableBuilder(
      column: $table.targetId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$LocalNotesTableOrderingComposer
    extends Composer<_$LocalDatabase, $LocalNotesTable> {
  $$LocalNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get username => $composableBuilder(
      column: $table.username, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetType => $composableBuilder(
      column: $table.targetType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetId => $composableBuilder(
      column: $table.targetId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$LocalNotesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $LocalNotesTable> {
  $$LocalNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get targetType => $composableBuilder(
      column: $table.targetType, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalNotesTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $LocalNotesTable,
    LocalNote,
    $$LocalNotesTableFilterComposer,
    $$LocalNotesTableOrderingComposer,
    $$LocalNotesTableAnnotationComposer,
    $$LocalNotesTableCreateCompanionBuilder,
    $$LocalNotesTableUpdateCompanionBuilder,
    (LocalNote, BaseReferences<_$LocalDatabase, $LocalNotesTable, LocalNote>),
    LocalNote,
    PrefetchHooks Function()> {
  $$LocalNotesTableTableManager(_$LocalDatabase db, $LocalNotesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> username = const Value.absent(),
            Value<String> targetType = const Value.absent(),
            Value<String> targetId = const Value.absent(),
            Value<String> body = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              LocalNotesCompanion(
            id: id,
            userId: userId,
            username: username,
            targetType: targetType,
            targetId: targetId,
            body: body,
            createdAt: createdAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String userId,
            required String username,
            required String targetType,
            required String targetId,
            required String body,
            Value<DateTime> createdAt = const Value.absent(),
          }) =>
              LocalNotesCompanion.insert(
            id: id,
            userId: userId,
            username: username,
            targetType: targetType,
            targetId: targetId,
            body: body,
            createdAt: createdAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$LocalNotesTable, LocalNote>(table),
                    BaseReferences<_$LocalDatabase, $LocalNotesTable,
                        LocalNote>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$LocalNotesTableProcessedTableManager = ProcessedTableManager<
    _$LocalDatabase,
    $LocalNotesTable,
    LocalNote,
    $$LocalNotesTableFilterComposer,
    $$LocalNotesTableOrderingComposer,
    $$LocalNotesTableAnnotationComposer,
    $$LocalNotesTableCreateCompanionBuilder,
    $$LocalNotesTableUpdateCompanionBuilder,
    (LocalNote, BaseReferences<_$LocalDatabase, $LocalNotesTable, LocalNote>),
    LocalNote,
    PrefetchHooks Function()>;
typedef $$PersonalKeysTableCreateCompanionBuilder = PersonalKeysCompanion
    Function({
  required String userId,
  required String songId,
  required int semitones,
  Value<int> rowid,
});
typedef $$PersonalKeysTableUpdateCompanionBuilder = PersonalKeysCompanion
    Function({
  Value<String> userId,
  Value<String> songId,
  Value<int> semitones,
  Value<int> rowid,
});

class $$PersonalKeysTableFilterComposer
    extends Composer<_$LocalDatabase, $PersonalKeysTable> {
  $$PersonalKeysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get songId => $composableBuilder(
      column: $table.songId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get semitones => $composableBuilder(
      column: $table.semitones, builder: (column) => ColumnFilters(column));
}

class $$PersonalKeysTableOrderingComposer
    extends Composer<_$LocalDatabase, $PersonalKeysTable> {
  $$PersonalKeysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get songId => $composableBuilder(
      column: $table.songId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get semitones => $composableBuilder(
      column: $table.semitones, builder: (column) => ColumnOrderings(column));
}

class $$PersonalKeysTableAnnotationComposer
    extends Composer<_$LocalDatabase, $PersonalKeysTable> {
  $$PersonalKeysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumn<int> get semitones =>
      $composableBuilder(column: $table.semitones, builder: (column) => column);
}

class $$PersonalKeysTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $PersonalKeysTable,
    PersonalKey,
    $$PersonalKeysTableFilterComposer,
    $$PersonalKeysTableOrderingComposer,
    $$PersonalKeysTableAnnotationComposer,
    $$PersonalKeysTableCreateCompanionBuilder,
    $$PersonalKeysTableUpdateCompanionBuilder,
    (
      PersonalKey,
      BaseReferences<_$LocalDatabase, $PersonalKeysTable, PersonalKey>
    ),
    PersonalKey,
    PrefetchHooks Function()> {
  $$PersonalKeysTableTableManager(_$LocalDatabase db, $PersonalKeysTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PersonalKeysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PersonalKeysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PersonalKeysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> userId = const Value.absent(),
            Value<String> songId = const Value.absent(),
            Value<int> semitones = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PersonalKeysCompanion(
            userId: userId,
            songId: songId,
            semitones: semitones,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String userId,
            required String songId,
            required int semitones,
            Value<int> rowid = const Value.absent(),
          }) =>
              PersonalKeysCompanion.insert(
            userId: userId,
            songId: songId,
            semitones: semitones,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$PersonalKeysTable, PersonalKey>(table),
                    BaseReferences<_$LocalDatabase, $PersonalKeysTable,
                        PersonalKey>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PersonalKeysTableProcessedTableManager = ProcessedTableManager<
    _$LocalDatabase,
    $PersonalKeysTable,
    PersonalKey,
    $$PersonalKeysTableFilterComposer,
    $$PersonalKeysTableOrderingComposer,
    $$PersonalKeysTableAnnotationComposer,
    $$PersonalKeysTableCreateCompanionBuilder,
    $$PersonalKeysTableUpdateCompanionBuilder,
    (
      PersonalKey,
      BaseReferences<_$LocalDatabase, $PersonalKeysTable, PersonalKey>
    ),
    PersonalKey,
    PrefetchHooks Function()>;
typedef $$OutboxCommentsTableCreateCompanionBuilder = OutboxCommentsCompanion
    Function({
  required String clientId,
  required String userId,
  required String targetType,
  required String targetId,
  required String body,
  Value<DateTime> createdAt,
  Value<String?> error,
  Value<int> rowid,
});
typedef $$OutboxCommentsTableUpdateCompanionBuilder = OutboxCommentsCompanion
    Function({
  Value<String> clientId,
  Value<String> userId,
  Value<String> targetType,
  Value<String> targetId,
  Value<String> body,
  Value<DateTime> createdAt,
  Value<String?> error,
  Value<int> rowid,
});

class $$OutboxCommentsTableFilterComposer
    extends Composer<_$LocalDatabase, $OutboxCommentsTable> {
  $$OutboxCommentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientId => $composableBuilder(
      column: $table.clientId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetType => $composableBuilder(
      column: $table.targetType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetId => $composableBuilder(
      column: $table.targetId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get error => $composableBuilder(
      column: $table.error, builder: (column) => ColumnFilters(column));
}

class $$OutboxCommentsTableOrderingComposer
    extends Composer<_$LocalDatabase, $OutboxCommentsTable> {
  $$OutboxCommentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientId => $composableBuilder(
      column: $table.clientId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetType => $composableBuilder(
      column: $table.targetType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetId => $composableBuilder(
      column: $table.targetId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get body => $composableBuilder(
      column: $table.body, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get error => $composableBuilder(
      column: $table.error, builder: (column) => ColumnOrderings(column));
}

class $$OutboxCommentsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $OutboxCommentsTable> {
  $$OutboxCommentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientId =>
      $composableBuilder(column: $table.clientId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get targetType => $composableBuilder(
      column: $table.targetType, builder: (column) => column);

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);
}

class $$OutboxCommentsTableTableManager extends RootTableManager<
    _$LocalDatabase,
    $OutboxCommentsTable,
    OutboxComment,
    $$OutboxCommentsTableFilterComposer,
    $$OutboxCommentsTableOrderingComposer,
    $$OutboxCommentsTableAnnotationComposer,
    $$OutboxCommentsTableCreateCompanionBuilder,
    $$OutboxCommentsTableUpdateCompanionBuilder,
    (
      OutboxComment,
      BaseReferences<_$LocalDatabase, $OutboxCommentsTable, OutboxComment>
    ),
    OutboxComment,
    PrefetchHooks Function()> {
  $$OutboxCommentsTableTableManager(
      _$LocalDatabase db, $OutboxCommentsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxCommentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxCommentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxCommentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> clientId = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> targetType = const Value.absent(),
            Value<String> targetId = const Value.absent(),
            Value<String> body = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<String?> error = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              OutboxCommentsCompanion(
            clientId: clientId,
            userId: userId,
            targetType: targetType,
            targetId: targetId,
            body: body,
            createdAt: createdAt,
            error: error,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String clientId,
            required String userId,
            required String targetType,
            required String targetId,
            required String body,
            Value<DateTime> createdAt = const Value.absent(),
            Value<String?> error = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              OutboxCommentsCompanion.insert(
            clientId: clientId,
            userId: userId,
            targetType: targetType,
            targetId: targetId,
            body: body,
            createdAt: createdAt,
            error: error,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$OutboxCommentsTable, OutboxComment>(table),
                    BaseReferences<_$LocalDatabase, $OutboxCommentsTable,
                        OutboxComment>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$OutboxCommentsTableProcessedTableManager = ProcessedTableManager<
    _$LocalDatabase,
    $OutboxCommentsTable,
    OutboxComment,
    $$OutboxCommentsTableFilterComposer,
    $$OutboxCommentsTableOrderingComposer,
    $$OutboxCommentsTableAnnotationComposer,
    $$OutboxCommentsTableCreateCompanionBuilder,
    $$OutboxCommentsTableUpdateCompanionBuilder,
    (
      OutboxComment,
      BaseReferences<_$LocalDatabase, $OutboxCommentsTable, OutboxComment>
    ),
    OutboxComment,
    PrefetchHooks Function()>;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$LocalNotesTableTableManager get localNotes =>
      $$LocalNotesTableTableManager(_db, _db.localNotes);
  $$PersonalKeysTableTableManager get personalKeys =>
      $$PersonalKeysTableTableManager(_db, _db.personalKeys);
  $$OutboxCommentsTableTableManager get outboxComments =>
      $$OutboxCommentsTableTableManager(_db, _db.outboxComments);
}
