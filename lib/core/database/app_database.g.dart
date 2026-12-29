// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UsersTable extends Users with TableInfo<$UsersTable, User> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genderMeta = const VerificationMeta('gender');
  @override
  late final GeneratedColumn<String> gender = GeneratedColumn<String>(
    'gender',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _birthdateMeta = const VerificationMeta(
    'birthdate',
  );
  @override
  late final GeneratedColumn<DateTime> birthdate = GeneratedColumn<DateTime>(
    'birthdate',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightCmMeta = const VerificationMeta(
    'heightCm',
  );
  @override
  late final GeneratedColumn<double> heightCm = GeneratedColumn<double>(
    'height_cm',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetWeightKgMeta = const VerificationMeta(
    'targetWeightKg',
  );
  @override
  late final GeneratedColumn<double> targetWeightKg = GeneratedColumn<double>(
    'target_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    gender,
    birthdate,
    heightCm,
    targetWeightKg,
    avatarPath,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(
    Insertable<User> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('gender')) {
      context.handle(
        _genderMeta,
        gender.isAcceptableOrUnknown(data['gender']!, _genderMeta),
      );
    } else if (isInserting) {
      context.missing(_genderMeta);
    }
    if (data.containsKey('birthdate')) {
      context.handle(
        _birthdateMeta,
        birthdate.isAcceptableOrUnknown(data['birthdate']!, _birthdateMeta),
      );
    } else if (isInserting) {
      context.missing(_birthdateMeta);
    }
    if (data.containsKey('height_cm')) {
      context.handle(
        _heightCmMeta,
        heightCm.isAcceptableOrUnknown(data['height_cm']!, _heightCmMeta),
      );
    } else if (isInserting) {
      context.missing(_heightCmMeta);
    }
    if (data.containsKey('target_weight_kg')) {
      context.handle(
        _targetWeightKgMeta,
        targetWeightKg.isAcceptableOrUnknown(
          data['target_weight_kg']!,
          _targetWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetWeightKgMeta);
    }
    if (data.containsKey('avatar_path')) {
      context.handle(
        _avatarPathMeta,
        avatarPath.isAcceptableOrUnknown(data['avatar_path']!, _avatarPathMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  User map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return User(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      gender: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gender'],
      )!,
      birthdate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}birthdate'],
      )!,
      heightCm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height_cm'],
      )!,
      targetWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_weight_kg'],
      )!,
      avatarPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}avatar_path'],
      ),
    );
  }

  @override
  $UsersTable createAlias(String alias) {
    return $UsersTable(attachedDatabase, alias);
  }
}

class User extends DataClass implements Insertable<User> {
  final int id;
  final String name;
  final String gender;
  final DateTime birthdate;
  final double heightCm;
  final double targetWeightKg;
  final String? avatarPath;
  const User({
    required this.id,
    required this.name,
    required this.gender,
    required this.birthdate,
    required this.heightCm,
    required this.targetWeightKg,
    this.avatarPath,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['gender'] = Variable<String>(gender);
    map['birthdate'] = Variable<DateTime>(birthdate);
    map['height_cm'] = Variable<double>(heightCm);
    map['target_weight_kg'] = Variable<double>(targetWeightKg);
    if (!nullToAbsent || avatarPath != null) {
      map['avatar_path'] = Variable<String>(avatarPath);
    }
    return map;
  }

  UsersCompanion toCompanion(bool nullToAbsent) {
    return UsersCompanion(
      id: Value(id),
      name: Value(name),
      gender: Value(gender),
      birthdate: Value(birthdate),
      heightCm: Value(heightCm),
      targetWeightKg: Value(targetWeightKg),
      avatarPath: avatarPath == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarPath),
    );
  }

  factory User.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return User(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      gender: serializer.fromJson<String>(json['gender']),
      birthdate: serializer.fromJson<DateTime>(json['birthdate']),
      heightCm: serializer.fromJson<double>(json['heightCm']),
      targetWeightKg: serializer.fromJson<double>(json['targetWeightKg']),
      avatarPath: serializer.fromJson<String?>(json['avatarPath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'gender': serializer.toJson<String>(gender),
      'birthdate': serializer.toJson<DateTime>(birthdate),
      'heightCm': serializer.toJson<double>(heightCm),
      'targetWeightKg': serializer.toJson<double>(targetWeightKg),
      'avatarPath': serializer.toJson<String?>(avatarPath),
    };
  }

  User copyWith({
    int? id,
    String? name,
    String? gender,
    DateTime? birthdate,
    double? heightCm,
    double? targetWeightKg,
    Value<String?> avatarPath = const Value.absent(),
  }) => User(
    id: id ?? this.id,
    name: name ?? this.name,
    gender: gender ?? this.gender,
    birthdate: birthdate ?? this.birthdate,
    heightCm: heightCm ?? this.heightCm,
    targetWeightKg: targetWeightKg ?? this.targetWeightKg,
    avatarPath: avatarPath.present ? avatarPath.value : this.avatarPath,
  );
  User copyWithCompanion(UsersCompanion data) {
    return User(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      gender: data.gender.present ? data.gender.value : this.gender,
      birthdate: data.birthdate.present ? data.birthdate.value : this.birthdate,
      heightCm: data.heightCm.present ? data.heightCm.value : this.heightCm,
      targetWeightKg: data.targetWeightKg.present
          ? data.targetWeightKg.value
          : this.targetWeightKg,
      avatarPath: data.avatarPath.present
          ? data.avatarPath.value
          : this.avatarPath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('User(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('gender: $gender, ')
          ..write('birthdate: $birthdate, ')
          ..write('heightCm: $heightCm, ')
          ..write('targetWeightKg: $targetWeightKg, ')
          ..write('avatarPath: $avatarPath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    gender,
    birthdate,
    heightCm,
    targetWeightKg,
    avatarPath,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is User &&
          other.id == this.id &&
          other.name == this.name &&
          other.gender == this.gender &&
          other.birthdate == this.birthdate &&
          other.heightCm == this.heightCm &&
          other.targetWeightKg == this.targetWeightKg &&
          other.avatarPath == this.avatarPath);
}

class UsersCompanion extends UpdateCompanion<User> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> gender;
  final Value<DateTime> birthdate;
  final Value<double> heightCm;
  final Value<double> targetWeightKg;
  final Value<String?> avatarPath;
  const UsersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.gender = const Value.absent(),
    this.birthdate = const Value.absent(),
    this.heightCm = const Value.absent(),
    this.targetWeightKg = const Value.absent(),
    this.avatarPath = const Value.absent(),
  });
  UsersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String gender,
    required DateTime birthdate,
    required double heightCm,
    required double targetWeightKg,
    this.avatarPath = const Value.absent(),
  }) : name = Value(name),
       gender = Value(gender),
       birthdate = Value(birthdate),
       heightCm = Value(heightCm),
       targetWeightKg = Value(targetWeightKg);
  static Insertable<User> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? gender,
    Expression<DateTime>? birthdate,
    Expression<double>? heightCm,
    Expression<double>? targetWeightKg,
    Expression<String>? avatarPath,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (gender != null) 'gender': gender,
      if (birthdate != null) 'birthdate': birthdate,
      if (heightCm != null) 'height_cm': heightCm,
      if (targetWeightKg != null) 'target_weight_kg': targetWeightKg,
      if (avatarPath != null) 'avatar_path': avatarPath,
    });
  }

  UsersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? gender,
    Value<DateTime>? birthdate,
    Value<double>? heightCm,
    Value<double>? targetWeightKg,
    Value<String?>? avatarPath,
  }) {
    return UsersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      birthdate: birthdate ?? this.birthdate,
      heightCm: heightCm ?? this.heightCm,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      avatarPath: avatarPath ?? this.avatarPath,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (gender.present) {
      map['gender'] = Variable<String>(gender.value);
    }
    if (birthdate.present) {
      map['birthdate'] = Variable<DateTime>(birthdate.value);
    }
    if (heightCm.present) {
      map['height_cm'] = Variable<double>(heightCm.value);
    }
    if (targetWeightKg.present) {
      map['target_weight_kg'] = Variable<double>(targetWeightKg.value);
    }
    if (avatarPath.present) {
      map['avatar_path'] = Variable<String>(avatarPath.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('gender: $gender, ')
          ..write('birthdate: $birthdate, ')
          ..write('heightCm: $heightCm, ')
          ..write('targetWeightKg: $targetWeightKg, ')
          ..write('avatarPath: $avatarPath')
          ..write(')'))
        .toString();
  }
}

class $RawMeasurementsTable extends RawMeasurements
    with TableInfo<$RawMeasurementsTable, RawMeasurement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawMeasurementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta(
    'weightKg',
  );
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
    'weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _impedanceOhmMeta = const VerificationMeta(
    'impedanceOhm',
  );
  @override
  late final GeneratedColumn<int> impedanceOhm = GeneratedColumn<int>(
    'impedance_ohm',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawHexMeta = const VerificationMeta('rawHex');
  @override
  late final GeneratedColumn<String> rawHex = GeneratedColumn<String>(
    'raw_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    timestamp,
    weightKg,
    impedanceOhm,
    rawHex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_measurements';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawMeasurement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('weight_kg')) {
      context.handle(
        _weightKgMeta,
        weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta),
      );
    } else if (isInserting) {
      context.missing(_weightKgMeta);
    }
    if (data.containsKey('impedance_ohm')) {
      context.handle(
        _impedanceOhmMeta,
        impedanceOhm.isAcceptableOrUnknown(
          data['impedance_ohm']!,
          _impedanceOhmMeta,
        ),
      );
    }
    if (data.containsKey('raw_hex')) {
      context.handle(
        _rawHexMeta,
        rawHex.isAcceptableOrUnknown(data['raw_hex']!, _rawHexMeta),
      );
    } else if (isInserting) {
      context.missing(_rawHexMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RawMeasurement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawMeasurement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      weightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight_kg'],
      )!,
      impedanceOhm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}impedance_ohm'],
      ),
      rawHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_hex'],
      )!,
    );
  }

  @override
  $RawMeasurementsTable createAlias(String alias) {
    return $RawMeasurementsTable(attachedDatabase, alias);
  }
}

class RawMeasurement extends DataClass implements Insertable<RawMeasurement> {
  final int id;
  final int userId;
  final DateTime timestamp;
  final double weightKg;
  final int? impedanceOhm;
  final String rawHex;
  const RawMeasurement({
    required this.id,
    required this.userId,
    required this.timestamp,
    required this.weightKg,
    this.impedanceOhm,
    required this.rawHex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<int>(userId);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['weight_kg'] = Variable<double>(weightKg);
    if (!nullToAbsent || impedanceOhm != null) {
      map['impedance_ohm'] = Variable<int>(impedanceOhm);
    }
    map['raw_hex'] = Variable<String>(rawHex);
    return map;
  }

  RawMeasurementsCompanion toCompanion(bool nullToAbsent) {
    return RawMeasurementsCompanion(
      id: Value(id),
      userId: Value(userId),
      timestamp: Value(timestamp),
      weightKg: Value(weightKg),
      impedanceOhm: impedanceOhm == null && nullToAbsent
          ? const Value.absent()
          : Value(impedanceOhm),
      rawHex: Value(rawHex),
    );
  }

  factory RawMeasurement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawMeasurement(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<int>(json['userId']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      weightKg: serializer.fromJson<double>(json['weightKg']),
      impedanceOhm: serializer.fromJson<int?>(json['impedanceOhm']),
      rawHex: serializer.fromJson<String>(json['rawHex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<int>(userId),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'weightKg': serializer.toJson<double>(weightKg),
      'impedanceOhm': serializer.toJson<int?>(impedanceOhm),
      'rawHex': serializer.toJson<String>(rawHex),
    };
  }

  RawMeasurement copyWith({
    int? id,
    int? userId,
    DateTime? timestamp,
    double? weightKg,
    Value<int?> impedanceOhm = const Value.absent(),
    String? rawHex,
  }) => RawMeasurement(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    timestamp: timestamp ?? this.timestamp,
    weightKg: weightKg ?? this.weightKg,
    impedanceOhm: impedanceOhm.present ? impedanceOhm.value : this.impedanceOhm,
    rawHex: rawHex ?? this.rawHex,
  );
  RawMeasurement copyWithCompanion(RawMeasurementsCompanion data) {
    return RawMeasurement(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      impedanceOhm: data.impedanceOhm.present
          ? data.impedanceOhm.value
          : this.impedanceOhm,
      rawHex: data.rawHex.present ? data.rawHex.value : this.rawHex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawMeasurement(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('timestamp: $timestamp, ')
          ..write('weightKg: $weightKg, ')
          ..write('impedanceOhm: $impedanceOhm, ')
          ..write('rawHex: $rawHex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, userId, timestamp, weightKg, impedanceOhm, rawHex);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawMeasurement &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.timestamp == this.timestamp &&
          other.weightKg == this.weightKg &&
          other.impedanceOhm == this.impedanceOhm &&
          other.rawHex == this.rawHex);
}

class RawMeasurementsCompanion extends UpdateCompanion<RawMeasurement> {
  final Value<int> id;
  final Value<int> userId;
  final Value<DateTime> timestamp;
  final Value<double> weightKg;
  final Value<int?> impedanceOhm;
  final Value<String> rawHex;
  const RawMeasurementsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.impedanceOhm = const Value.absent(),
    this.rawHex = const Value.absent(),
  });
  RawMeasurementsCompanion.insert({
    this.id = const Value.absent(),
    required int userId,
    required DateTime timestamp,
    required double weightKg,
    this.impedanceOhm = const Value.absent(),
    required String rawHex,
  }) : userId = Value(userId),
       timestamp = Value(timestamp),
       weightKg = Value(weightKg),
       rawHex = Value(rawHex);
  static Insertable<RawMeasurement> custom({
    Expression<int>? id,
    Expression<int>? userId,
    Expression<DateTime>? timestamp,
    Expression<double>? weightKg,
    Expression<int>? impedanceOhm,
    Expression<String>? rawHex,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (timestamp != null) 'timestamp': timestamp,
      if (weightKg != null) 'weight_kg': weightKg,
      if (impedanceOhm != null) 'impedance_ohm': impedanceOhm,
      if (rawHex != null) 'raw_hex': rawHex,
    });
  }

  RawMeasurementsCompanion copyWith({
    Value<int>? id,
    Value<int>? userId,
    Value<DateTime>? timestamp,
    Value<double>? weightKg,
    Value<int?>? impedanceOhm,
    Value<String>? rawHex,
  }) {
    return RawMeasurementsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      weightKg: weightKg ?? this.weightKg,
      impedanceOhm: impedanceOhm ?? this.impedanceOhm,
      rawHex: rawHex ?? this.rawHex,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (impedanceOhm.present) {
      map['impedance_ohm'] = Variable<int>(impedanceOhm.value);
    }
    if (rawHex.present) {
      map['raw_hex'] = Variable<String>(rawHex.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawMeasurementsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('timestamp: $timestamp, ')
          ..write('weightKg: $weightKg, ')
          ..write('impedanceOhm: $impedanceOhm, ')
          ..write('rawHex: $rawHex')
          ..write(')'))
        .toString();
  }
}

class $CalculatedMetricsTable extends CalculatedMetrics
    with TableInfo<$CalculatedMetricsTable, CalculatedMetric> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CalculatedMetricsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _measurementIdMeta = const VerificationMeta(
    'measurementId',
  );
  @override
  late final GeneratedColumn<int> measurementId = GeneratedColumn<int>(
    'measurement_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES raw_measurements (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bmiMeta = const VerificationMeta('bmi');
  @override
  late final GeneratedColumn<double> bmi = GeneratedColumn<double>(
    'bmi',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyFatPctMeta = const VerificationMeta(
    'bodyFatPct',
  );
  @override
  late final GeneratedColumn<double> bodyFatPct = GeneratedColumn<double>(
    'body_fat_pct',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _muscleMassKgMeta = const VerificationMeta(
    'muscleMassKg',
  );
  @override
  late final GeneratedColumn<double> muscleMassKg = GeneratedColumn<double>(
    'muscle_mass_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _waterPctMeta = const VerificationMeta(
    'waterPct',
  );
  @override
  late final GeneratedColumn<double> waterPct = GeneratedColumn<double>(
    'water_pct',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _visceralFatMeta = const VerificationMeta(
    'visceralFat',
  );
  @override
  late final GeneratedColumn<double> visceralFat = GeneratedColumn<double>(
    'visceral_fat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _boneMassKgMeta = const VerificationMeta(
    'boneMassKg',
  );
  @override
  late final GeneratedColumn<double> boneMassKg = GeneratedColumn<double>(
    'bone_mass_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bmrKcalMeta = const VerificationMeta(
    'bmrKcal',
  );
  @override
  late final GeneratedColumn<double> bmrKcal = GeneratedColumn<double>(
    'bmr_kcal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    measurementId,
    bmi,
    bodyFatPct,
    muscleMassKg,
    waterPct,
    visceralFat,
    boneMassKg,
    bmrKcal,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'calculated_metrics';
  @override
  VerificationContext validateIntegrity(
    Insertable<CalculatedMetric> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('measurement_id')) {
      context.handle(
        _measurementIdMeta,
        measurementId.isAcceptableOrUnknown(
          data['measurement_id']!,
          _measurementIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_measurementIdMeta);
    }
    if (data.containsKey('bmi')) {
      context.handle(
        _bmiMeta,
        bmi.isAcceptableOrUnknown(data['bmi']!, _bmiMeta),
      );
    } else if (isInserting) {
      context.missing(_bmiMeta);
    }
    if (data.containsKey('body_fat_pct')) {
      context.handle(
        _bodyFatPctMeta,
        bodyFatPct.isAcceptableOrUnknown(
          data['body_fat_pct']!,
          _bodyFatPctMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bodyFatPctMeta);
    }
    if (data.containsKey('muscle_mass_kg')) {
      context.handle(
        _muscleMassKgMeta,
        muscleMassKg.isAcceptableOrUnknown(
          data['muscle_mass_kg']!,
          _muscleMassKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_muscleMassKgMeta);
    }
    if (data.containsKey('water_pct')) {
      context.handle(
        _waterPctMeta,
        waterPct.isAcceptableOrUnknown(data['water_pct']!, _waterPctMeta),
      );
    } else if (isInserting) {
      context.missing(_waterPctMeta);
    }
    if (data.containsKey('visceral_fat')) {
      context.handle(
        _visceralFatMeta,
        visceralFat.isAcceptableOrUnknown(
          data['visceral_fat']!,
          _visceralFatMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_visceralFatMeta);
    }
    if (data.containsKey('bone_mass_kg')) {
      context.handle(
        _boneMassKgMeta,
        boneMassKg.isAcceptableOrUnknown(
          data['bone_mass_kg']!,
          _boneMassKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_boneMassKgMeta);
    }
    if (data.containsKey('bmr_kcal')) {
      context.handle(
        _bmrKcalMeta,
        bmrKcal.isAcceptableOrUnknown(data['bmr_kcal']!, _bmrKcalMeta),
      );
    } else if (isInserting) {
      context.missing(_bmrKcalMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CalculatedMetric map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CalculatedMetric(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      measurementId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}measurement_id'],
      )!,
      bmi: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bmi'],
      )!,
      bodyFatPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}body_fat_pct'],
      )!,
      muscleMassKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}muscle_mass_kg'],
      )!,
      waterPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}water_pct'],
      )!,
      visceralFat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}visceral_fat'],
      )!,
      boneMassKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bone_mass_kg'],
      )!,
      bmrKcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bmr_kcal'],
      )!,
    );
  }

  @override
  $CalculatedMetricsTable createAlias(String alias) {
    return $CalculatedMetricsTable(attachedDatabase, alias);
  }
}

class CalculatedMetric extends DataClass
    implements Insertable<CalculatedMetric> {
  final int id;
  final int measurementId;
  final double bmi;
  final double bodyFatPct;
  final double muscleMassKg;
  final double waterPct;
  final double visceralFat;
  final double boneMassKg;
  final double bmrKcal;
  const CalculatedMetric({
    required this.id,
    required this.measurementId,
    required this.bmi,
    required this.bodyFatPct,
    required this.muscleMassKg,
    required this.waterPct,
    required this.visceralFat,
    required this.boneMassKg,
    required this.bmrKcal,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['measurement_id'] = Variable<int>(measurementId);
    map['bmi'] = Variable<double>(bmi);
    map['body_fat_pct'] = Variable<double>(bodyFatPct);
    map['muscle_mass_kg'] = Variable<double>(muscleMassKg);
    map['water_pct'] = Variable<double>(waterPct);
    map['visceral_fat'] = Variable<double>(visceralFat);
    map['bone_mass_kg'] = Variable<double>(boneMassKg);
    map['bmr_kcal'] = Variable<double>(bmrKcal);
    return map;
  }

  CalculatedMetricsCompanion toCompanion(bool nullToAbsent) {
    return CalculatedMetricsCompanion(
      id: Value(id),
      measurementId: Value(measurementId),
      bmi: Value(bmi),
      bodyFatPct: Value(bodyFatPct),
      muscleMassKg: Value(muscleMassKg),
      waterPct: Value(waterPct),
      visceralFat: Value(visceralFat),
      boneMassKg: Value(boneMassKg),
      bmrKcal: Value(bmrKcal),
    );
  }

  factory CalculatedMetric.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CalculatedMetric(
      id: serializer.fromJson<int>(json['id']),
      measurementId: serializer.fromJson<int>(json['measurementId']),
      bmi: serializer.fromJson<double>(json['bmi']),
      bodyFatPct: serializer.fromJson<double>(json['bodyFatPct']),
      muscleMassKg: serializer.fromJson<double>(json['muscleMassKg']),
      waterPct: serializer.fromJson<double>(json['waterPct']),
      visceralFat: serializer.fromJson<double>(json['visceralFat']),
      boneMassKg: serializer.fromJson<double>(json['boneMassKg']),
      bmrKcal: serializer.fromJson<double>(json['bmrKcal']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'measurementId': serializer.toJson<int>(measurementId),
      'bmi': serializer.toJson<double>(bmi),
      'bodyFatPct': serializer.toJson<double>(bodyFatPct),
      'muscleMassKg': serializer.toJson<double>(muscleMassKg),
      'waterPct': serializer.toJson<double>(waterPct),
      'visceralFat': serializer.toJson<double>(visceralFat),
      'boneMassKg': serializer.toJson<double>(boneMassKg),
      'bmrKcal': serializer.toJson<double>(bmrKcal),
    };
  }

  CalculatedMetric copyWith({
    int? id,
    int? measurementId,
    double? bmi,
    double? bodyFatPct,
    double? muscleMassKg,
    double? waterPct,
    double? visceralFat,
    double? boneMassKg,
    double? bmrKcal,
  }) => CalculatedMetric(
    id: id ?? this.id,
    measurementId: measurementId ?? this.measurementId,
    bmi: bmi ?? this.bmi,
    bodyFatPct: bodyFatPct ?? this.bodyFatPct,
    muscleMassKg: muscleMassKg ?? this.muscleMassKg,
    waterPct: waterPct ?? this.waterPct,
    visceralFat: visceralFat ?? this.visceralFat,
    boneMassKg: boneMassKg ?? this.boneMassKg,
    bmrKcal: bmrKcal ?? this.bmrKcal,
  );
  CalculatedMetric copyWithCompanion(CalculatedMetricsCompanion data) {
    return CalculatedMetric(
      id: data.id.present ? data.id.value : this.id,
      measurementId: data.measurementId.present
          ? data.measurementId.value
          : this.measurementId,
      bmi: data.bmi.present ? data.bmi.value : this.bmi,
      bodyFatPct: data.bodyFatPct.present
          ? data.bodyFatPct.value
          : this.bodyFatPct,
      muscleMassKg: data.muscleMassKg.present
          ? data.muscleMassKg.value
          : this.muscleMassKg,
      waterPct: data.waterPct.present ? data.waterPct.value : this.waterPct,
      visceralFat: data.visceralFat.present
          ? data.visceralFat.value
          : this.visceralFat,
      boneMassKg: data.boneMassKg.present
          ? data.boneMassKg.value
          : this.boneMassKg,
      bmrKcal: data.bmrKcal.present ? data.bmrKcal.value : this.bmrKcal,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CalculatedMetric(')
          ..write('id: $id, ')
          ..write('measurementId: $measurementId, ')
          ..write('bmi: $bmi, ')
          ..write('bodyFatPct: $bodyFatPct, ')
          ..write('muscleMassKg: $muscleMassKg, ')
          ..write('waterPct: $waterPct, ')
          ..write('visceralFat: $visceralFat, ')
          ..write('boneMassKg: $boneMassKg, ')
          ..write('bmrKcal: $bmrKcal')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    measurementId,
    bmi,
    bodyFatPct,
    muscleMassKg,
    waterPct,
    visceralFat,
    boneMassKg,
    bmrKcal,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CalculatedMetric &&
          other.id == this.id &&
          other.measurementId == this.measurementId &&
          other.bmi == this.bmi &&
          other.bodyFatPct == this.bodyFatPct &&
          other.muscleMassKg == this.muscleMassKg &&
          other.waterPct == this.waterPct &&
          other.visceralFat == this.visceralFat &&
          other.boneMassKg == this.boneMassKg &&
          other.bmrKcal == this.bmrKcal);
}

class CalculatedMetricsCompanion extends UpdateCompanion<CalculatedMetric> {
  final Value<int> id;
  final Value<int> measurementId;
  final Value<double> bmi;
  final Value<double> bodyFatPct;
  final Value<double> muscleMassKg;
  final Value<double> waterPct;
  final Value<double> visceralFat;
  final Value<double> boneMassKg;
  final Value<double> bmrKcal;
  const CalculatedMetricsCompanion({
    this.id = const Value.absent(),
    this.measurementId = const Value.absent(),
    this.bmi = const Value.absent(),
    this.bodyFatPct = const Value.absent(),
    this.muscleMassKg = const Value.absent(),
    this.waterPct = const Value.absent(),
    this.visceralFat = const Value.absent(),
    this.boneMassKg = const Value.absent(),
    this.bmrKcal = const Value.absent(),
  });
  CalculatedMetricsCompanion.insert({
    this.id = const Value.absent(),
    required int measurementId,
    required double bmi,
    required double bodyFatPct,
    required double muscleMassKg,
    required double waterPct,
    required double visceralFat,
    required double boneMassKg,
    required double bmrKcal,
  }) : measurementId = Value(measurementId),
       bmi = Value(bmi),
       bodyFatPct = Value(bodyFatPct),
       muscleMassKg = Value(muscleMassKg),
       waterPct = Value(waterPct),
       visceralFat = Value(visceralFat),
       boneMassKg = Value(boneMassKg),
       bmrKcal = Value(bmrKcal);
  static Insertable<CalculatedMetric> custom({
    Expression<int>? id,
    Expression<int>? measurementId,
    Expression<double>? bmi,
    Expression<double>? bodyFatPct,
    Expression<double>? muscleMassKg,
    Expression<double>? waterPct,
    Expression<double>? visceralFat,
    Expression<double>? boneMassKg,
    Expression<double>? bmrKcal,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (measurementId != null) 'measurement_id': measurementId,
      if (bmi != null) 'bmi': bmi,
      if (bodyFatPct != null) 'body_fat_pct': bodyFatPct,
      if (muscleMassKg != null) 'muscle_mass_kg': muscleMassKg,
      if (waterPct != null) 'water_pct': waterPct,
      if (visceralFat != null) 'visceral_fat': visceralFat,
      if (boneMassKg != null) 'bone_mass_kg': boneMassKg,
      if (bmrKcal != null) 'bmr_kcal': bmrKcal,
    });
  }

  CalculatedMetricsCompanion copyWith({
    Value<int>? id,
    Value<int>? measurementId,
    Value<double>? bmi,
    Value<double>? bodyFatPct,
    Value<double>? muscleMassKg,
    Value<double>? waterPct,
    Value<double>? visceralFat,
    Value<double>? boneMassKg,
    Value<double>? bmrKcal,
  }) {
    return CalculatedMetricsCompanion(
      id: id ?? this.id,
      measurementId: measurementId ?? this.measurementId,
      bmi: bmi ?? this.bmi,
      bodyFatPct: bodyFatPct ?? this.bodyFatPct,
      muscleMassKg: muscleMassKg ?? this.muscleMassKg,
      waterPct: waterPct ?? this.waterPct,
      visceralFat: visceralFat ?? this.visceralFat,
      boneMassKg: boneMassKg ?? this.boneMassKg,
      bmrKcal: bmrKcal ?? this.bmrKcal,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (measurementId.present) {
      map['measurement_id'] = Variable<int>(measurementId.value);
    }
    if (bmi.present) {
      map['bmi'] = Variable<double>(bmi.value);
    }
    if (bodyFatPct.present) {
      map['body_fat_pct'] = Variable<double>(bodyFatPct.value);
    }
    if (muscleMassKg.present) {
      map['muscle_mass_kg'] = Variable<double>(muscleMassKg.value);
    }
    if (waterPct.present) {
      map['water_pct'] = Variable<double>(waterPct.value);
    }
    if (visceralFat.present) {
      map['visceral_fat'] = Variable<double>(visceralFat.value);
    }
    if (boneMassKg.present) {
      map['bone_mass_kg'] = Variable<double>(boneMassKg.value);
    }
    if (bmrKcal.present) {
      map['bmr_kcal'] = Variable<double>(bmrKcal.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CalculatedMetricsCompanion(')
          ..write('id: $id, ')
          ..write('measurementId: $measurementId, ')
          ..write('bmi: $bmi, ')
          ..write('bodyFatPct: $bodyFatPct, ')
          ..write('muscleMassKg: $muscleMassKg, ')
          ..write('waterPct: $waterPct, ')
          ..write('visceralFat: $visceralFat, ')
          ..write('boneMassKg: $boneMassKg, ')
          ..write('bmrKcal: $bmrKcal')
          ..write(')'))
        .toString();
  }
}

class $WeeklyStatsTable extends WeeklyStats
    with TableInfo<$WeeklyStatsTable, WeeklyStat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeeklyStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _periodStartMeta = const VerificationMeta(
    'periodStart',
  );
  @override
  late final GeneratedColumn<DateTime> periodStart = GeneratedColumn<DateTime>(
    'period_start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _avgWeightKgMeta = const VerificationMeta(
    'avgWeightKg',
  );
  @override
  late final GeneratedColumn<double> avgWeightKg = GeneratedColumn<double>(
    'avg_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minWeightKgMeta = const VerificationMeta(
    'minWeightKg',
  );
  @override
  late final GeneratedColumn<double> minWeightKg = GeneratedColumn<double>(
    'min_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxWeightKgMeta = const VerificationMeta(
    'maxWeightKg',
  );
  @override
  late final GeneratedColumn<double> maxWeightKg = GeneratedColumn<double>(
    'max_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _medianWeightKgMeta = const VerificationMeta(
    'medianWeightKg',
  );
  @override
  late final GeneratedColumn<double> medianWeightKg = GeneratedColumn<double>(
    'median_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deltaFromPrevWeekKgMeta =
      const VerificationMeta('deltaFromPrevWeekKg');
  @override
  late final GeneratedColumn<double> deltaFromPrevWeekKg =
      GeneratedColumn<double>(
        'delta_from_prev_week_kg',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _avgBodyFatPctMeta = const VerificationMeta(
    'avgBodyFatPct',
  );
  @override
  late final GeneratedColumn<double> avgBodyFatPct = GeneratedColumn<double>(
    'avg_body_fat_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _avgMuscleMassKgMeta = const VerificationMeta(
    'avgMuscleMassKg',
  );
  @override
  late final GeneratedColumn<double> avgMuscleMassKg = GeneratedColumn<double>(
    'avg_muscle_mass_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _measurementCountMeta = const VerificationMeta(
    'measurementCount',
  );
  @override
  late final GeneratedColumn<int> measurementCount = GeneratedColumn<int>(
    'measurement_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    periodStart,
    avgWeightKg,
    minWeightKg,
    maxWeightKg,
    medianWeightKg,
    deltaFromPrevWeekKg,
    avgBodyFatPct,
    avgMuscleMassKg,
    measurementCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'weekly_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeeklyStat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('period_start')) {
      context.handle(
        _periodStartMeta,
        periodStart.isAcceptableOrUnknown(
          data['period_start']!,
          _periodStartMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodStartMeta);
    }
    if (data.containsKey('avg_weight_kg')) {
      context.handle(
        _avgWeightKgMeta,
        avgWeightKg.isAcceptableOrUnknown(
          data['avg_weight_kg']!,
          _avgWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_avgWeightKgMeta);
    }
    if (data.containsKey('min_weight_kg')) {
      context.handle(
        _minWeightKgMeta,
        minWeightKg.isAcceptableOrUnknown(
          data['min_weight_kg']!,
          _minWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_minWeightKgMeta);
    }
    if (data.containsKey('max_weight_kg')) {
      context.handle(
        _maxWeightKgMeta,
        maxWeightKg.isAcceptableOrUnknown(
          data['max_weight_kg']!,
          _maxWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maxWeightKgMeta);
    }
    if (data.containsKey('median_weight_kg')) {
      context.handle(
        _medianWeightKgMeta,
        medianWeightKg.isAcceptableOrUnknown(
          data['median_weight_kg']!,
          _medianWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_medianWeightKgMeta);
    }
    if (data.containsKey('delta_from_prev_week_kg')) {
      context.handle(
        _deltaFromPrevWeekKgMeta,
        deltaFromPrevWeekKg.isAcceptableOrUnknown(
          data['delta_from_prev_week_kg']!,
          _deltaFromPrevWeekKgMeta,
        ),
      );
    }
    if (data.containsKey('avg_body_fat_pct')) {
      context.handle(
        _avgBodyFatPctMeta,
        avgBodyFatPct.isAcceptableOrUnknown(
          data['avg_body_fat_pct']!,
          _avgBodyFatPctMeta,
        ),
      );
    }
    if (data.containsKey('avg_muscle_mass_kg')) {
      context.handle(
        _avgMuscleMassKgMeta,
        avgMuscleMassKg.isAcceptableOrUnknown(
          data['avg_muscle_mass_kg']!,
          _avgMuscleMassKgMeta,
        ),
      );
    }
    if (data.containsKey('measurement_count')) {
      context.handle(
        _measurementCountMeta,
        measurementCount.isAcceptableOrUnknown(
          data['measurement_count']!,
          _measurementCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_measurementCountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId, periodStart},
  ];
  @override
  WeeklyStat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeeklyStat(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      periodStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}period_start'],
      )!,
      avgWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}avg_weight_kg'],
      )!,
      minWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min_weight_kg'],
      )!,
      maxWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_weight_kg'],
      )!,
      medianWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}median_weight_kg'],
      )!,
      deltaFromPrevWeekKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}delta_from_prev_week_kg'],
      ),
      avgBodyFatPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}avg_body_fat_pct'],
      ),
      avgMuscleMassKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}avg_muscle_mass_kg'],
      ),
      measurementCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}measurement_count'],
      )!,
    );
  }

  @override
  $WeeklyStatsTable createAlias(String alias) {
    return $WeeklyStatsTable(attachedDatabase, alias);
  }
}

class WeeklyStat extends DataClass implements Insertable<WeeklyStat> {
  final int id;
  final int userId;
  final DateTime periodStart;
  final double avgWeightKg;
  final double minWeightKg;
  final double maxWeightKg;
  final double medianWeightKg;
  final double? deltaFromPrevWeekKg;
  final double? avgBodyFatPct;
  final double? avgMuscleMassKg;
  final int measurementCount;
  const WeeklyStat({
    required this.id,
    required this.userId,
    required this.periodStart,
    required this.avgWeightKg,
    required this.minWeightKg,
    required this.maxWeightKg,
    required this.medianWeightKg,
    this.deltaFromPrevWeekKg,
    this.avgBodyFatPct,
    this.avgMuscleMassKg,
    required this.measurementCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<int>(userId);
    map['period_start'] = Variable<DateTime>(periodStart);
    map['avg_weight_kg'] = Variable<double>(avgWeightKg);
    map['min_weight_kg'] = Variable<double>(minWeightKg);
    map['max_weight_kg'] = Variable<double>(maxWeightKg);
    map['median_weight_kg'] = Variable<double>(medianWeightKg);
    if (!nullToAbsent || deltaFromPrevWeekKg != null) {
      map['delta_from_prev_week_kg'] = Variable<double>(deltaFromPrevWeekKg);
    }
    if (!nullToAbsent || avgBodyFatPct != null) {
      map['avg_body_fat_pct'] = Variable<double>(avgBodyFatPct);
    }
    if (!nullToAbsent || avgMuscleMassKg != null) {
      map['avg_muscle_mass_kg'] = Variable<double>(avgMuscleMassKg);
    }
    map['measurement_count'] = Variable<int>(measurementCount);
    return map;
  }

  WeeklyStatsCompanion toCompanion(bool nullToAbsent) {
    return WeeklyStatsCompanion(
      id: Value(id),
      userId: Value(userId),
      periodStart: Value(periodStart),
      avgWeightKg: Value(avgWeightKg),
      minWeightKg: Value(minWeightKg),
      maxWeightKg: Value(maxWeightKg),
      medianWeightKg: Value(medianWeightKg),
      deltaFromPrevWeekKg: deltaFromPrevWeekKg == null && nullToAbsent
          ? const Value.absent()
          : Value(deltaFromPrevWeekKg),
      avgBodyFatPct: avgBodyFatPct == null && nullToAbsent
          ? const Value.absent()
          : Value(avgBodyFatPct),
      avgMuscleMassKg: avgMuscleMassKg == null && nullToAbsent
          ? const Value.absent()
          : Value(avgMuscleMassKg),
      measurementCount: Value(measurementCount),
    );
  }

  factory WeeklyStat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeeklyStat(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<int>(json['userId']),
      periodStart: serializer.fromJson<DateTime>(json['periodStart']),
      avgWeightKg: serializer.fromJson<double>(json['avgWeightKg']),
      minWeightKg: serializer.fromJson<double>(json['minWeightKg']),
      maxWeightKg: serializer.fromJson<double>(json['maxWeightKg']),
      medianWeightKg: serializer.fromJson<double>(json['medianWeightKg']),
      deltaFromPrevWeekKg: serializer.fromJson<double?>(
        json['deltaFromPrevWeekKg'],
      ),
      avgBodyFatPct: serializer.fromJson<double?>(json['avgBodyFatPct']),
      avgMuscleMassKg: serializer.fromJson<double?>(json['avgMuscleMassKg']),
      measurementCount: serializer.fromJson<int>(json['measurementCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<int>(userId),
      'periodStart': serializer.toJson<DateTime>(periodStart),
      'avgWeightKg': serializer.toJson<double>(avgWeightKg),
      'minWeightKg': serializer.toJson<double>(minWeightKg),
      'maxWeightKg': serializer.toJson<double>(maxWeightKg),
      'medianWeightKg': serializer.toJson<double>(medianWeightKg),
      'deltaFromPrevWeekKg': serializer.toJson<double?>(deltaFromPrevWeekKg),
      'avgBodyFatPct': serializer.toJson<double?>(avgBodyFatPct),
      'avgMuscleMassKg': serializer.toJson<double?>(avgMuscleMassKg),
      'measurementCount': serializer.toJson<int>(measurementCount),
    };
  }

  WeeklyStat copyWith({
    int? id,
    int? userId,
    DateTime? periodStart,
    double? avgWeightKg,
    double? minWeightKg,
    double? maxWeightKg,
    double? medianWeightKg,
    Value<double?> deltaFromPrevWeekKg = const Value.absent(),
    Value<double?> avgBodyFatPct = const Value.absent(),
    Value<double?> avgMuscleMassKg = const Value.absent(),
    int? measurementCount,
  }) => WeeklyStat(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    periodStart: periodStart ?? this.periodStart,
    avgWeightKg: avgWeightKg ?? this.avgWeightKg,
    minWeightKg: minWeightKg ?? this.minWeightKg,
    maxWeightKg: maxWeightKg ?? this.maxWeightKg,
    medianWeightKg: medianWeightKg ?? this.medianWeightKg,
    deltaFromPrevWeekKg: deltaFromPrevWeekKg.present
        ? deltaFromPrevWeekKg.value
        : this.deltaFromPrevWeekKg,
    avgBodyFatPct: avgBodyFatPct.present
        ? avgBodyFatPct.value
        : this.avgBodyFatPct,
    avgMuscleMassKg: avgMuscleMassKg.present
        ? avgMuscleMassKg.value
        : this.avgMuscleMassKg,
    measurementCount: measurementCount ?? this.measurementCount,
  );
  WeeklyStat copyWithCompanion(WeeklyStatsCompanion data) {
    return WeeklyStat(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      avgWeightKg: data.avgWeightKg.present
          ? data.avgWeightKg.value
          : this.avgWeightKg,
      minWeightKg: data.minWeightKg.present
          ? data.minWeightKg.value
          : this.minWeightKg,
      maxWeightKg: data.maxWeightKg.present
          ? data.maxWeightKg.value
          : this.maxWeightKg,
      medianWeightKg: data.medianWeightKg.present
          ? data.medianWeightKg.value
          : this.medianWeightKg,
      deltaFromPrevWeekKg: data.deltaFromPrevWeekKg.present
          ? data.deltaFromPrevWeekKg.value
          : this.deltaFromPrevWeekKg,
      avgBodyFatPct: data.avgBodyFatPct.present
          ? data.avgBodyFatPct.value
          : this.avgBodyFatPct,
      avgMuscleMassKg: data.avgMuscleMassKg.present
          ? data.avgMuscleMassKg.value
          : this.avgMuscleMassKg,
      measurementCount: data.measurementCount.present
          ? data.measurementCount.value
          : this.measurementCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeeklyStat(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('periodStart: $periodStart, ')
          ..write('avgWeightKg: $avgWeightKg, ')
          ..write('minWeightKg: $minWeightKg, ')
          ..write('maxWeightKg: $maxWeightKg, ')
          ..write('medianWeightKg: $medianWeightKg, ')
          ..write('deltaFromPrevWeekKg: $deltaFromPrevWeekKg, ')
          ..write('avgBodyFatPct: $avgBodyFatPct, ')
          ..write('avgMuscleMassKg: $avgMuscleMassKg, ')
          ..write('measurementCount: $measurementCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    periodStart,
    avgWeightKg,
    minWeightKg,
    maxWeightKg,
    medianWeightKg,
    deltaFromPrevWeekKg,
    avgBodyFatPct,
    avgMuscleMassKg,
    measurementCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeeklyStat &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.periodStart == this.periodStart &&
          other.avgWeightKg == this.avgWeightKg &&
          other.minWeightKg == this.minWeightKg &&
          other.maxWeightKg == this.maxWeightKg &&
          other.medianWeightKg == this.medianWeightKg &&
          other.deltaFromPrevWeekKg == this.deltaFromPrevWeekKg &&
          other.avgBodyFatPct == this.avgBodyFatPct &&
          other.avgMuscleMassKg == this.avgMuscleMassKg &&
          other.measurementCount == this.measurementCount);
}

class WeeklyStatsCompanion extends UpdateCompanion<WeeklyStat> {
  final Value<int> id;
  final Value<int> userId;
  final Value<DateTime> periodStart;
  final Value<double> avgWeightKg;
  final Value<double> minWeightKg;
  final Value<double> maxWeightKg;
  final Value<double> medianWeightKg;
  final Value<double?> deltaFromPrevWeekKg;
  final Value<double?> avgBodyFatPct;
  final Value<double?> avgMuscleMassKg;
  final Value<int> measurementCount;
  const WeeklyStatsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.avgWeightKg = const Value.absent(),
    this.minWeightKg = const Value.absent(),
    this.maxWeightKg = const Value.absent(),
    this.medianWeightKg = const Value.absent(),
    this.deltaFromPrevWeekKg = const Value.absent(),
    this.avgBodyFatPct = const Value.absent(),
    this.avgMuscleMassKg = const Value.absent(),
    this.measurementCount = const Value.absent(),
  });
  WeeklyStatsCompanion.insert({
    this.id = const Value.absent(),
    required int userId,
    required DateTime periodStart,
    required double avgWeightKg,
    required double minWeightKg,
    required double maxWeightKg,
    required double medianWeightKg,
    this.deltaFromPrevWeekKg = const Value.absent(),
    this.avgBodyFatPct = const Value.absent(),
    this.avgMuscleMassKg = const Value.absent(),
    required int measurementCount,
  }) : userId = Value(userId),
       periodStart = Value(periodStart),
       avgWeightKg = Value(avgWeightKg),
       minWeightKg = Value(minWeightKg),
       maxWeightKg = Value(maxWeightKg),
       medianWeightKg = Value(medianWeightKg),
       measurementCount = Value(measurementCount);
  static Insertable<WeeklyStat> custom({
    Expression<int>? id,
    Expression<int>? userId,
    Expression<DateTime>? periodStart,
    Expression<double>? avgWeightKg,
    Expression<double>? minWeightKg,
    Expression<double>? maxWeightKg,
    Expression<double>? medianWeightKg,
    Expression<double>? deltaFromPrevWeekKg,
    Expression<double>? avgBodyFatPct,
    Expression<double>? avgMuscleMassKg,
    Expression<int>? measurementCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (periodStart != null) 'period_start': periodStart,
      if (avgWeightKg != null) 'avg_weight_kg': avgWeightKg,
      if (minWeightKg != null) 'min_weight_kg': minWeightKg,
      if (maxWeightKg != null) 'max_weight_kg': maxWeightKg,
      if (medianWeightKg != null) 'median_weight_kg': medianWeightKg,
      if (deltaFromPrevWeekKg != null)
        'delta_from_prev_week_kg': deltaFromPrevWeekKg,
      if (avgBodyFatPct != null) 'avg_body_fat_pct': avgBodyFatPct,
      if (avgMuscleMassKg != null) 'avg_muscle_mass_kg': avgMuscleMassKg,
      if (measurementCount != null) 'measurement_count': measurementCount,
    });
  }

  WeeklyStatsCompanion copyWith({
    Value<int>? id,
    Value<int>? userId,
    Value<DateTime>? periodStart,
    Value<double>? avgWeightKg,
    Value<double>? minWeightKg,
    Value<double>? maxWeightKg,
    Value<double>? medianWeightKg,
    Value<double?>? deltaFromPrevWeekKg,
    Value<double?>? avgBodyFatPct,
    Value<double?>? avgMuscleMassKg,
    Value<int>? measurementCount,
  }) {
    return WeeklyStatsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      periodStart: periodStart ?? this.periodStart,
      avgWeightKg: avgWeightKg ?? this.avgWeightKg,
      minWeightKg: minWeightKg ?? this.minWeightKg,
      maxWeightKg: maxWeightKg ?? this.maxWeightKg,
      medianWeightKg: medianWeightKg ?? this.medianWeightKg,
      deltaFromPrevWeekKg: deltaFromPrevWeekKg ?? this.deltaFromPrevWeekKg,
      avgBodyFatPct: avgBodyFatPct ?? this.avgBodyFatPct,
      avgMuscleMassKg: avgMuscleMassKg ?? this.avgMuscleMassKg,
      measurementCount: measurementCount ?? this.measurementCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (periodStart.present) {
      map['period_start'] = Variable<DateTime>(periodStart.value);
    }
    if (avgWeightKg.present) {
      map['avg_weight_kg'] = Variable<double>(avgWeightKg.value);
    }
    if (minWeightKg.present) {
      map['min_weight_kg'] = Variable<double>(minWeightKg.value);
    }
    if (maxWeightKg.present) {
      map['max_weight_kg'] = Variable<double>(maxWeightKg.value);
    }
    if (medianWeightKg.present) {
      map['median_weight_kg'] = Variable<double>(medianWeightKg.value);
    }
    if (deltaFromPrevWeekKg.present) {
      map['delta_from_prev_week_kg'] = Variable<double>(
        deltaFromPrevWeekKg.value,
      );
    }
    if (avgBodyFatPct.present) {
      map['avg_body_fat_pct'] = Variable<double>(avgBodyFatPct.value);
    }
    if (avgMuscleMassKg.present) {
      map['avg_muscle_mass_kg'] = Variable<double>(avgMuscleMassKg.value);
    }
    if (measurementCount.present) {
      map['measurement_count'] = Variable<int>(measurementCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeeklyStatsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('periodStart: $periodStart, ')
          ..write('avgWeightKg: $avgWeightKg, ')
          ..write('minWeightKg: $minWeightKg, ')
          ..write('maxWeightKg: $maxWeightKg, ')
          ..write('medianWeightKg: $medianWeightKg, ')
          ..write('deltaFromPrevWeekKg: $deltaFromPrevWeekKg, ')
          ..write('avgBodyFatPct: $avgBodyFatPct, ')
          ..write('avgMuscleMassKg: $avgMuscleMassKg, ')
          ..write('measurementCount: $measurementCount')
          ..write(')'))
        .toString();
  }
}

class $MonthlyStatsTable extends MonthlyStats
    with TableInfo<$MonthlyStatsTable, MonthlyStat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MonthlyStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _periodStartMeta = const VerificationMeta(
    'periodStart',
  );
  @override
  late final GeneratedColumn<DateTime> periodStart = GeneratedColumn<DateTime>(
    'period_start',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _avgWeightKgMeta = const VerificationMeta(
    'avgWeightKg',
  );
  @override
  late final GeneratedColumn<double> avgWeightKg = GeneratedColumn<double>(
    'avg_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minWeightKgMeta = const VerificationMeta(
    'minWeightKg',
  );
  @override
  late final GeneratedColumn<double> minWeightKg = GeneratedColumn<double>(
    'min_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maxWeightKgMeta = const VerificationMeta(
    'maxWeightKg',
  );
  @override
  late final GeneratedColumn<double> maxWeightKg = GeneratedColumn<double>(
    'max_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _medianWeightKgMeta = const VerificationMeta(
    'medianWeightKg',
  );
  @override
  late final GeneratedColumn<double> medianWeightKg = GeneratedColumn<double>(
    'median_weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deltaFromPrevMonthKgMeta =
      const VerificationMeta('deltaFromPrevMonthKg');
  @override
  late final GeneratedColumn<double> deltaFromPrevMonthKg =
      GeneratedColumn<double>(
        'delta_from_prev_month_kg',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _fatChangeKgMeta = const VerificationMeta(
    'fatChangeKg',
  );
  @override
  late final GeneratedColumn<double> fatChangeKg = GeneratedColumn<double>(
    'fat_change_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _muscleChangeKgMeta = const VerificationMeta(
    'muscleChangeKg',
  );
  @override
  late final GeneratedColumn<double> muscleChangeKg = GeneratedColumn<double>(
    'muscle_change_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalAchievementPctMeta =
      const VerificationMeta('goalAchievementPct');
  @override
  late final GeneratedColumn<double> goalAchievementPct =
      GeneratedColumn<double>(
        'goal_achievement_pct',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _measurementCountMeta = const VerificationMeta(
    'measurementCount',
  );
  @override
  late final GeneratedColumn<int> measurementCount = GeneratedColumn<int>(
    'measurement_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    periodStart,
    avgWeightKg,
    minWeightKg,
    maxWeightKg,
    medianWeightKg,
    deltaFromPrevMonthKg,
    fatChangeKg,
    muscleChangeKg,
    goalAchievementPct,
    measurementCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'monthly_stats';
  @override
  VerificationContext validateIntegrity(
    Insertable<MonthlyStat> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('period_start')) {
      context.handle(
        _periodStartMeta,
        periodStart.isAcceptableOrUnknown(
          data['period_start']!,
          _periodStartMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodStartMeta);
    }
    if (data.containsKey('avg_weight_kg')) {
      context.handle(
        _avgWeightKgMeta,
        avgWeightKg.isAcceptableOrUnknown(
          data['avg_weight_kg']!,
          _avgWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_avgWeightKgMeta);
    }
    if (data.containsKey('min_weight_kg')) {
      context.handle(
        _minWeightKgMeta,
        minWeightKg.isAcceptableOrUnknown(
          data['min_weight_kg']!,
          _minWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_minWeightKgMeta);
    }
    if (data.containsKey('max_weight_kg')) {
      context.handle(
        _maxWeightKgMeta,
        maxWeightKg.isAcceptableOrUnknown(
          data['max_weight_kg']!,
          _maxWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maxWeightKgMeta);
    }
    if (data.containsKey('median_weight_kg')) {
      context.handle(
        _medianWeightKgMeta,
        medianWeightKg.isAcceptableOrUnknown(
          data['median_weight_kg']!,
          _medianWeightKgMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_medianWeightKgMeta);
    }
    if (data.containsKey('delta_from_prev_month_kg')) {
      context.handle(
        _deltaFromPrevMonthKgMeta,
        deltaFromPrevMonthKg.isAcceptableOrUnknown(
          data['delta_from_prev_month_kg']!,
          _deltaFromPrevMonthKgMeta,
        ),
      );
    }
    if (data.containsKey('fat_change_kg')) {
      context.handle(
        _fatChangeKgMeta,
        fatChangeKg.isAcceptableOrUnknown(
          data['fat_change_kg']!,
          _fatChangeKgMeta,
        ),
      );
    }
    if (data.containsKey('muscle_change_kg')) {
      context.handle(
        _muscleChangeKgMeta,
        muscleChangeKg.isAcceptableOrUnknown(
          data['muscle_change_kg']!,
          _muscleChangeKgMeta,
        ),
      );
    }
    if (data.containsKey('goal_achievement_pct')) {
      context.handle(
        _goalAchievementPctMeta,
        goalAchievementPct.isAcceptableOrUnknown(
          data['goal_achievement_pct']!,
          _goalAchievementPctMeta,
        ),
      );
    }
    if (data.containsKey('measurement_count')) {
      context.handle(
        _measurementCountMeta,
        measurementCount.isAcceptableOrUnknown(
          data['measurement_count']!,
          _measurementCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_measurementCountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId, periodStart},
  ];
  @override
  MonthlyStat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MonthlyStat(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      periodStart: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}period_start'],
      )!,
      avgWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}avg_weight_kg'],
      )!,
      minWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}min_weight_kg'],
      )!,
      maxWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}max_weight_kg'],
      )!,
      medianWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}median_weight_kg'],
      )!,
      deltaFromPrevMonthKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}delta_from_prev_month_kg'],
      ),
      fatChangeKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_change_kg'],
      ),
      muscleChangeKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}muscle_change_kg'],
      ),
      goalAchievementPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}goal_achievement_pct'],
      ),
      measurementCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}measurement_count'],
      )!,
    );
  }

  @override
  $MonthlyStatsTable createAlias(String alias) {
    return $MonthlyStatsTable(attachedDatabase, alias);
  }
}

class MonthlyStat extends DataClass implements Insertable<MonthlyStat> {
  final int id;
  final int userId;
  final DateTime periodStart;
  final double avgWeightKg;
  final double minWeightKg;
  final double maxWeightKg;
  final double medianWeightKg;
  final double? deltaFromPrevMonthKg;
  final double? fatChangeKg;
  final double? muscleChangeKg;
  final double? goalAchievementPct;
  final int measurementCount;
  const MonthlyStat({
    required this.id,
    required this.userId,
    required this.periodStart,
    required this.avgWeightKg,
    required this.minWeightKg,
    required this.maxWeightKg,
    required this.medianWeightKg,
    this.deltaFromPrevMonthKg,
    this.fatChangeKg,
    this.muscleChangeKg,
    this.goalAchievementPct,
    required this.measurementCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<int>(userId);
    map['period_start'] = Variable<DateTime>(periodStart);
    map['avg_weight_kg'] = Variable<double>(avgWeightKg);
    map['min_weight_kg'] = Variable<double>(minWeightKg);
    map['max_weight_kg'] = Variable<double>(maxWeightKg);
    map['median_weight_kg'] = Variable<double>(medianWeightKg);
    if (!nullToAbsent || deltaFromPrevMonthKg != null) {
      map['delta_from_prev_month_kg'] = Variable<double>(deltaFromPrevMonthKg);
    }
    if (!nullToAbsent || fatChangeKg != null) {
      map['fat_change_kg'] = Variable<double>(fatChangeKg);
    }
    if (!nullToAbsent || muscleChangeKg != null) {
      map['muscle_change_kg'] = Variable<double>(muscleChangeKg);
    }
    if (!nullToAbsent || goalAchievementPct != null) {
      map['goal_achievement_pct'] = Variable<double>(goalAchievementPct);
    }
    map['measurement_count'] = Variable<int>(measurementCount);
    return map;
  }

  MonthlyStatsCompanion toCompanion(bool nullToAbsent) {
    return MonthlyStatsCompanion(
      id: Value(id),
      userId: Value(userId),
      periodStart: Value(periodStart),
      avgWeightKg: Value(avgWeightKg),
      minWeightKg: Value(minWeightKg),
      maxWeightKg: Value(maxWeightKg),
      medianWeightKg: Value(medianWeightKg),
      deltaFromPrevMonthKg: deltaFromPrevMonthKg == null && nullToAbsent
          ? const Value.absent()
          : Value(deltaFromPrevMonthKg),
      fatChangeKg: fatChangeKg == null && nullToAbsent
          ? const Value.absent()
          : Value(fatChangeKg),
      muscleChangeKg: muscleChangeKg == null && nullToAbsent
          ? const Value.absent()
          : Value(muscleChangeKg),
      goalAchievementPct: goalAchievementPct == null && nullToAbsent
          ? const Value.absent()
          : Value(goalAchievementPct),
      measurementCount: Value(measurementCount),
    );
  }

  factory MonthlyStat.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MonthlyStat(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<int>(json['userId']),
      periodStart: serializer.fromJson<DateTime>(json['periodStart']),
      avgWeightKg: serializer.fromJson<double>(json['avgWeightKg']),
      minWeightKg: serializer.fromJson<double>(json['minWeightKg']),
      maxWeightKg: serializer.fromJson<double>(json['maxWeightKg']),
      medianWeightKg: serializer.fromJson<double>(json['medianWeightKg']),
      deltaFromPrevMonthKg: serializer.fromJson<double?>(
        json['deltaFromPrevMonthKg'],
      ),
      fatChangeKg: serializer.fromJson<double?>(json['fatChangeKg']),
      muscleChangeKg: serializer.fromJson<double?>(json['muscleChangeKg']),
      goalAchievementPct: serializer.fromJson<double?>(
        json['goalAchievementPct'],
      ),
      measurementCount: serializer.fromJson<int>(json['measurementCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<int>(userId),
      'periodStart': serializer.toJson<DateTime>(periodStart),
      'avgWeightKg': serializer.toJson<double>(avgWeightKg),
      'minWeightKg': serializer.toJson<double>(minWeightKg),
      'maxWeightKg': serializer.toJson<double>(maxWeightKg),
      'medianWeightKg': serializer.toJson<double>(medianWeightKg),
      'deltaFromPrevMonthKg': serializer.toJson<double?>(deltaFromPrevMonthKg),
      'fatChangeKg': serializer.toJson<double?>(fatChangeKg),
      'muscleChangeKg': serializer.toJson<double?>(muscleChangeKg),
      'goalAchievementPct': serializer.toJson<double?>(goalAchievementPct),
      'measurementCount': serializer.toJson<int>(measurementCount),
    };
  }

  MonthlyStat copyWith({
    int? id,
    int? userId,
    DateTime? periodStart,
    double? avgWeightKg,
    double? minWeightKg,
    double? maxWeightKg,
    double? medianWeightKg,
    Value<double?> deltaFromPrevMonthKg = const Value.absent(),
    Value<double?> fatChangeKg = const Value.absent(),
    Value<double?> muscleChangeKg = const Value.absent(),
    Value<double?> goalAchievementPct = const Value.absent(),
    int? measurementCount,
  }) => MonthlyStat(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    periodStart: periodStart ?? this.periodStart,
    avgWeightKg: avgWeightKg ?? this.avgWeightKg,
    minWeightKg: minWeightKg ?? this.minWeightKg,
    maxWeightKg: maxWeightKg ?? this.maxWeightKg,
    medianWeightKg: medianWeightKg ?? this.medianWeightKg,
    deltaFromPrevMonthKg: deltaFromPrevMonthKg.present
        ? deltaFromPrevMonthKg.value
        : this.deltaFromPrevMonthKg,
    fatChangeKg: fatChangeKg.present ? fatChangeKg.value : this.fatChangeKg,
    muscleChangeKg: muscleChangeKg.present
        ? muscleChangeKg.value
        : this.muscleChangeKg,
    goalAchievementPct: goalAchievementPct.present
        ? goalAchievementPct.value
        : this.goalAchievementPct,
    measurementCount: measurementCount ?? this.measurementCount,
  );
  MonthlyStat copyWithCompanion(MonthlyStatsCompanion data) {
    return MonthlyStat(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      avgWeightKg: data.avgWeightKg.present
          ? data.avgWeightKg.value
          : this.avgWeightKg,
      minWeightKg: data.minWeightKg.present
          ? data.minWeightKg.value
          : this.minWeightKg,
      maxWeightKg: data.maxWeightKg.present
          ? data.maxWeightKg.value
          : this.maxWeightKg,
      medianWeightKg: data.medianWeightKg.present
          ? data.medianWeightKg.value
          : this.medianWeightKg,
      deltaFromPrevMonthKg: data.deltaFromPrevMonthKg.present
          ? data.deltaFromPrevMonthKg.value
          : this.deltaFromPrevMonthKg,
      fatChangeKg: data.fatChangeKg.present
          ? data.fatChangeKg.value
          : this.fatChangeKg,
      muscleChangeKg: data.muscleChangeKg.present
          ? data.muscleChangeKg.value
          : this.muscleChangeKg,
      goalAchievementPct: data.goalAchievementPct.present
          ? data.goalAchievementPct.value
          : this.goalAchievementPct,
      measurementCount: data.measurementCount.present
          ? data.measurementCount.value
          : this.measurementCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MonthlyStat(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('periodStart: $periodStart, ')
          ..write('avgWeightKg: $avgWeightKg, ')
          ..write('minWeightKg: $minWeightKg, ')
          ..write('maxWeightKg: $maxWeightKg, ')
          ..write('medianWeightKg: $medianWeightKg, ')
          ..write('deltaFromPrevMonthKg: $deltaFromPrevMonthKg, ')
          ..write('fatChangeKg: $fatChangeKg, ')
          ..write('muscleChangeKg: $muscleChangeKg, ')
          ..write('goalAchievementPct: $goalAchievementPct, ')
          ..write('measurementCount: $measurementCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    periodStart,
    avgWeightKg,
    minWeightKg,
    maxWeightKg,
    medianWeightKg,
    deltaFromPrevMonthKg,
    fatChangeKg,
    muscleChangeKg,
    goalAchievementPct,
    measurementCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MonthlyStat &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.periodStart == this.periodStart &&
          other.avgWeightKg == this.avgWeightKg &&
          other.minWeightKg == this.minWeightKg &&
          other.maxWeightKg == this.maxWeightKg &&
          other.medianWeightKg == this.medianWeightKg &&
          other.deltaFromPrevMonthKg == this.deltaFromPrevMonthKg &&
          other.fatChangeKg == this.fatChangeKg &&
          other.muscleChangeKg == this.muscleChangeKg &&
          other.goalAchievementPct == this.goalAchievementPct &&
          other.measurementCount == this.measurementCount);
}

class MonthlyStatsCompanion extends UpdateCompanion<MonthlyStat> {
  final Value<int> id;
  final Value<int> userId;
  final Value<DateTime> periodStart;
  final Value<double> avgWeightKg;
  final Value<double> minWeightKg;
  final Value<double> maxWeightKg;
  final Value<double> medianWeightKg;
  final Value<double?> deltaFromPrevMonthKg;
  final Value<double?> fatChangeKg;
  final Value<double?> muscleChangeKg;
  final Value<double?> goalAchievementPct;
  final Value<int> measurementCount;
  const MonthlyStatsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.avgWeightKg = const Value.absent(),
    this.minWeightKg = const Value.absent(),
    this.maxWeightKg = const Value.absent(),
    this.medianWeightKg = const Value.absent(),
    this.deltaFromPrevMonthKg = const Value.absent(),
    this.fatChangeKg = const Value.absent(),
    this.muscleChangeKg = const Value.absent(),
    this.goalAchievementPct = const Value.absent(),
    this.measurementCount = const Value.absent(),
  });
  MonthlyStatsCompanion.insert({
    this.id = const Value.absent(),
    required int userId,
    required DateTime periodStart,
    required double avgWeightKg,
    required double minWeightKg,
    required double maxWeightKg,
    required double medianWeightKg,
    this.deltaFromPrevMonthKg = const Value.absent(),
    this.fatChangeKg = const Value.absent(),
    this.muscleChangeKg = const Value.absent(),
    this.goalAchievementPct = const Value.absent(),
    required int measurementCount,
  }) : userId = Value(userId),
       periodStart = Value(periodStart),
       avgWeightKg = Value(avgWeightKg),
       minWeightKg = Value(minWeightKg),
       maxWeightKg = Value(maxWeightKg),
       medianWeightKg = Value(medianWeightKg),
       measurementCount = Value(measurementCount);
  static Insertable<MonthlyStat> custom({
    Expression<int>? id,
    Expression<int>? userId,
    Expression<DateTime>? periodStart,
    Expression<double>? avgWeightKg,
    Expression<double>? minWeightKg,
    Expression<double>? maxWeightKg,
    Expression<double>? medianWeightKg,
    Expression<double>? deltaFromPrevMonthKg,
    Expression<double>? fatChangeKg,
    Expression<double>? muscleChangeKg,
    Expression<double>? goalAchievementPct,
    Expression<int>? measurementCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (periodStart != null) 'period_start': periodStart,
      if (avgWeightKg != null) 'avg_weight_kg': avgWeightKg,
      if (minWeightKg != null) 'min_weight_kg': minWeightKg,
      if (maxWeightKg != null) 'max_weight_kg': maxWeightKg,
      if (medianWeightKg != null) 'median_weight_kg': medianWeightKg,
      if (deltaFromPrevMonthKg != null)
        'delta_from_prev_month_kg': deltaFromPrevMonthKg,
      if (fatChangeKg != null) 'fat_change_kg': fatChangeKg,
      if (muscleChangeKg != null) 'muscle_change_kg': muscleChangeKg,
      if (goalAchievementPct != null)
        'goal_achievement_pct': goalAchievementPct,
      if (measurementCount != null) 'measurement_count': measurementCount,
    });
  }

  MonthlyStatsCompanion copyWith({
    Value<int>? id,
    Value<int>? userId,
    Value<DateTime>? periodStart,
    Value<double>? avgWeightKg,
    Value<double>? minWeightKg,
    Value<double>? maxWeightKg,
    Value<double>? medianWeightKg,
    Value<double?>? deltaFromPrevMonthKg,
    Value<double?>? fatChangeKg,
    Value<double?>? muscleChangeKg,
    Value<double?>? goalAchievementPct,
    Value<int>? measurementCount,
  }) {
    return MonthlyStatsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      periodStart: periodStart ?? this.periodStart,
      avgWeightKg: avgWeightKg ?? this.avgWeightKg,
      minWeightKg: minWeightKg ?? this.minWeightKg,
      maxWeightKg: maxWeightKg ?? this.maxWeightKg,
      medianWeightKg: medianWeightKg ?? this.medianWeightKg,
      deltaFromPrevMonthKg: deltaFromPrevMonthKg ?? this.deltaFromPrevMonthKg,
      fatChangeKg: fatChangeKg ?? this.fatChangeKg,
      muscleChangeKg: muscleChangeKg ?? this.muscleChangeKg,
      goalAchievementPct: goalAchievementPct ?? this.goalAchievementPct,
      measurementCount: measurementCount ?? this.measurementCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (periodStart.present) {
      map['period_start'] = Variable<DateTime>(periodStart.value);
    }
    if (avgWeightKg.present) {
      map['avg_weight_kg'] = Variable<double>(avgWeightKg.value);
    }
    if (minWeightKg.present) {
      map['min_weight_kg'] = Variable<double>(minWeightKg.value);
    }
    if (maxWeightKg.present) {
      map['max_weight_kg'] = Variable<double>(maxWeightKg.value);
    }
    if (medianWeightKg.present) {
      map['median_weight_kg'] = Variable<double>(medianWeightKg.value);
    }
    if (deltaFromPrevMonthKg.present) {
      map['delta_from_prev_month_kg'] = Variable<double>(
        deltaFromPrevMonthKg.value,
      );
    }
    if (fatChangeKg.present) {
      map['fat_change_kg'] = Variable<double>(fatChangeKg.value);
    }
    if (muscleChangeKg.present) {
      map['muscle_change_kg'] = Variable<double>(muscleChangeKg.value);
    }
    if (goalAchievementPct.present) {
      map['goal_achievement_pct'] = Variable<double>(goalAchievementPct.value);
    }
    if (measurementCount.present) {
      map['measurement_count'] = Variable<int>(measurementCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MonthlyStatsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('periodStart: $periodStart, ')
          ..write('avgWeightKg: $avgWeightKg, ')
          ..write('minWeightKg: $minWeightKg, ')
          ..write('maxWeightKg: $maxWeightKg, ')
          ..write('medianWeightKg: $medianWeightKg, ')
          ..write('deltaFromPrevMonthKg: $deltaFromPrevMonthKg, ')
          ..write('fatChangeKg: $fatChangeKg, ')
          ..write('muscleChangeKg: $muscleChangeKg, ')
          ..write('goalAchievementPct: $goalAchievementPct, ')
          ..write('measurementCount: $measurementCount')
          ..write(')'))
        .toString();
  }
}

class $ScaleConfigsTable extends ScaleConfigs
    with TableInfo<$ScaleConfigsTable, ScaleConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScaleConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('Xiaomi Scale S400'),
  );
  static const VerificationMeta _macAddressMeta = const VerificationMeta(
    'macAddress',
  );
  @override
  late final GeneratedColumn<String> macAddress = GeneratedColumn<String>(
    'mac_address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bindkeyHexMeta = const VerificationMeta(
    'bindkeyHex',
  );
  @override
  late final GeneratedColumn<String> bindkeyHex = GeneratedColumn<String>(
    'bindkey_hex',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    label,
    macAddress,
    bindkeyHex,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scale_configs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScaleConfig> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('mac_address')) {
      context.handle(
        _macAddressMeta,
        macAddress.isAcceptableOrUnknown(data['mac_address']!, _macAddressMeta),
      );
    }
    if (data.containsKey('bindkey_hex')) {
      context.handle(
        _bindkeyHexMeta,
        bindkeyHex.isAcceptableOrUnknown(data['bindkey_hex']!, _bindkeyHexMeta),
      );
    } else if (isInserting) {
      context.missing(_bindkeyHexMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScaleConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScaleConfig(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      macAddress: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mac_address'],
      ),
      bindkeyHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bindkey_hex'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ScaleConfigsTable createAlias(String alias) {
    return $ScaleConfigsTable(attachedDatabase, alias);
  }
}

class ScaleConfig extends DataClass implements Insertable<ScaleConfig> {
  final int id;
  final String label;
  final String? macAddress;
  final String bindkeyHex;
  final DateTime updatedAt;
  const ScaleConfig({
    required this.id,
    required this.label,
    this.macAddress,
    required this.bindkeyHex,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || macAddress != null) {
      map['mac_address'] = Variable<String>(macAddress);
    }
    map['bindkey_hex'] = Variable<String>(bindkeyHex);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ScaleConfigsCompanion toCompanion(bool nullToAbsent) {
    return ScaleConfigsCompanion(
      id: Value(id),
      label: Value(label),
      macAddress: macAddress == null && nullToAbsent
          ? const Value.absent()
          : Value(macAddress),
      bindkeyHex: Value(bindkeyHex),
      updatedAt: Value(updatedAt),
    );
  }

  factory ScaleConfig.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScaleConfig(
      id: serializer.fromJson<int>(json['id']),
      label: serializer.fromJson<String>(json['label']),
      macAddress: serializer.fromJson<String?>(json['macAddress']),
      bindkeyHex: serializer.fromJson<String>(json['bindkeyHex']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'label': serializer.toJson<String>(label),
      'macAddress': serializer.toJson<String?>(macAddress),
      'bindkeyHex': serializer.toJson<String>(bindkeyHex),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ScaleConfig copyWith({
    int? id,
    String? label,
    Value<String?> macAddress = const Value.absent(),
    String? bindkeyHex,
    DateTime? updatedAt,
  }) => ScaleConfig(
    id: id ?? this.id,
    label: label ?? this.label,
    macAddress: macAddress.present ? macAddress.value : this.macAddress,
    bindkeyHex: bindkeyHex ?? this.bindkeyHex,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ScaleConfig copyWithCompanion(ScaleConfigsCompanion data) {
    return ScaleConfig(
      id: data.id.present ? data.id.value : this.id,
      label: data.label.present ? data.label.value : this.label,
      macAddress: data.macAddress.present
          ? data.macAddress.value
          : this.macAddress,
      bindkeyHex: data.bindkeyHex.present
          ? data.bindkeyHex.value
          : this.bindkeyHex,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScaleConfig(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('macAddress: $macAddress, ')
          ..write('bindkeyHex: $bindkeyHex, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, label, macAddress, bindkeyHex, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScaleConfig &&
          other.id == this.id &&
          other.label == this.label &&
          other.macAddress == this.macAddress &&
          other.bindkeyHex == this.bindkeyHex &&
          other.updatedAt == this.updatedAt);
}

class ScaleConfigsCompanion extends UpdateCompanion<ScaleConfig> {
  final Value<int> id;
  final Value<String> label;
  final Value<String?> macAddress;
  final Value<String> bindkeyHex;
  final Value<DateTime> updatedAt;
  const ScaleConfigsCompanion({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.macAddress = const Value.absent(),
    this.bindkeyHex = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ScaleConfigsCompanion.insert({
    this.id = const Value.absent(),
    this.label = const Value.absent(),
    this.macAddress = const Value.absent(),
    required String bindkeyHex,
    required DateTime updatedAt,
  }) : bindkeyHex = Value(bindkeyHex),
       updatedAt = Value(updatedAt);
  static Insertable<ScaleConfig> custom({
    Expression<int>? id,
    Expression<String>? label,
    Expression<String>? macAddress,
    Expression<String>? bindkeyHex,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (label != null) 'label': label,
      if (macAddress != null) 'mac_address': macAddress,
      if (bindkeyHex != null) 'bindkey_hex': bindkeyHex,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ScaleConfigsCompanion copyWith({
    Value<int>? id,
    Value<String>? label,
    Value<String?>? macAddress,
    Value<String>? bindkeyHex,
    Value<DateTime>? updatedAt,
  }) {
    return ScaleConfigsCompanion(
      id: id ?? this.id,
      label: label ?? this.label,
      macAddress: macAddress ?? this.macAddress,
      bindkeyHex: bindkeyHex ?? this.bindkeyHex,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (macAddress.present) {
      map['mac_address'] = Variable<String>(macAddress.value);
    }
    if (bindkeyHex.present) {
      map['bindkey_hex'] = Variable<String>(bindkeyHex.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScaleConfigsCompanion(')
          ..write('id: $id, ')
          ..write('label: $label, ')
          ..write('macAddress: $macAddress, ')
          ..write('bindkeyHex: $bindkeyHex, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _selectedUserIdMeta = const VerificationMeta(
    'selectedUserId',
  );
  @override
  late final GeneratedColumn<int> selectedUserId = GeneratedColumn<int>(
    'selected_user_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _soundEnabledMeta = const VerificationMeta(
    'soundEnabled',
  );
  @override
  late final GeneratedColumn<bool> soundEnabled = GeneratedColumn<bool>(
    'sound_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sound_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant<bool>(true),
  );
  static const VerificationMeta _weightUnitMeta = const VerificationMeta(
    'weightUnit',
  );
  @override
  late final GeneratedColumn<String> weightUnit = GeneratedColumn<String>(
    'weight_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('kg'),
  );
  static const VerificationMeta _themeModeMeta = const VerificationMeta(
    'themeMode',
  );
  @override
  late final GeneratedColumn<String> themeMode = GeneratedColumn<String>(
    'theme_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('system'),
  );
  static const VerificationMeta _localeCodeMeta = const VerificationMeta(
    'localeCode',
  );
  @override
  late final GeneratedColumn<String> localeCode = GeneratedColumn<String>(
    'locale_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('system'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    selectedUserId,
    soundEnabled,
    weightUnit,
    themeMode,
    localeCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('selected_user_id')) {
      context.handle(
        _selectedUserIdMeta,
        selectedUserId.isAcceptableOrUnknown(
          data['selected_user_id']!,
          _selectedUserIdMeta,
        ),
      );
    }
    if (data.containsKey('sound_enabled')) {
      context.handle(
        _soundEnabledMeta,
        soundEnabled.isAcceptableOrUnknown(
          data['sound_enabled']!,
          _soundEnabledMeta,
        ),
      );
    }
    if (data.containsKey('weight_unit')) {
      context.handle(
        _weightUnitMeta,
        weightUnit.isAcceptableOrUnknown(data['weight_unit']!, _weightUnitMeta),
      );
    }
    if (data.containsKey('theme_mode')) {
      context.handle(
        _themeModeMeta,
        themeMode.isAcceptableOrUnknown(data['theme_mode']!, _themeModeMeta),
      );
    }
    if (data.containsKey('locale_code')) {
      context.handle(
        _localeCodeMeta,
        localeCode.isAcceptableOrUnknown(data['locale_code']!, _localeCodeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      selectedUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}selected_user_id'],
      ),
      soundEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sound_enabled'],
      )!,
      weightUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}weight_unit'],
      )!,
      themeMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme_mode'],
      )!,
      localeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale_code'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final int id;
  final int? selectedUserId;
  final bool soundEnabled;
  final String weightUnit;
  final String themeMode;
  final String localeCode;
  const AppSetting({
    required this.id,
    this.selectedUserId,
    required this.soundEnabled,
    required this.weightUnit,
    required this.themeMode,
    required this.localeCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || selectedUserId != null) {
      map['selected_user_id'] = Variable<int>(selectedUserId);
    }
    map['sound_enabled'] = Variable<bool>(soundEnabled);
    map['weight_unit'] = Variable<String>(weightUnit);
    map['theme_mode'] = Variable<String>(themeMode);
    map['locale_code'] = Variable<String>(localeCode);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      selectedUserId: selectedUserId == null && nullToAbsent
          ? const Value.absent()
          : Value(selectedUserId),
      soundEnabled: Value(soundEnabled),
      weightUnit: Value(weightUnit),
      themeMode: Value(themeMode),
      localeCode: Value(localeCode),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      id: serializer.fromJson<int>(json['id']),
      selectedUserId: serializer.fromJson<int?>(json['selectedUserId']),
      soundEnabled: serializer.fromJson<bool>(json['soundEnabled']),
      weightUnit: serializer.fromJson<String>(json['weightUnit']),
      themeMode: serializer.fromJson<String>(json['themeMode']),
      localeCode: serializer.fromJson<String>(json['localeCode']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'selectedUserId': serializer.toJson<int?>(selectedUserId),
      'soundEnabled': serializer.toJson<bool>(soundEnabled),
      'weightUnit': serializer.toJson<String>(weightUnit),
      'themeMode': serializer.toJson<String>(themeMode),
      'localeCode': serializer.toJson<String>(localeCode),
    };
  }

  AppSetting copyWith({
    int? id,
    Value<int?> selectedUserId = const Value.absent(),
    bool? soundEnabled,
    String? weightUnit,
    String? themeMode,
    String? localeCode,
  }) => AppSetting(
    id: id ?? this.id,
    selectedUserId: selectedUserId.present
        ? selectedUserId.value
        : this.selectedUserId,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    weightUnit: weightUnit ?? this.weightUnit,
    themeMode: themeMode ?? this.themeMode,
    localeCode: localeCode ?? this.localeCode,
  );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      id: data.id.present ? data.id.value : this.id,
      selectedUserId: data.selectedUserId.present
          ? data.selectedUserId.value
          : this.selectedUserId,
      soundEnabled: data.soundEnabled.present
          ? data.soundEnabled.value
          : this.soundEnabled,
      weightUnit: data.weightUnit.present
          ? data.weightUnit.value
          : this.weightUnit,
      themeMode: data.themeMode.present ? data.themeMode.value : this.themeMode,
      localeCode: data.localeCode.present
          ? data.localeCode.value
          : this.localeCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('id: $id, ')
          ..write('selectedUserId: $selectedUserId, ')
          ..write('soundEnabled: $soundEnabled, ')
          ..write('weightUnit: $weightUnit, ')
          ..write('themeMode: $themeMode, ')
          ..write('localeCode: $localeCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    selectedUserId,
    soundEnabled,
    weightUnit,
    themeMode,
    localeCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.id == this.id &&
          other.selectedUserId == this.selectedUserId &&
          other.soundEnabled == this.soundEnabled &&
          other.weightUnit == this.weightUnit &&
          other.themeMode == this.themeMode &&
          other.localeCode == this.localeCode);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<int> id;
  final Value<int?> selectedUserId;
  final Value<bool> soundEnabled;
  final Value<String> weightUnit;
  final Value<String> themeMode;
  final Value<String> localeCode;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.selectedUserId = const Value.absent(),
    this.soundEnabled = const Value.absent(),
    this.weightUnit = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.localeCode = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.selectedUserId = const Value.absent(),
    this.soundEnabled = const Value.absent(),
    this.weightUnit = const Value.absent(),
    this.themeMode = const Value.absent(),
    this.localeCode = const Value.absent(),
  });
  static Insertable<AppSetting> custom({
    Expression<int>? id,
    Expression<int>? selectedUserId,
    Expression<bool>? soundEnabled,
    Expression<String>? weightUnit,
    Expression<String>? themeMode,
    Expression<String>? localeCode,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (selectedUserId != null) 'selected_user_id': selectedUserId,
      if (soundEnabled != null) 'sound_enabled': soundEnabled,
      if (weightUnit != null) 'weight_unit': weightUnit,
      if (themeMode != null) 'theme_mode': themeMode,
      if (localeCode != null) 'locale_code': localeCode,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<int?>? selectedUserId,
    Value<bool>? soundEnabled,
    Value<String>? weightUnit,
    Value<String>? themeMode,
    Value<String>? localeCode,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      selectedUserId: selectedUserId ?? this.selectedUserId,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      weightUnit: weightUnit ?? this.weightUnit,
      themeMode: themeMode ?? this.themeMode,
      localeCode: localeCode ?? this.localeCode,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (selectedUserId.present) {
      map['selected_user_id'] = Variable<int>(selectedUserId.value);
    }
    if (soundEnabled.present) {
      map['sound_enabled'] = Variable<bool>(soundEnabled.value);
    }
    if (weightUnit.present) {
      map['weight_unit'] = Variable<String>(weightUnit.value);
    }
    if (themeMode.present) {
      map['theme_mode'] = Variable<String>(themeMode.value);
    }
    if (localeCode.present) {
      map['locale_code'] = Variable<String>(localeCode.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('selectedUserId: $selectedUserId, ')
          ..write('soundEnabled: $soundEnabled, ')
          ..write('weightUnit: $weightUnit, ')
          ..write('themeMode: $themeMode, ')
          ..write('localeCode: $localeCode')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UsersTable users = $UsersTable(this);
  late final $RawMeasurementsTable rawMeasurements = $RawMeasurementsTable(
    this,
  );
  late final $CalculatedMetricsTable calculatedMetrics =
      $CalculatedMetricsTable(this);
  late final $WeeklyStatsTable weeklyStats = $WeeklyStatsTable(this);
  late final $MonthlyStatsTable monthlyStats = $MonthlyStatsTable(this);
  late final $ScaleConfigsTable scaleConfigs = $ScaleConfigsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final Index idxRawUserTimestamp = Index(
    'idx_raw_user_timestamp',
    'CREATE INDEX idx_raw_user_timestamp ON raw_measurements (user_id, timestamp)',
  );
  late final Index idxWeeklyUserPeriod = Index(
    'idx_weekly_user_period',
    'CREATE INDEX idx_weekly_user_period ON weekly_stats (user_id, period_start)',
  );
  late final Index idxMonthlyUserPeriod = Index(
    'idx_monthly_user_period',
    'CREATE INDEX idx_monthly_user_period ON monthly_stats (user_id, period_start)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    users,
    rawMeasurements,
    calculatedMetrics,
    weeklyStats,
    monthlyStats,
    scaleConfigs,
    appSettings,
    idxRawUserTimestamp,
    idxWeeklyUserPeriod,
    idxMonthlyUserPeriod,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'users',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('raw_measurements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'raw_measurements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('calculated_metrics', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'users',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('weekly_stats', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'users',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('monthly_stats', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$UsersTableCreateCompanionBuilder = UsersCompanion Function({
  Value<int> id,
  required String name,
  required String gender,
  required DateTime birthdate,
  required double heightCm,
  required double targetWeightKg,
  Value<String?> avatarPath,
});
typedef $$UsersTableUpdateCompanionBuilder = UsersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> gender,
  Value<DateTime> birthdate,
  Value<double> heightCm,
  Value<double> targetWeightKg,
  Value<String?> avatarPath,
});

final class $$UsersTableReferences
    extends BaseReferences<_$AppDatabase, $UsersTable, User> {
  $$UsersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RawMeasurementsTable, List<RawMeasurement>>
  _rawMeasurementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.rawMeasurements,
    aliasName: 'users__id__raw_measurements__user_id',
  );

  $$RawMeasurementsTableProcessedTableManager get rawMeasurementsRefs {
    final manager = $$RawMeasurementsTableTableManager(
      $_db,
      $_db.rawMeasurements,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _rawMeasurementsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$WeeklyStatsTable, List<WeeklyStat>>
  _weeklyStatsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.weeklyStats,
    aliasName: 'users__id__weekly_stats__user_id',
  );

  $$WeeklyStatsTableProcessedTableManager get weeklyStatsRefs {
    final manager = $$WeeklyStatsTableTableManager(
      $_db,
      $_db.weeklyStats,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_weeklyStatsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MonthlyStatsTable, List<MonthlyStat>>
  _monthlyStatsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.monthlyStats,
    aliasName: 'users__id__monthly_stats__user_id',
  );

  $$MonthlyStatsTableProcessedTableManager get monthlyStatsRefs {
    final manager = $$MonthlyStatsTableTableManager(
      $_db,
      $_db.monthlyStats,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_monthlyStatsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$UsersTableFilterComposer extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get birthdate => $composableBuilder(
    column: $table.birthdate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get targetWeightKg => $composableBuilder(
    column: $table.targetWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> rawMeasurementsRefs(
    Expression<bool> Function($$RawMeasurementsTableFilterComposer f) f,
  ) {
    final $$RawMeasurementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawMeasurements,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMeasurementsTableFilterComposer(
            $db: $db,
            $table: $db.rawMeasurements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> weeklyStatsRefs(
    Expression<bool> Function($$WeeklyStatsTableFilterComposer f) f,
  ) {
    final $$WeeklyStatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.weeklyStats,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeeklyStatsTableFilterComposer(
            $db: $db,
            $table: $db.weeklyStats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> monthlyStatsRefs(
    Expression<bool> Function($$MonthlyStatsTableFilterComposer f) f,
  ) {
    final $$MonthlyStatsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.monthlyStats,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonthlyStatsTableFilterComposer(
            $db: $db,
            $table: $db.monthlyStats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UsersTableOrderingComposer
    extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gender => $composableBuilder(
    column: $table.gender,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get birthdate => $composableBuilder(
    column: $table.birthdate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get heightCm => $composableBuilder(
    column: $table.heightCm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetWeightKg => $composableBuilder(
    column: $table.targetWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UsersTableAnnotationComposer
    extends Composer<_$AppDatabase, $UsersTable> {
  $$UsersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get gender =>
      $composableBuilder(column: $table.gender, builder: (column) => column);

  GeneratedColumn<DateTime> get birthdate =>
      $composableBuilder(column: $table.birthdate, builder: (column) => column);

  GeneratedColumn<double> get heightCm =>
      $composableBuilder(column: $table.heightCm, builder: (column) => column);

  GeneratedColumn<double> get targetWeightKg => $composableBuilder(
    column: $table.targetWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<String> get avatarPath => $composableBuilder(
    column: $table.avatarPath,
    builder: (column) => column,
  );

  Expression<T> rawMeasurementsRefs<T extends Object>(
    Expression<T> Function($$RawMeasurementsTableAnnotationComposer a) f,
  ) {
    final $$RawMeasurementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.rawMeasurements,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMeasurementsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawMeasurements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> weeklyStatsRefs<T extends Object>(
    Expression<T> Function($$WeeklyStatsTableAnnotationComposer a) f,
  ) {
    final $$WeeklyStatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.weeklyStats,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WeeklyStatsTableAnnotationComposer(
            $db: $db,
            $table: $db.weeklyStats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> monthlyStatsRefs<T extends Object>(
    Expression<T> Function($$MonthlyStatsTableAnnotationComposer a) f,
  ) {
    final $$MonthlyStatsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.monthlyStats,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MonthlyStatsTableAnnotationComposer(
            $db: $db,
            $table: $db.monthlyStats,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$UsersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UsersTable,
          User,
          $$UsersTableFilterComposer,
          $$UsersTableOrderingComposer,
          $$UsersTableAnnotationComposer,
          $$UsersTableCreateCompanionBuilder,
          $$UsersTableUpdateCompanionBuilder,
          (User, $$UsersTableReferences),
          User,
          PrefetchHooks Function({
            bool rawMeasurementsRefs,
            bool weeklyStatsRefs,
            bool monthlyStatsRefs,
          })
        > {
  $$UsersTableTableManager(_$AppDatabase db, $UsersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> gender = const Value.absent(),
                Value<DateTime> birthdate = const Value.absent(),
                Value<double> heightCm = const Value.absent(),
                Value<double> targetWeightKg = const Value.absent(),
                Value<String?> avatarPath = const Value.absent(),
              }) => UsersCompanion(
                id: id,
                name: name,
                gender: gender,
                birthdate: birthdate,
                heightCm: heightCm,
                targetWeightKg: targetWeightKg,
                avatarPath: avatarPath,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String gender,
                required DateTime birthdate,
                required double heightCm,
                required double targetWeightKg,
                Value<String?> avatarPath = const Value.absent(),
              }) => UsersCompanion.insert(
                id: id,
                name: name,
                gender: gender,
                birthdate: birthdate,
                heightCm: heightCm,
                targetWeightKg: targetWeightKg,
                avatarPath: avatarPath,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UsersTable, User>(table),
                  $$UsersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                rawMeasurementsRefs = false,
                weeklyStatsRefs = false,
                monthlyStatsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (rawMeasurementsRefs) db.rawMeasurements,
                    if (weeklyStatsRefs) db.weeklyStats,
                    if (monthlyStatsRefs) db.monthlyStats,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (rawMeasurementsRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          RawMeasurement,
                          $RawMeasurementsTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._rawMeasurementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).rawMeasurementsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (weeklyStatsRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          WeeklyStat,
                          $WeeklyStatsTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._weeklyStatsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).weeklyStatsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (monthlyStatsRefs)
                        await $_getPrefetchedDataByColumns<
                          User,
                          $UsersTable,
                          MonthlyStat,
                          $MonthlyStatsTable
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableReferences
                              ._monthlyStatsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableReferences(
                                db,
                                table,
                                p0,
                              ).monthlyStatsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$UsersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UsersTable,
      User,
      $$UsersTableFilterComposer,
      $$UsersTableOrderingComposer,
      $$UsersTableAnnotationComposer,
      $$UsersTableCreateCompanionBuilder,
      $$UsersTableUpdateCompanionBuilder,
      (User, $$UsersTableReferences),
      User,
      PrefetchHooks Function({
        bool rawMeasurementsRefs,
        bool weeklyStatsRefs,
        bool monthlyStatsRefs,
      })
    >;
typedef $$RawMeasurementsTableCreateCompanionBuilder =
    RawMeasurementsCompanion Function({
      Value<int> id,
      required int userId,
      required DateTime timestamp,
      required double weightKg,
      Value<int?> impedanceOhm,
      required String rawHex,
    });
typedef $$RawMeasurementsTableUpdateCompanionBuilder =
    RawMeasurementsCompanion Function({
      Value<int> id,
      Value<int> userId,
      Value<DateTime> timestamp,
      Value<double> weightKg,
      Value<int?> impedanceOhm,
      Value<String> rawHex,
    });

final class $$RawMeasurementsTableReferences
    extends
        BaseReferences<_$AppDatabase, $RawMeasurementsTable, RawMeasurement> {
  $$RawMeasurementsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('raw_measurements__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<int>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$CalculatedMetricsTable, List<CalculatedMetric>>
  _calculatedMetricsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.calculatedMetrics,
        aliasName: 'raw_measurements__id__calculated_metrics__measurement_id',
      );

  $$CalculatedMetricsTableProcessedTableManager get calculatedMetricsRefs {
    final manager = $$CalculatedMetricsTableTableManager(
      $_db,
      $_db.calculatedMetrics,
    ).filter((f) => f.measurementId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _calculatedMetricsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RawMeasurementsTableFilterComposer
    extends Composer<_$AppDatabase, $RawMeasurementsTable> {
  $$RawMeasurementsTableFilterComposer({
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

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get impedanceOhm => $composableBuilder(
    column: $table.impedanceOhm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawHex => $composableBuilder(
    column: $table.rawHex,
    builder: (column) => ColumnFilters(column),
  );

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> calculatedMetricsRefs(
    Expression<bool> Function($$CalculatedMetricsTableFilterComposer f) f,
  ) {
    final $$CalculatedMetricsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.calculatedMetrics,
      getReferencedColumn: (t) => t.measurementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CalculatedMetricsTableFilterComposer(
            $db: $db,
            $table: $db.calculatedMetrics,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RawMeasurementsTableOrderingComposer
    extends Composer<_$AppDatabase, $RawMeasurementsTable> {
  $$RawMeasurementsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get impedanceOhm => $composableBuilder(
    column: $table.impedanceOhm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawHex => $composableBuilder(
    column: $table.rawHex,
    builder: (column) => ColumnOrderings(column),
  );

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RawMeasurementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RawMeasurementsTable> {
  $$RawMeasurementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<int> get impedanceOhm => $composableBuilder(
    column: $table.impedanceOhm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawHex =>
      $composableBuilder(column: $table.rawHex, builder: (column) => column);

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> calculatedMetricsRefs<T extends Object>(
    Expression<T> Function($$CalculatedMetricsTableAnnotationComposer a) f,
  ) {
    final $$CalculatedMetricsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.calculatedMetrics,
          getReferencedColumn: (t) => t.measurementId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$CalculatedMetricsTableAnnotationComposer(
                $db: $db,
                $table: $db.calculatedMetrics,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$RawMeasurementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawMeasurementsTable,
          RawMeasurement,
          $$RawMeasurementsTableFilterComposer,
          $$RawMeasurementsTableOrderingComposer,
          $$RawMeasurementsTableAnnotationComposer,
          $$RawMeasurementsTableCreateCompanionBuilder,
          $$RawMeasurementsTableUpdateCompanionBuilder,
          (RawMeasurement, $$RawMeasurementsTableReferences),
          RawMeasurement,
          PrefetchHooks Function({bool userId, bool calculatedMetricsRefs})
        > {
  $$RawMeasurementsTableTableManager(
    _$AppDatabase db,
    $RawMeasurementsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawMeasurementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawMeasurementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawMeasurementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<double> weightKg = const Value.absent(),
                Value<int?> impedanceOhm = const Value.absent(),
                Value<String> rawHex = const Value.absent(),
              }) => RawMeasurementsCompanion(
                id: id,
                userId: userId,
                timestamp: timestamp,
                weightKg: weightKg,
                impedanceOhm: impedanceOhm,
                rawHex: rawHex,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int userId,
                required DateTime timestamp,
                required double weightKg,
                Value<int?> impedanceOhm = const Value.absent(),
                required String rawHex,
              }) => RawMeasurementsCompanion.insert(
                id: id,
                userId: userId,
                timestamp: timestamp,
                weightKg: weightKg,
                impedanceOhm: impedanceOhm,
                rawHex: rawHex,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RawMeasurementsTable, RawMeasurement>(table),
                  $$RawMeasurementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({userId = false, calculatedMetricsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (calculatedMetricsRefs) db.calculatedMetrics,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (userId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.userId,
                            referencedTable: $$RawMeasurementsTableReferences
                                ._userIdTable(db),
                            referencedColumn: $$RawMeasurementsTableReferences
                                ._userIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (calculatedMetricsRefs)
                        await $_getPrefetchedDataByColumns<
                          RawMeasurement,
                          $RawMeasurementsTable,
                          CalculatedMetric,
                          $CalculatedMetricsTable
                        >(
                          currentTable: table,
                          referencedTable: $$RawMeasurementsTableReferences
                              ._calculatedMetricsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RawMeasurementsTableReferences(
                                db,
                                table,
                                p0,
                              ).calculatedMetricsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'measurement_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RawMeasurementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawMeasurementsTable,
      RawMeasurement,
      $$RawMeasurementsTableFilterComposer,
      $$RawMeasurementsTableOrderingComposer,
      $$RawMeasurementsTableAnnotationComposer,
      $$RawMeasurementsTableCreateCompanionBuilder,
      $$RawMeasurementsTableUpdateCompanionBuilder,
      (RawMeasurement, $$RawMeasurementsTableReferences),
      RawMeasurement,
      PrefetchHooks Function({bool userId, bool calculatedMetricsRefs})
    >;
typedef $$CalculatedMetricsTableCreateCompanionBuilder =
    CalculatedMetricsCompanion Function({
      Value<int> id,
      required int measurementId,
      required double bmi,
      required double bodyFatPct,
      required double muscleMassKg,
      required double waterPct,
      required double visceralFat,
      required double boneMassKg,
      required double bmrKcal,
    });
typedef $$CalculatedMetricsTableUpdateCompanionBuilder =
    CalculatedMetricsCompanion Function({
      Value<int> id,
      Value<int> measurementId,
      Value<double> bmi,
      Value<double> bodyFatPct,
      Value<double> muscleMassKg,
      Value<double> waterPct,
      Value<double> visceralFat,
      Value<double> boneMassKg,
      Value<double> bmrKcal,
    });

final class $$CalculatedMetricsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $CalculatedMetricsTable,
          CalculatedMetric
        > {
  $$CalculatedMetricsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $RawMeasurementsTable _measurementIdTable(_$AppDatabase db) => db
      .rawMeasurements
      .createAlias('calculated_metrics__measurement_id__raw_measurements__id');

  $$RawMeasurementsTableProcessedTableManager get measurementId {
    final $_column = $_itemColumn<int>('measurement_id')!;

    final manager = $$RawMeasurementsTableTableManager(
      $_db,
      $_db.rawMeasurements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_measurementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CalculatedMetricsTableFilterComposer
    extends Composer<_$AppDatabase, $CalculatedMetricsTable> {
  $$CalculatedMetricsTableFilterComposer({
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

  ColumnFilters<double> get bmi => $composableBuilder(
    column: $table.bmi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bodyFatPct => $composableBuilder(
    column: $table.bodyFatPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get muscleMassKg => $composableBuilder(
    column: $table.muscleMassKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get waterPct => $composableBuilder(
    column: $table.waterPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get visceralFat => $composableBuilder(
    column: $table.visceralFat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get boneMassKg => $composableBuilder(
    column: $table.boneMassKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bmrKcal => $composableBuilder(
    column: $table.bmrKcal,
    builder: (column) => ColumnFilters(column),
  );

  $$RawMeasurementsTableFilterComposer get measurementId {
    final $$RawMeasurementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.measurementId,
      referencedTable: $db.rawMeasurements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMeasurementsTableFilterComposer(
            $db: $db,
            $table: $db.rawMeasurements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CalculatedMetricsTableOrderingComposer
    extends Composer<_$AppDatabase, $CalculatedMetricsTable> {
  $$CalculatedMetricsTableOrderingComposer({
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

  ColumnOrderings<double> get bmi => $composableBuilder(
    column: $table.bmi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bodyFatPct => $composableBuilder(
    column: $table.bodyFatPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get muscleMassKg => $composableBuilder(
    column: $table.muscleMassKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get waterPct => $composableBuilder(
    column: $table.waterPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get visceralFat => $composableBuilder(
    column: $table.visceralFat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get boneMassKg => $composableBuilder(
    column: $table.boneMassKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bmrKcal => $composableBuilder(
    column: $table.bmrKcal,
    builder: (column) => ColumnOrderings(column),
  );

  $$RawMeasurementsTableOrderingComposer get measurementId {
    final $$RawMeasurementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.measurementId,
      referencedTable: $db.rawMeasurements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMeasurementsTableOrderingComposer(
            $db: $db,
            $table: $db.rawMeasurements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CalculatedMetricsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CalculatedMetricsTable> {
  $$CalculatedMetricsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get bmi =>
      $composableBuilder(column: $table.bmi, builder: (column) => column);

  GeneratedColumn<double> get bodyFatPct => $composableBuilder(
    column: $table.bodyFatPct,
    builder: (column) => column,
  );

  GeneratedColumn<double> get muscleMassKg => $composableBuilder(
    column: $table.muscleMassKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get waterPct =>
      $composableBuilder(column: $table.waterPct, builder: (column) => column);

  GeneratedColumn<double> get visceralFat => $composableBuilder(
    column: $table.visceralFat,
    builder: (column) => column,
  );

  GeneratedColumn<double> get boneMassKg => $composableBuilder(
    column: $table.boneMassKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get bmrKcal =>
      $composableBuilder(column: $table.bmrKcal, builder: (column) => column);

  $$RawMeasurementsTableAnnotationComposer get measurementId {
    final $$RawMeasurementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.measurementId,
      referencedTable: $db.rawMeasurements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RawMeasurementsTableAnnotationComposer(
            $db: $db,
            $table: $db.rawMeasurements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CalculatedMetricsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CalculatedMetricsTable,
          CalculatedMetric,
          $$CalculatedMetricsTableFilterComposer,
          $$CalculatedMetricsTableOrderingComposer,
          $$CalculatedMetricsTableAnnotationComposer,
          $$CalculatedMetricsTableCreateCompanionBuilder,
          $$CalculatedMetricsTableUpdateCompanionBuilder,
          (CalculatedMetric, $$CalculatedMetricsTableReferences),
          CalculatedMetric,
          PrefetchHooks Function({bool measurementId})
        > {
  $$CalculatedMetricsTableTableManager(
    _$AppDatabase db,
    $CalculatedMetricsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CalculatedMetricsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CalculatedMetricsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CalculatedMetricsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> measurementId = const Value.absent(),
                Value<double> bmi = const Value.absent(),
                Value<double> bodyFatPct = const Value.absent(),
                Value<double> muscleMassKg = const Value.absent(),
                Value<double> waterPct = const Value.absent(),
                Value<double> visceralFat = const Value.absent(),
                Value<double> boneMassKg = const Value.absent(),
                Value<double> bmrKcal = const Value.absent(),
              }) => CalculatedMetricsCompanion(
                id: id,
                measurementId: measurementId,
                bmi: bmi,
                bodyFatPct: bodyFatPct,
                muscleMassKg: muscleMassKg,
                waterPct: waterPct,
                visceralFat: visceralFat,
                boneMassKg: boneMassKg,
                bmrKcal: bmrKcal,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int measurementId,
                required double bmi,
                required double bodyFatPct,
                required double muscleMassKg,
                required double waterPct,
                required double visceralFat,
                required double boneMassKg,
                required double bmrKcal,
              }) => CalculatedMetricsCompanion.insert(
                id: id,
                measurementId: measurementId,
                bmi: bmi,
                bodyFatPct: bodyFatPct,
                muscleMassKg: muscleMassKg,
                waterPct: waterPct,
                visceralFat: visceralFat,
                boneMassKg: boneMassKg,
                bmrKcal: bmrKcal,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CalculatedMetricsTable, CalculatedMetric>(table),
                  $$CalculatedMetricsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({measurementId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (measurementId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.measurementId,
                        referencedTable: $$CalculatedMetricsTableReferences
                            ._measurementIdTable(db),
                        referencedColumn: $$CalculatedMetricsTableReferences
                            ._measurementIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CalculatedMetricsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CalculatedMetricsTable,
      CalculatedMetric,
      $$CalculatedMetricsTableFilterComposer,
      $$CalculatedMetricsTableOrderingComposer,
      $$CalculatedMetricsTableAnnotationComposer,
      $$CalculatedMetricsTableCreateCompanionBuilder,
      $$CalculatedMetricsTableUpdateCompanionBuilder,
      (CalculatedMetric, $$CalculatedMetricsTableReferences),
      CalculatedMetric,
      PrefetchHooks Function({bool measurementId})
    >;
typedef $$WeeklyStatsTableCreateCompanionBuilder =
    WeeklyStatsCompanion Function({
      Value<int> id,
      required int userId,
      required DateTime periodStart,
      required double avgWeightKg,
      required double minWeightKg,
      required double maxWeightKg,
      required double medianWeightKg,
      Value<double?> deltaFromPrevWeekKg,
      Value<double?> avgBodyFatPct,
      Value<double?> avgMuscleMassKg,
      required int measurementCount,
    });
typedef $$WeeklyStatsTableUpdateCompanionBuilder =
    WeeklyStatsCompanion Function({
      Value<int> id,
      Value<int> userId,
      Value<DateTime> periodStart,
      Value<double> avgWeightKg,
      Value<double> minWeightKg,
      Value<double> maxWeightKg,
      Value<double> medianWeightKg,
      Value<double?> deltaFromPrevWeekKg,
      Value<double?> avgBodyFatPct,
      Value<double?> avgMuscleMassKg,
      Value<int> measurementCount,
    });

final class $$WeeklyStatsTableReferences
    extends BaseReferences<_$AppDatabase, $WeeklyStatsTable, WeeklyStat> {
  $$WeeklyStatsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('weekly_stats__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<int>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WeeklyStatsTableFilterComposer
    extends Composer<_$AppDatabase, $WeeklyStatsTable> {
  $$WeeklyStatsTableFilterComposer({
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

  ColumnFilters<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get avgWeightKg => $composableBuilder(
    column: $table.avgWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minWeightKg => $composableBuilder(
    column: $table.minWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxWeightKg => $composableBuilder(
    column: $table.maxWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get medianWeightKg => $composableBuilder(
    column: $table.medianWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get deltaFromPrevWeekKg => $composableBuilder(
    column: $table.deltaFromPrevWeekKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get avgBodyFatPct => $composableBuilder(
    column: $table.avgBodyFatPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get avgMuscleMassKg => $composableBuilder(
    column: $table.avgMuscleMassKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get measurementCount => $composableBuilder(
    column: $table.measurementCount,
    builder: (column) => ColumnFilters(column),
  );

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WeeklyStatsTableOrderingComposer
    extends Composer<_$AppDatabase, $WeeklyStatsTable> {
  $$WeeklyStatsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get avgWeightKg => $composableBuilder(
    column: $table.avgWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minWeightKg => $composableBuilder(
    column: $table.minWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxWeightKg => $composableBuilder(
    column: $table.maxWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get medianWeightKg => $composableBuilder(
    column: $table.medianWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get deltaFromPrevWeekKg => $composableBuilder(
    column: $table.deltaFromPrevWeekKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get avgBodyFatPct => $composableBuilder(
    column: $table.avgBodyFatPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get avgMuscleMassKg => $composableBuilder(
    column: $table.avgMuscleMassKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get measurementCount => $composableBuilder(
    column: $table.measurementCount,
    builder: (column) => ColumnOrderings(column),
  );

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WeeklyStatsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WeeklyStatsTable> {
  $$WeeklyStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => column,
  );

  GeneratedColumn<double> get avgWeightKg => $composableBuilder(
    column: $table.avgWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get minWeightKg => $composableBuilder(
    column: $table.minWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maxWeightKg => $composableBuilder(
    column: $table.maxWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get medianWeightKg => $composableBuilder(
    column: $table.medianWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get deltaFromPrevWeekKg => $composableBuilder(
    column: $table.deltaFromPrevWeekKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get avgBodyFatPct => $composableBuilder(
    column: $table.avgBodyFatPct,
    builder: (column) => column,
  );

  GeneratedColumn<double> get avgMuscleMassKg => $composableBuilder(
    column: $table.avgMuscleMassKg,
    builder: (column) => column,
  );

  GeneratedColumn<int> get measurementCount => $composableBuilder(
    column: $table.measurementCount,
    builder: (column) => column,
  );

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WeeklyStatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeeklyStatsTable,
          WeeklyStat,
          $$WeeklyStatsTableFilterComposer,
          $$WeeklyStatsTableOrderingComposer,
          $$WeeklyStatsTableAnnotationComposer,
          $$WeeklyStatsTableCreateCompanionBuilder,
          $$WeeklyStatsTableUpdateCompanionBuilder,
          (WeeklyStat, $$WeeklyStatsTableReferences),
          WeeklyStat,
          PrefetchHooks Function({bool userId})
        > {
  $$WeeklyStatsTableTableManager(_$AppDatabase db, $WeeklyStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeeklyStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeeklyStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeeklyStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<DateTime> periodStart = const Value.absent(),
                Value<double> avgWeightKg = const Value.absent(),
                Value<double> minWeightKg = const Value.absent(),
                Value<double> maxWeightKg = const Value.absent(),
                Value<double> medianWeightKg = const Value.absent(),
                Value<double?> deltaFromPrevWeekKg = const Value.absent(),
                Value<double?> avgBodyFatPct = const Value.absent(),
                Value<double?> avgMuscleMassKg = const Value.absent(),
                Value<int> measurementCount = const Value.absent(),
              }) => WeeklyStatsCompanion(
                id: id,
                userId: userId,
                periodStart: periodStart,
                avgWeightKg: avgWeightKg,
                minWeightKg: minWeightKg,
                maxWeightKg: maxWeightKg,
                medianWeightKg: medianWeightKg,
                deltaFromPrevWeekKg: deltaFromPrevWeekKg,
                avgBodyFatPct: avgBodyFatPct,
                avgMuscleMassKg: avgMuscleMassKg,
                measurementCount: measurementCount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int userId,
                required DateTime periodStart,
                required double avgWeightKg,
                required double minWeightKg,
                required double maxWeightKg,
                required double medianWeightKg,
                Value<double?> deltaFromPrevWeekKg = const Value.absent(),
                Value<double?> avgBodyFatPct = const Value.absent(),
                Value<double?> avgMuscleMassKg = const Value.absent(),
                required int measurementCount,
              }) => WeeklyStatsCompanion.insert(
                id: id,
                userId: userId,
                periodStart: periodStart,
                avgWeightKg: avgWeightKg,
                minWeightKg: minWeightKg,
                maxWeightKg: maxWeightKg,
                medianWeightKg: medianWeightKg,
                deltaFromPrevWeekKg: deltaFromPrevWeekKg,
                avgBodyFatPct: avgBodyFatPct,
                avgMuscleMassKg: avgMuscleMassKg,
                measurementCount: measurementCount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeeklyStatsTable, WeeklyStat>(table),
                  $$WeeklyStatsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$WeeklyStatsTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$WeeklyStatsTableReferences
                            ._userIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WeeklyStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeeklyStatsTable,
      WeeklyStat,
      $$WeeklyStatsTableFilterComposer,
      $$WeeklyStatsTableOrderingComposer,
      $$WeeklyStatsTableAnnotationComposer,
      $$WeeklyStatsTableCreateCompanionBuilder,
      $$WeeklyStatsTableUpdateCompanionBuilder,
      (WeeklyStat, $$WeeklyStatsTableReferences),
      WeeklyStat,
      PrefetchHooks Function({bool userId})
    >;
typedef $$MonthlyStatsTableCreateCompanionBuilder =
    MonthlyStatsCompanion Function({
      Value<int> id,
      required int userId,
      required DateTime periodStart,
      required double avgWeightKg,
      required double minWeightKg,
      required double maxWeightKg,
      required double medianWeightKg,
      Value<double?> deltaFromPrevMonthKg,
      Value<double?> fatChangeKg,
      Value<double?> muscleChangeKg,
      Value<double?> goalAchievementPct,
      required int measurementCount,
    });
typedef $$MonthlyStatsTableUpdateCompanionBuilder =
    MonthlyStatsCompanion Function({
      Value<int> id,
      Value<int> userId,
      Value<DateTime> periodStart,
      Value<double> avgWeightKg,
      Value<double> minWeightKg,
      Value<double> maxWeightKg,
      Value<double> medianWeightKg,
      Value<double?> deltaFromPrevMonthKg,
      Value<double?> fatChangeKg,
      Value<double?> muscleChangeKg,
      Value<double?> goalAchievementPct,
      Value<int> measurementCount,
    });

final class $$MonthlyStatsTableReferences
    extends BaseReferences<_$AppDatabase, $MonthlyStatsTable, MonthlyStat> {
  $$MonthlyStatsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $UsersTable _userIdTable(_$AppDatabase db) =>
      db.users.createAlias('monthly_stats__user_id__users__id');

  $$UsersTableProcessedTableManager get userId {
    final $_column = $_itemColumn<int>('user_id')!;

    final manager = $$UsersTableTableManager(
      $_db,
      $_db.users,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MonthlyStatsTableFilterComposer
    extends Composer<_$AppDatabase, $MonthlyStatsTable> {
  $$MonthlyStatsTableFilterComposer({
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

  ColumnFilters<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get avgWeightKg => $composableBuilder(
    column: $table.avgWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get minWeightKg => $composableBuilder(
    column: $table.minWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get maxWeightKg => $composableBuilder(
    column: $table.maxWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get medianWeightKg => $composableBuilder(
    column: $table.medianWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get deltaFromPrevMonthKg => $composableBuilder(
    column: $table.deltaFromPrevMonthKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatChangeKg => $composableBuilder(
    column: $table.fatChangeKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get muscleChangeKg => $composableBuilder(
    column: $table.muscleChangeKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get goalAchievementPct => $composableBuilder(
    column: $table.goalAchievementPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get measurementCount => $composableBuilder(
    column: $table.measurementCount,
    builder: (column) => ColumnFilters(column),
  );

  $$UsersTableFilterComposer get userId {
    final $$UsersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableFilterComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthlyStatsTableOrderingComposer
    extends Composer<_$AppDatabase, $MonthlyStatsTable> {
  $$MonthlyStatsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get avgWeightKg => $composableBuilder(
    column: $table.avgWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get minWeightKg => $composableBuilder(
    column: $table.minWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get maxWeightKg => $composableBuilder(
    column: $table.maxWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get medianWeightKg => $composableBuilder(
    column: $table.medianWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get deltaFromPrevMonthKg => $composableBuilder(
    column: $table.deltaFromPrevMonthKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatChangeKg => $composableBuilder(
    column: $table.fatChangeKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get muscleChangeKg => $composableBuilder(
    column: $table.muscleChangeKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get goalAchievementPct => $composableBuilder(
    column: $table.goalAchievementPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get measurementCount => $composableBuilder(
    column: $table.measurementCount,
    builder: (column) => ColumnOrderings(column),
  );

  $$UsersTableOrderingComposer get userId {
    final $$UsersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableOrderingComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthlyStatsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MonthlyStatsTable> {
  $$MonthlyStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get periodStart => $composableBuilder(
    column: $table.periodStart,
    builder: (column) => column,
  );

  GeneratedColumn<double> get avgWeightKg => $composableBuilder(
    column: $table.avgWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get minWeightKg => $composableBuilder(
    column: $table.minWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get maxWeightKg => $composableBuilder(
    column: $table.maxWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get medianWeightKg => $composableBuilder(
    column: $table.medianWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get deltaFromPrevMonthKg => $composableBuilder(
    column: $table.deltaFromPrevMonthKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get fatChangeKg => $composableBuilder(
    column: $table.fatChangeKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get muscleChangeKg => $composableBuilder(
    column: $table.muscleChangeKg,
    builder: (column) => column,
  );

  GeneratedColumn<double> get goalAchievementPct => $composableBuilder(
    column: $table.goalAchievementPct,
    builder: (column) => column,
  );

  GeneratedColumn<int> get measurementCount => $composableBuilder(
    column: $table.measurementCount,
    builder: (column) => column,
  );

  $$UsersTableAnnotationComposer get userId {
    final $$UsersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.users,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableAnnotationComposer(
            $db: $db,
            $table: $db.users,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MonthlyStatsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MonthlyStatsTable,
          MonthlyStat,
          $$MonthlyStatsTableFilterComposer,
          $$MonthlyStatsTableOrderingComposer,
          $$MonthlyStatsTableAnnotationComposer,
          $$MonthlyStatsTableCreateCompanionBuilder,
          $$MonthlyStatsTableUpdateCompanionBuilder,
          (MonthlyStat, $$MonthlyStatsTableReferences),
          MonthlyStat,
          PrefetchHooks Function({bool userId})
        > {
  $$MonthlyStatsTableTableManager(_$AppDatabase db, $MonthlyStatsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MonthlyStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MonthlyStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MonthlyStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<DateTime> periodStart = const Value.absent(),
                Value<double> avgWeightKg = const Value.absent(),
                Value<double> minWeightKg = const Value.absent(),
                Value<double> maxWeightKg = const Value.absent(),
                Value<double> medianWeightKg = const Value.absent(),
                Value<double?> deltaFromPrevMonthKg = const Value.absent(),
                Value<double?> fatChangeKg = const Value.absent(),
                Value<double?> muscleChangeKg = const Value.absent(),
                Value<double?> goalAchievementPct = const Value.absent(),
                Value<int> measurementCount = const Value.absent(),
              }) => MonthlyStatsCompanion(
                id: id,
                userId: userId,
                periodStart: periodStart,
                avgWeightKg: avgWeightKg,
                minWeightKg: minWeightKg,
                maxWeightKg: maxWeightKg,
                medianWeightKg: medianWeightKg,
                deltaFromPrevMonthKg: deltaFromPrevMonthKg,
                fatChangeKg: fatChangeKg,
                muscleChangeKg: muscleChangeKg,
                goalAchievementPct: goalAchievementPct,
                measurementCount: measurementCount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int userId,
                required DateTime periodStart,
                required double avgWeightKg,
                required double minWeightKg,
                required double maxWeightKg,
                required double medianWeightKg,
                Value<double?> deltaFromPrevMonthKg = const Value.absent(),
                Value<double?> fatChangeKg = const Value.absent(),
                Value<double?> muscleChangeKg = const Value.absent(),
                Value<double?> goalAchievementPct = const Value.absent(),
                required int measurementCount,
              }) => MonthlyStatsCompanion.insert(
                id: id,
                userId: userId,
                periodStart: periodStart,
                avgWeightKg: avgWeightKg,
                minWeightKg: minWeightKg,
                maxWeightKg: maxWeightKg,
                medianWeightKg: medianWeightKg,
                deltaFromPrevMonthKg: deltaFromPrevMonthKg,
                fatChangeKg: fatChangeKg,
                muscleChangeKg: muscleChangeKg,
                goalAchievementPct: goalAchievementPct,
                measurementCount: measurementCount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MonthlyStatsTable, MonthlyStat>(table),
                  $$MonthlyStatsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $$MonthlyStatsTableReferences
                            ._userIdTable(db),
                        referencedColumn: $$MonthlyStatsTableReferences
                            ._userIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MonthlyStatsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MonthlyStatsTable,
      MonthlyStat,
      $$MonthlyStatsTableFilterComposer,
      $$MonthlyStatsTableOrderingComposer,
      $$MonthlyStatsTableAnnotationComposer,
      $$MonthlyStatsTableCreateCompanionBuilder,
      $$MonthlyStatsTableUpdateCompanionBuilder,
      (MonthlyStat, $$MonthlyStatsTableReferences),
      MonthlyStat,
      PrefetchHooks Function({bool userId})
    >;
typedef $$ScaleConfigsTableCreateCompanionBuilder =
    ScaleConfigsCompanion Function({
      Value<int> id,
      Value<String> label,
      Value<String?> macAddress,
      required String bindkeyHex,
      required DateTime updatedAt,
    });
typedef $$ScaleConfigsTableUpdateCompanionBuilder =
    ScaleConfigsCompanion Function({
      Value<int> id,
      Value<String> label,
      Value<String?> macAddress,
      Value<String> bindkeyHex,
      Value<DateTime> updatedAt,
    });

class $$ScaleConfigsTableFilterComposer
    extends Composer<_$AppDatabase, $ScaleConfigsTable> {
  $$ScaleConfigsTableFilterComposer({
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

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get macAddress => $composableBuilder(
    column: $table.macAddress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bindkeyHex => $composableBuilder(
    column: $table.bindkeyHex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScaleConfigsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScaleConfigsTable> {
  $$ScaleConfigsTableOrderingComposer({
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

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get macAddress => $composableBuilder(
    column: $table.macAddress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bindkeyHex => $composableBuilder(
    column: $table.bindkeyHex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScaleConfigsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScaleConfigsTable> {
  $$ScaleConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get macAddress => $composableBuilder(
    column: $table.macAddress,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bindkeyHex => $composableBuilder(
    column: $table.bindkeyHex,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ScaleConfigsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScaleConfigsTable,
          ScaleConfig,
          $$ScaleConfigsTableFilterComposer,
          $$ScaleConfigsTableOrderingComposer,
          $$ScaleConfigsTableAnnotationComposer,
          $$ScaleConfigsTableCreateCompanionBuilder,
          $$ScaleConfigsTableUpdateCompanionBuilder,
          (
            ScaleConfig,
            BaseReferences<_$AppDatabase, $ScaleConfigsTable, ScaleConfig>,
          ),
          ScaleConfig,
          PrefetchHooks Function()
        > {
  $$ScaleConfigsTableTableManager(_$AppDatabase db, $ScaleConfigsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScaleConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScaleConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScaleConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> macAddress = const Value.absent(),
                Value<String> bindkeyHex = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => ScaleConfigsCompanion(
                id: id,
                label: label,
                macAddress: macAddress,
                bindkeyHex: bindkeyHex,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> macAddress = const Value.absent(),
                required String bindkeyHex,
                required DateTime updatedAt,
              }) => ScaleConfigsCompanion.insert(
                id: id,
                label: label,
                macAddress: macAddress,
                bindkeyHex: bindkeyHex,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScaleConfigsTable, ScaleConfig>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ScaleConfigsTable,
                    ScaleConfig
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScaleConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScaleConfigsTable,
      ScaleConfig,
      $$ScaleConfigsTableFilterComposer,
      $$ScaleConfigsTableOrderingComposer,
      $$ScaleConfigsTableAnnotationComposer,
      $$ScaleConfigsTableCreateCompanionBuilder,
      $$ScaleConfigsTableUpdateCompanionBuilder,
      (
        ScaleConfig,
        BaseReferences<_$AppDatabase, $ScaleConfigsTable, ScaleConfig>,
      ),
      ScaleConfig,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<int?> selectedUserId,
      Value<bool> soundEnabled,
      Value<String> weightUnit,
      Value<String> themeMode,
      Value<String> localeCode,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<int?> selectedUserId,
      Value<bool> soundEnabled,
      Value<String> weightUnit,
      Value<String> themeMode,
      Value<String> localeCode,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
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

  ColumnFilters<int> get selectedUserId => $composableBuilder(
    column: $table.selectedUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get soundEnabled => $composableBuilder(
    column: $table.soundEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get weightUnit => $composableBuilder(
    column: $table.weightUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localeCode => $composableBuilder(
    column: $table.localeCode,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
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

  ColumnOrderings<int> get selectedUserId => $composableBuilder(
    column: $table.selectedUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get soundEnabled => $composableBuilder(
    column: $table.soundEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get weightUnit => $composableBuilder(
    column: $table.weightUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themeMode => $composableBuilder(
    column: $table.themeMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localeCode => $composableBuilder(
    column: $table.localeCode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get selectedUserId => $composableBuilder(
    column: $table.selectedUserId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get soundEnabled => $composableBuilder(
    column: $table.soundEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get weightUnit => $composableBuilder(
    column: $table.weightUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themeMode =>
      $composableBuilder(column: $table.themeMode, builder: (column) => column);

  GeneratedColumn<String> get localeCode => $composableBuilder(
    column: $table.localeCode,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> selectedUserId = const Value.absent(),
                Value<bool> soundEnabled = const Value.absent(),
                Value<String> weightUnit = const Value.absent(),
                Value<String> themeMode = const Value.absent(),
                Value<String> localeCode = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                selectedUserId: selectedUserId,
                soundEnabled: soundEnabled,
                weightUnit: weightUnit,
                themeMode: themeMode,
                localeCode: localeCode,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> selectedUserId = const Value.absent(),
                Value<bool> soundEnabled = const Value.absent(),
                Value<String> weightUnit = const Value.absent(),
                Value<String> themeMode = const Value.absent(),
                Value<String> localeCode = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                selectedUserId: selectedUserId,
                soundEnabled: soundEnabled,
                weightUnit: weightUnit,
                themeMode: themeMode,
                localeCode: localeCode,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(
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

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UsersTableTableManager get users =>
      $$UsersTableTableManager(_db, _db.users);
  $$RawMeasurementsTableTableManager get rawMeasurements =>
      $$RawMeasurementsTableTableManager(_db, _db.rawMeasurements);
  $$CalculatedMetricsTableTableManager get calculatedMetrics =>
      $$CalculatedMetricsTableTableManager(_db, _db.calculatedMetrics);
  $$WeeklyStatsTableTableManager get weeklyStats =>
      $$WeeklyStatsTableTableManager(_db, _db.weeklyStats);
  $$MonthlyStatsTableTableManager get monthlyStats =>
      $$MonthlyStatsTableTableManager(_db, _db.monthlyStats);
  $$ScaleConfigsTableTableManager get scaleConfigs =>
      $$ScaleConfigsTableTableManager(_db, _db.scaleConfigs);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
