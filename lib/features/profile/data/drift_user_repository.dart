import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/entities/enums.dart';
import '../../../core/domain/entities/user_profile.dart';
import '../../../core/domain/repositories/user_repository.dart';
import '../../../core/errors/app_exception.dart';

/// Drift-backed implementation of [UserRepository].
class DriftUserRepository implements UserRepository {
  DriftUserRepository(this._db);

  final AppDatabase _db;

  @override
  Future<int> upsertUser(UserProfile user) async {
    try {
      if (user.id == null) {
        return await _db.into(_db.users).insert(
          UsersCompanion.insert(
            name: user.name,
            gender: user.gender.name,
            birthdate: user.birthdate.toUtc(),
            heightCm: user.heightCm,
            targetWeightKg: user.targetWeightKg,
            avatarPath: Value<String?>(user.avatarPath),
          ),
        );
      }
      await _db.into(_db.users).insertOnConflictUpdate(
        UsersCompanion(
          id: Value<int>(user.id!),
          name: Value<String>(user.name),
          gender: Value<String>(user.gender.name),
          birthdate: Value<DateTime>(user.birthdate.toUtc()),
          heightCm: Value<double>(user.heightCm),
          targetWeightKg: Value<double>(user.targetWeightKg),
          avatarPath: Value<String?>(user.avatarPath),
        ),
      );
      return user.id!;
    } catch (e, st) {
      throw DatabaseException(
        'Failed to upsert user ${user.name}',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Future<UserProfile?> getUser(int id) async {
    try {
      final row = await (_db.select(
        _db.users,
      )..where(($UsersTable tbl) => tbl.id.equals(id))).getSingleOrNull();
      return row == null ? null : _mapUser(row);
    } catch (e, st) {
      throw DatabaseException(
        'Failed to load user $id',
        cause: e,
        stackTrace: st,
      );
    }
  }

  @override
  Stream<List<UserProfile>> watchUsers() {
    final query = _db.select(_db.users)
      ..orderBy(<OrderingTerm Function($UsersTable)>[
        ($UsersTable tbl) => OrderingTerm.asc(tbl.id),
      ]);
    return query.watch().map((List<User> rows) => rows.map(_mapUser).toList());
  }

  UserProfile _mapUser(User row) {
    return UserProfile(
      id: row.id,
      name: row.name,
      gender: Gender.fromStorage(row.gender),
      birthdate: row.birthdate.toUtc(),
      heightCm: row.heightCm,
      targetWeightKg: row.targetWeightKg,
      avatarPath: row.avatarPath,
    );
  }
}
