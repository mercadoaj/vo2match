import 'profile.dart';

/// A mutual like between the signed-in user and [other].
class MatchEntry {
  const MatchEntry({
    required this.id,
    required this.other,
    required this.createdAt,
  });

  final String id;
  final AthleteProfile other;
  final DateTime createdAt;

  String get otherUserId => other.id;
}
