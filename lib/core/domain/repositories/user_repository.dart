import '../entities/user_profile.dart';

/// Persistence contract for user profiles.
abstract interface class UserRepository {
  Future<int> upsertUser(UserProfile user);
  Future<UserProfile?> getUser(int id);
  Stream<List<UserProfile>> watchUsers();
}
