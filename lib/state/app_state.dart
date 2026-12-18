import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';
import '../data/cebu_seed.dart';
import '../models/match_entry.dart';
import '../models/profile.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/supabase_bootstrap.dart';

enum AppRouteGate { splash, auth, onboarding, home }

class AppState extends ChangeNotifier {
  AppState({
    AuthService? authService,
    ProfileService? profileService,
  })  : _auth = authService ?? AuthService(),
        _profiles = profileService ?? ProfileService();

  final AuthService _auth;
  final ProfileService _profiles;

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

  RealtimeChannel? _matchesChannel;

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
    deck = await _profiles.fetchDiscoverDeck(
      selfId: uid,
      showMe: me?.showMe,
    );
    deck.removeWhere(
      (p) => likedIds.contains(p.id) || passedIds.contains(p.id),
    );
    notifyListeners();
  }

  Future<void> refreshMatches() async {
    final uid = userId;
    if (uid == null) return;
    matches = await _profiles.fetchMatches(uid);
    notifyListeners();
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
    _matchesChannel = null;
    await _auth.signOut();
    demoSignedIn = false;
    me = null;
    deck = [];
    matches = [];
    pendingCelebration = null;
    likedIds.clear();
    passedIds.clear();
    pendingPhone = null;
    notifyListeners();
  }

  ProfileService get profiles => _profiles;
}
