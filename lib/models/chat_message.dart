/// A text message in a mutual-match chat thread.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.matchId,
    required this.senderId,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String matchId;
  final String senderId;
  final String body;
  final DateTime createdAt;

  bool isMine(String selfId) => senderId == selfId;

  factory ChatMessage.fromRow(Map<String, dynamic> row) {
    return ChatMessage(
      id: row['id'].toString(),
      matchId: row['match_id'].toString(),
      senderId: row['sender_id'].toString(),
      body: (row['body'] ?? '').toString(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toInsertRow() => {
        'match_id': matchId,
        'sender_id': senderId,
        'body': body,
      };
}
