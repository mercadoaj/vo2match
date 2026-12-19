import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';
import '../data/cebu_seed.dart';
import '../models/chat_message.dart';
import '../models/match_entry.dart';
import '../models/profile.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../services/profile_service.dart';
import '../services/safety_service.dart';
import '../services/supabase_bootstrap.dart';

enum AppRouteGate { splash, auth, onboarding, home }

class AppState extends ChangeNotifier {
  AppState({
    AuthService? authService,
    ProfileService? profileService,
    ChatService? chatService,
    SafetyService? safetyService,
  })  : _auth = authService ?? AuthService(),
        _profiles = profileService ?? ProfileService(),
        _chat = chatService ?? ChatService(),
        _safety = safetyService ?? SafetyService();

  final AuthService _auth;
  final ProfileService _profiles;
  final ChatService _chat;
  final SafetyService _safety;

  bool booting = true;
  bool busy = false;
  String? error;
  String? pendingPhone;
  bool demoSignedIn = false;

  AthleteProfile? me;
  List<AthleteProfile> deck = [];
  List<MatchEntry> matches = [];
  MatchEntry? pendingCelebration;
  final Set<String> likedIds = {};
  final Set<String> passedIds = {};
  final Set<String> blockedIds = {};

  /// Match currently open in ChatScreen (suppresses unread bump).
  String? activeChatMatchId;

  RealtimeChannel? _matchesChannel;
  RealtimeChannel? _messagesChannel;

  AppRouteGate get gate {
    if (booting) return AppRouteGate.splash;
    if (!_isSignedIn) return AppRouteGate.auth;
    if (me == null || !me!.onboardingComplete) return AppRouteGate.onboarding;
    return AppRouteGate.home;
  }

  bool get _isSignedIn {
    if (AppEnv.demoMode && demoSignedIn) return true;
    return _auth.session != null;
  }

  String? get userId {
    if (AppEnv.demoMode && demoSignedIn) return me?.id ?? 'demo-self';
    return _auth.user?.id;
  }

  int get totalUnread =>
      matches.fold<int>(0, (sum, m) => sum + m.unreadCount);

  ChatService get chat => _chat;
  ProfileService get profiles => _profiles;
  SafetyService get safety => _safety;

  Future<void> bootstrap() async {
    booting = true;
    notifyListeners();
    try {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!AppEnv.demoMode && SupabaseBootstrap.initialized) {
        final uid = _auth.user?.id;
        if (uid != null) {
          me = await _profiles.fetchMyProfile(uid);
          if (me?.onboardingComplete == true) {
            await refreshDeck();
            await refreshMatches();
            _subscribeMatches(uid);
            _subscribeMessages(uid);
          }
        }
      }
    } catch (e) {
      error = e.toString();
    } finally {
      booting = false;
      notifyListeners();
    }
  }

  Future<void> sendOtp(String phone) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      pendingPhone = phone;
      await _auth.sendPhoneOtp(phone);
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> verifyOtp(String token) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final phone = pendingPhone;
      if (phone == null) throw StateError('Missing phone number.');

      if (AppEnv.demoMode) {
        if (token.trim().length < 4) {
          throw StateError('Enter the 6-digit code (any digits in demo).');
        }
        demoSignedIn = true;
        me = demoSelfProfile().copyWith(onboardingComplete: false, sports: const []);
        notifyListeners();
        return;
      }

      await _auth.verifyPhoneOtp(e164Phone: phone, token: token);
      final uid = _auth.user?.id;
      if (uid == null) throw StateError('Auth succeeded but no user id.');
      me = await _profiles.fetchMyProfile(uid) ??
          AthleteProfile(
            id: uid,
            displayName: '',
            birthDate: DateTime(2000, 1, 1),
            sports: const [],
          );
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> completeOnboarding(AthleteProfile draft) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final uid = userId;
      if (uid == null) throw StateError('Not signed in.');
      if (draft.sports.isEmpty) {
        throw StateError('Pick at least one sport chip.');
      }
      if (draft.sports.length > 5) {
        throw StateError('Pick at most 5 sports.');
      }
      if (draft.photoUrls.length > 5) {
        throw StateError('Max 5 photos.');
      }
      final ageCutoff = DateTime.now().subtract(const Duration(days: 365 * 18));
      if (draft.birthDate.isAfter(ageCutoff)) {
        throw StateError('You must be 18 or older.');
      }

      final saved = draft.copyWith(id: uid, onboardingComplete: true);
      me = await _profiles.upsertProfile(saved);
      await refreshDeck();
      await refreshMatches();
      _subscribeMatches(uid);
      _subscribeMessages(uid);
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> refreshDeck() async {
    final uid = userId;
    if (uid == null) return;
    await _reloadBlocked(uid);
    deck = await _profiles.fetchDiscoverDeck(
      selfId: uid,
      showMe: me?.showMe,
      excludeIds: blockedIds,
    );
    deck.removeWhere(
      (p) =>
          likedIds.contains(p.id) ||
          passedIds.contains(p.id) ||
          blockedIds.contains(p.id),
    );
    notifyListeners();
  }

  Future<void> refreshMatches() async {
    final uid = userId;
    if (uid == null) return;
    await _reloadBlocked(uid);
    final base = await _profiles.fetchMatches(uid);
    final visible =
        base.where((m) => !blockedIds.contains(m.other.id)).toList();
    matches = await _enrichMatches(visible, uid);
    notifyListeners();
  }

  Future<void> _reloadBlocked(String uid) async {
    blockedIds
      ..clear()
      ..addAll(await _safety.fetchBlockedIds(uid));
  }

  Future<List<MatchEntry>> _enrichMatches(
    List<MatchEntry> base,
    String selfId,
  ) async {
    final enriched = <MatchEntry>[];
    for (final m in base) {
      final latest = await _chat.latestMessage(m.id);
      final unread = await _chat.unreadCount(matchId: m.id, selfId: selfId);
      enriched.add(
        m.copyWith(
          lastMessageBody: latest?.body,
          lastMessageAt: latest?.createdAt,
          lastMessageSenderId: latest?.senderId,
          unreadCount: unread,
          clearLastMessage: latest == null,
        ),
      );
    }
    enriched.sort((a, b) {
      final aAt = a.lastMessageAt ?? a.createdAt;
      final bAt = b.lastMessageAt ?? b.createdAt;
      return bAt.compareTo(aAt);
    });
    return enriched;
  }

  /// Like / pass. Returns a match when the like is mutual.
  Future<MatchEntry?> swipe({
    required AthleteProfile target,
    required bool liked,
  }) async {
    final uid = userId;
    if (uid == null) return null;
    if (liked) {
      likedIds.add(target.id);
    } else {
      passedIds.add(target.id);
    }
    deck = deck.where((p) => p.id != target.id).toList();
    notifyListeners();

    final match = await _profiles.recordSwipe(
      swiperId: uid,
      targetId: target.id,
      direction: liked ? 'like' : 'pass',
      targetProfile: target,
    );
    if (match != null) {
      _upsertLocalMatch(match);
      pendingCelebration = match;
      notifyListeners();
    }
    return match;
  }

  void clearPendingCelebration() {
    if (pendingCelebration == null) return;
    pendingCelebration = null;
    notifyListeners();
  }

  void setActiveChatMatchId(String? matchId) {
    activeChatMatchId = matchId;
  }

  Future<ChatMessage> sendChatMessage({
    required String matchId,
    required String body,
  }) async {
    final uid = userId;
    if (uid == null) throw StateError('Not signed in.');
    MatchEntry? match;
    for (final m in matches) {
      if (m.id == matchId) {
        match = m;
        break;
      }
    }
    final otherId = match?.other.id;
    if (otherId != null) {
      final blocked = await _safety.isBlockedEitherWay(a: uid, b: otherId);
      if (blocked) {
        throw StateError('You can’t message this person.');
      }
    }
    final msg = await _chat.sendMessage(
      matchId: matchId,
      senderId: uid,
      body: body,
    );
    onChatMessage(msg);
    return msg;
  }

  /// Block [targetId]: hide from Discover / Matches and refuse chat.
  Future<void> blockUser(String targetId) async {
    final uid = userId;
    if (uid == null) throw StateError('Not signed in.');
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _safety.blockUser(blockerId: uid, blockedId: targetId);
      await _applyLocalBlock(uid, targetId);
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Submit a report; optionally block in the same action.
  Future<void> reportUser({
    required String targetId,
    required String reason,
    String details = '',
    bool alsoBlock = false,
  }) async {
    final uid = userId;
    if (uid == null) throw StateError('Not signed in.');
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _safety.reportUser(
        reporterId: uid,
        reportedId: targetId,
        reason: reason,
        details: details,
      );
      if (alsoBlock) {
        await _safety.blockUser(blockerId: uid, blockedId: targetId);
        await _applyLocalBlock(uid, targetId);
      }
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _applyLocalBlock(String uid, String targetId) async {
    blockedIds.add(targetId);
    // Pass-swipe so they stay out of the deck even if blocks lag.
    await _profiles.recordSwipe(
      swiperId: uid,
      targetId: targetId,
      direction: 'pass',
    );
    passedIds.add(targetId);
    likedIds.remove(targetId);
    deck = deck.where((p) => p.id != targetId).toList();
    final removed = matches.where((m) => m.other.id == targetId).toList();
    matches = matches.where((m) => m.other.id != targetId).toList();
    for (final m in removed) {
      _chat.clearDemoMatch(m.id);
    }
    if (pendingCelebration?.other.id == targetId) {
      pendingCelebration = null;
    }
    if (activeChatMatchId != null &&
        removed.any((m) => m.id == activeChatMatchId)) {
      activeChatMatchId = null;
    }
  }

  Future<bool> isChatBlocked(String otherId) async {
    final uid = userId;
    if (uid == null) return false;
    if (blockedIds.contains(otherId)) return true;
    return _safety.isBlockedEitherWay(a: uid, b: otherId);
  }

  Future<void> markMatchRead(String matchId) async {
    final uid = userId;
    if (uid == null) return;
    await _chat.markRead(matchId: matchId, userId: uid);
    matches = [
      for (final m in matches)
        if (m.id == matchId) m.copyWith(unreadCount: 0) else m,
    ];
    notifyListeners();
  }

  /// Updates Matches list preview / unread when a message lands.
  void onChatMessage(ChatMessage msg) {
    final uid = userId;
    final idx = matches.indexWhere((m) => m.id == msg.matchId);
    if (idx < 0) {
      // Unknown match — refresh list opportunistically.
      unawaited(refreshMatches());
      return;
    }
    final current = matches[idx];
    final viewing = activeChatMatchId == msg.matchId;
    final fromOther = uid != null && msg.senderId != uid;
    final nextUnread = viewing
        ? 0
        : fromOther
            ? current.unreadCount + 1
            : current.unreadCount;

    final updated = current.copyWith(
      lastMessageBody: msg.body,
      lastMessageAt: msg.createdAt,
      lastMessageSenderId: msg.senderId,
      unreadCount: nextUnread,
    );
    matches = [
      updated,
      ...matches.where((m) => m.id != msg.matchId),
    ];
    notifyListeners();
  }

  void _upsertLocalMatch(MatchEntry match) {
    matches = [
      match,
      ...matches.where((m) => m.id != match.id && m.other.id != match.other.id),
    ];
  }

  void _subscribeMatches(String uid) {
    if (AppEnv.demoMode) return;
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return;

    unawaited(_matchesChannel?.unsubscribe());
    _matchesChannel = client
        .channel('matches-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'matches',
          callback: (payload) async {
            final row = payload.newRecord;
            final userA = row['user_a']?.toString();
            final userB = row['user_b']?.toString();
            if (userA == null || userB == null) return;
            if (userA != uid && userB != uid) return;
            final otherId = userA == uid ? userB : userA;
            final entry = await _profiles.fetchMatchBetween(
              selfId: uid,
              otherId: otherId,
            );
            if (entry == null) return;
            final already = matches.any((m) => m.id == entry.id);
            _upsertLocalMatch(entry);
            if (!already && pendingCelebration == null) {
              pendingCelebration = entry;
            }
            notifyListeners();
          },
        )
        .subscribe();
  }

  void _subscribeMessages(String uid) {
    if (AppEnv.demoMode) return;
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return;

    unawaited(_messagesChannel?.unsubscribe());
    _messagesChannel = client
        .channel('messages-inbox-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final msg = ChatMessage.fromRow(
              Map<String, dynamic>.from(payload.newRecord),
            );
            // Skip if we don't participate in this match yet (RLS should
            // already filter; still guard against race).
            if (!matches.any((m) => m.id == msg.matchId)) {
              unawaited(refreshMatches());
              return;
            }
            onChatMessage(msg);
          },
        )
        .subscribe();
  }

  Future<void> updateMe(AthleteProfile profile) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final uid = userId;
      if (uid == null) throw StateError('Not signed in.');
      if (profile.sports.isEmpty) {
        throw StateError('Pick at least one sport chip.');
      }
      if (profile.sports.length > 5) {
        throw StateError('Pick at most 5 sports.');
      }
      if (profile.photoUrls.length > 5) {
        throw StateError('Max 5 photos.');
      }
      final ageCutoff = DateTime.now().subtract(const Duration(days: 365 * 18));
      if (profile.birthDate.isAfter(ageCutoff)) {
        throw StateError('You must be 18 or older.');
      }
      final saved = profile.copyWith(id: uid, onboardingComplete: true);
      me = await _profiles.upsertProfile(saved);
      await refreshDeck();
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> updateShowMe(String showMe) async {
    final current = me;
    if (current == null) return;
    await updateMe(current.copyWith(showMe: showMe));
  }

  /// Clears this user's like/pass history and reloads Discover.
  /// Gated by [AppEnv.testingResetSwipes] (demo / debug testing only).
  Future<void> resetSwipeHistory() async {
    if (!AppEnv.testingResetSwipes) {
      throw StateError('Reset swipes is only available in testing builds.');
    }
    final uid = userId;
    if (uid == null) throw StateError('Not signed in.');
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _profiles.clearMySwipes(uid);
      likedIds.clear();
      passedIds.clear();
      // Demo clears local matches with swipes; live keeps DB matches.
      if (AppEnv.demoMode) {
        matches = [];
        pendingCelebration = null;
        _chat.clearDemo();
      }
      await refreshDeck();
      if (!AppEnv.demoMode) {
        await refreshMatches();
      }
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _matchesChannel?.unsubscribe();
    await _messagesChannel?.unsubscribe();
    _matchesChannel = null;
    _messagesChannel = null;
    await _auth.signOut();
    demoSignedIn = false;
    me = null;
    deck = [];
    matches = [];
    pendingCelebration = null;
    activeChatMatchId = null;
    likedIds.clear();
    passedIds.clear();
    blockedIds.clear();
    pendingPhone = null;
    _chat.clearDemo();
    _safety.clearDemo();
    notifyListeners();
  }
}
