import 'enums.dart';

/// Domain entity representing a user profile for BIA calculations and goal tracking.
class UserProfile {
  const UserProfile({
    this.id,
    required this.name,
    required this.gender,
    required this.birthdate,
    required this.heightCm,
    required this.targetWeightKg,
    this.avatarPath,
  });

  final int? id;
  final String name;
  final Gender gender;
  final DateTime birthdate;
  final double heightCm;
  final double targetWeightKg;
  final String? avatarPath;

  UserProfile copyWith({
    int? id,
    String? name,
    Gender? gender,
    DateTime? birthdate,
    double? heightCm,
    double? targetWeightKg,
    String? avatarPath,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      birthdate: birthdate ?? this.birthdate,
      heightCm: heightCm ?? this.heightCm,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile &&
        other.id == id &&
        other.name == name &&
        other.gender == gender &&
        other.birthdate == birthdate &&
        other.heightCm == heightCm &&
        other.targetWeightKg == targetWeightKg &&
        other.avatarPath == avatarPath;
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
}
