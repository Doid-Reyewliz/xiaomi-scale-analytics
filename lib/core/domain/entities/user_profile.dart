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
  });

  final int? id;
  final String name;
  final Gender gender;
  final DateTime birthdate;
  final double heightCm;
  final double targetWeightKg;

  UserProfile copyWith({
    int? id,
    String? name,
    Gender? gender,
    DateTime? birthdate,
    double? heightCm,
    double? targetWeightKg,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      birthdate: birthdate ?? this.birthdate,
      heightCm: heightCm ?? this.heightCm,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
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
        other.targetWeightKg == targetWeightKg;
  }

  @override
  int get hashCode =>
      Object.hash(id, name, gender, birthdate, heightCm, targetWeightKg);
}
