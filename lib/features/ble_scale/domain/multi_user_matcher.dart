import '../../../core/domain/entities/user_profile.dart';

/// Outcome of matching a live scale weight against multiple user profiles.
class MultiUserMatchResult {
  const MultiUserMatchResult({
    this.matchedUser,
    this.candidates = const <UserProfile>[],
    this.isAmbiguous = false,
  });

  final UserProfile? matchedUser;
  final List<UserProfile> candidates;
  final bool isAmbiguous;
}

/// Matches a measured [weightKg] to the closest [UserProfile] when multiple
/// profiles exist, using each user's latest recorded weight (or target weight).
abstract final class MultiUserMatcher {
  static const double maxMatchDeltaKg = 4.5;
  static const double ambiguityMarginKg = 1.5;

  static MultiUserMatchResult match({
    required double weightKg,
    required List<UserProfile> users,
    required Map<int, double> latestWeightByUserId,
    required UserProfile fallbackUser,
  }) {
    if (users.length <= 1) {
      return MultiUserMatchResult(matchedUser: fallbackUser);
    }

    final scored = <({UserProfile user, double diff})>[];
    for (final user in users) {
      final id = user.id;
      if (id == null) continue;
      final reference = latestWeightByUserId[id] ?? user.targetWeightKg;
      final diff = (weightKg - reference).abs();
      if (diff <= maxMatchDeltaKg) {
        scored.add((user: user, diff: diff));
      }
    }

    if (scored.isEmpty) {
      return MultiUserMatchResult(
        matchedUser: fallbackUser,
        candidates: users,
      );
    }

    scored.sort((a, b) => a.diff.compareTo(b.diff));
    if (scored.length >= 2 &&
        (scored[1].diff - scored[0].diff) <= ambiguityMarginKg) {
      return MultiUserMatchResult(
        matchedUser: scored.first.user,
        candidates: scored.map((e) => e.user).toList(growable: false),
        isAmbiguous: true,
      );
    }

    return MultiUserMatchResult(
      matchedUser: scored.first.user,
      candidates: scored.map((e) => e.user).toList(growable: false),
    );
  }
}
