import 'package:uuid/uuid.dart';

import '../config/env.dart';
import '../models/chat_message.dart';
import 'supabase_bootstrap.dart';

/// Text chat for mutual matches (history + unread watermarks).
class ChatService {
  ChatService();

  final _uuid = const Uuid();

  /// In-memory demo threads: matchId → messages (oldest first).
  final Map<String, List<ChatMessage>> _demoMessages = {};

  /// Demo last-read watermarks: '$matchId|$userId' → lastReadAt.
  final Map<String, DateTime> _demoReads = {};

  Future<List<ChatMessage>> fetchMessages({
    required String matchId,
    int limit = 100,
  }) async {
    if (AppEnv.demoMode) {
      final list = List<ChatMessage>.from(_demoMessages[matchId] ?? const []);
      if (list.length <= limit) return list;
      return list.sublist(list.length - limit);
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return const [];

    final rows = await client
        .from('messages')
        .select()
        .eq('match_id', matchId)
        .order('created_at', ascending: true)
        .limit(limit);

    return (rows as List)
        .map((e) => ChatMessage.fromRow(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<ChatMessage> sendMessage({
    required String matchId,
    required String senderId,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw StateError('Message cannot be empty.');
    }
    if (trimmed.length > 2000) {
      throw StateError('Message is too long (max 2000 characters).');
    }

    if (AppEnv.demoMode) {
      final msg = ChatMessage(
        id: 'demo-msg-${_uuid.v4()}',
        matchId: matchId,
        senderId: senderId,
        body: trimmed,
        createdAt: DateTime.now(),
      );
      _demoMessages.putIfAbsent(matchId, () => []).add(msg);
      // Sending marks thread read for the sender.
      _demoReads[_readKey(matchId, senderId)] = msg.createdAt;
      return msg;
    }

    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }

    final row = await client
        .from('messages')
        .insert({
          'match_id': matchId,
          'sender_id': senderId,
          'body': trimmed,
        })
        .select()
        .single();

    final msg = ChatMessage.fromRow(Map<String, dynamic>.from(row));
    await markRead(matchId: matchId, userId: senderId, at: msg.createdAt);
    return msg;
  }

  Future<void> markRead({
    required String matchId,
    required String userId,
    DateTime? at,
  }) async {
    final when = at ?? DateTime.now();
    if (AppEnv.demoMode) {
      final key = _readKey(matchId, userId);
      final prev = _demoReads[key];
      if (prev == null || when.isAfter(prev)) {
        _demoReads[key] = when;
      }
      return;
    }

    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return;

    await client.from('match_reads').upsert({
      'match_id': matchId,
      'user_id': userId,
      'last_read_at': when.toUtc().toIso8601String(),
    });
  }

  Future<DateTime?> fetchLastRead({
    required String matchId,
    required String userId,
  }) async {
    if (AppEnv.demoMode) {
      return _demoReads[_readKey(matchId, userId)];
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return null;

    final row = await client
        .from('match_reads')
        .select('last_read_at')
        .eq('match_id', matchId)
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return null;
    return DateTime.tryParse(row['last_read_at']?.toString() ?? '');
  }

  /// Unread count for [selfId] on [matchId] (messages from the other person).
  Future<int> unreadCount({
    required String matchId,
    required String selfId,
  }) async {
    if (AppEnv.demoMode) {
      final lastRead = _demoReads[_readKey(matchId, selfId)];
      final msgs = _demoMessages[matchId] ?? const <ChatMessage>[];
      return msgs
          .where(
            (m) =>
                m.senderId != selfId &&
                (lastRead == null || m.createdAt.isAfter(lastRead)),
          )
          .length;
    }

    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return 0;

    final lastRead = await fetchLastRead(matchId: matchId, userId: selfId);
    var query = client
        .from('messages')
        .select('id')
        .eq('match_id', matchId)
        .neq('sender_id', selfId);
    if (lastRead != null) {
      query = query.gt('created_at', lastRead.toUtc().toIso8601String());
    }
    final rows = await query;
    return (rows as List).length;
  }

  Future<ChatMessage?> latestMessage(String matchId) async {
    if (AppEnv.demoMode) {
      final list = _demoMessages[matchId];
      if (list == null || list.isEmpty) return null;
      return list.last;
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return null;

    final row = await client
        .from('messages')
        .select()
        .eq('match_id', matchId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    return ChatMessage.fromRow(Map<String, dynamic>.from(row));
  }

  /// Clears demo chat state (tests / reset).
  void clearDemo() {
    _demoMessages.clear();
    _demoReads.clear();
  }

  /// Clears one demo thread (after block).
  void clearDemoMatch(String matchId) {
    _demoMessages.remove(matchId);
    _demoReads.removeWhere((key, _) => key.startsWith('$matchId|'));
  }

  String _readKey(String matchId, String userId) => '$matchId|$userId';
}
