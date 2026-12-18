import 'package:uuid/uuid.dart';

import '../config/env.dart';
import 'supabase_bootstrap.dart';

/// Block + report writes for Phase 5 safety.
class SafetyService {
  SafetyService();

  final _uuid = const Uuid();

  /// Demo: ids this user has blocked.
  final Set<String> _demoBlockedByMe = {};

  final List<Map<String, String>> _demoReports = [];

  /// Ids the current user has blocked (for deck / matches filters).
  Future<Set<String>> fetchBlockedIds(String selfId) async {
    if (AppEnv.demoMode) {
      return Set<String>.from(_demoBlockedByMe);
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return {};

    final rows = await client
        .from('blocks')
        .select('blocked_id')
        .eq('blocker_id', selfId);
    return (rows as List)
        .map((e) => (e as Map)['blocked_id'].toString())
        .toSet();
  }

  /// True if either user has blocked the other.
  Future<bool> isBlockedEitherWay({
    required String a,
    required String b,
  }) async {
    if (a == b) return false;
    if (AppEnv.demoMode) {
      // Demo only models the signed-in user's outbound blocks.
      return _demoBlockedByMe.contains(a) || _demoBlockedByMe.contains(b);
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return false;

    try {
      final result = await client.rpc(
        'is_blocked_pair',
        params: {'a': a, 'b': b},
      );
      return result == true;
    } catch (_) {
      final forward = await client
          .from('blocks')
          .select('id')
          .eq('blocker_id', a)
          .eq('blocked_id', b)
          .maybeSingle();
      if (forward != null) return true;
      final reverse = await client
          .from('blocks')
          .select('id')
          .eq('blocker_id', b)
          .eq('blocked_id', a)
          .maybeSingle();
      return reverse != null;
    }
  }

  Future<void> blockUser({
    required String blockerId,
    required String blockedId,
  }) async {
    if (blockerId == blockedId) {
      throw StateError('Cannot block yourself.');
    }
    if (AppEnv.demoMode) {
      _demoBlockedByMe.add(blockedId);
      return;
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    await client.from('blocks').upsert({
      'blocker_id': blockerId,
      'blocked_id': blockedId,
    }, onConflict: 'blocker_id,blocked_id');
  }

  Future<void> reportUser({
    required String reporterId,
    required String reportedId,
    required String reason,
    String details = '',
  }) async {
    if (reporterId == reportedId) {
      throw StateError('Cannot report yourself.');
    }
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw StateError('Pick a report reason.');
    }
    final trimmedDetails = details.trim();
    if (trimmedDetails.length > 500) {
      throw StateError('Details must be 500 characters or fewer.');
    }

    if (AppEnv.demoMode) {
      _demoReports.add({
        'id': 'demo-report-${_uuid.v4()}',
        'reporter_id': reporterId,
        'reported_id': reportedId,
        'reason': trimmedReason,
        'details': trimmedDetails,
      });
      return;
    }

    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    await client.from('reports').insert({
      'reporter_id': reporterId,
      'reported_id': reportedId,
      'reason': trimmedReason,
      'details': trimmedDetails,
    });
  }

  /// Demo-only: reports submitted this session (tests).
  List<Map<String, String>> get demoReports =>
      List<Map<String, String>>.unmodifiable(_demoReports);

  void clearDemo() {
    _demoBlockedByMe.clear();
    _demoReports.clear();
  }
}
