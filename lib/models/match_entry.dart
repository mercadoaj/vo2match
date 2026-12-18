import 'profile.dart';

/// A mutual like between the signed-in user and [other].
class MatchEntry {
  const MatchEntry({
    required this.id,
    required this.other,
    required this.createdAt,
    this.lastMessageBody,
    this.lastMessageAt,
    this.lastMessageSenderId,
    this.unreadCount = 0,
  });

  final String id;
  final AthleteProfile other;
  final DateTime createdAt;

  /// Latest text preview for the Matches list (nullable when no messages yet).
  final String? lastMessageBody;
  final DateTime? lastMessageAt;
  final String? lastMessageSenderId;
  final int unreadCount;

  String get otherUserId => other.id;

  bool get hasUnread => unreadCount > 0;

  MatchEntry copyWith({
    String? id,
    AthleteProfile? other,
    DateTime? createdAt,
    String? lastMessageBody,
    DateTime? lastMessageAt,
    String? lastMessageSenderId,
    int? unreadCount,
    bool clearLastMessage = false,
  }) {
    return MatchEntry(
      id: id ?? this.id,
      other: other ?? this.other,
      createdAt: createdAt ?? this.createdAt,
      lastMessageBody:
          clearLastMessage ? null : (lastMessageBody ?? this.lastMessageBody),
      lastMessageAt:
          clearLastMessage ? null : (lastMessageAt ?? this.lastMessageAt),
      lastMessageSenderId: clearLastMessage
          ? null
          : (lastMessageSenderId ?? this.lastMessageSenderId),
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
