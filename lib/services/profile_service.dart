import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/env.dart';
import '../data/cebu_seed.dart';
import '../models/discover_show_me.dart';
import '../models/match_entry.dart';
import '../models/profile.dart';
import 'supabase_bootstrap.dart';

class ProfileService {
  static const _bucket = 'profile-photos';
  final _uuid = const Uuid();

  /// Seed athletes who already liked the demo user (for mutual-match demos).
  static const demoInboundLikes = <String>{
    'a1000000-0000-4000-8000-000000000001', // Alya
    'a1000000-0000-4000-8000-000000000002', // Bea
    'a1000000-0000-4000-8000-000000000006', // Faith
    'a1000000-0000-4000-8000-000000000011', // Ken
    'a1000000-0000-4000-8000-000000000015', // Owen
  };

  /// In-memory demo matches (newest first).
  final List<MatchEntry> _demoMatches = [];

  Future<AthleteProfile?> fetchMyProfile(String userId) async {
    if (AppEnv.demoMode) {
      if (userId == 'demo-self') return demoSelfProfile();
      return null;
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return null;
    final row = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return AthleteProfile.fromRow(Map<String, dynamic>.from(row));
  }

  Future<AthleteProfile> upsertProfile(AthleteProfile profile) async {
    if (AppEnv.demoMode) {
      return profile;
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    final row = await client
        .from('profiles')
        .upsert(profile.toRow())
        .select()
        .single();
    return AthleteProfile.fromRow(Map<String, dynamic>.from(row));
  }

  static const _maxBytes = 5 * 1024 * 1024; // matches bucket file_size_limit

  /// Resolves a Storage-allowed MIME type from picker metadata + filename.
  static String resolveContentType({
    String? mimeType,
    String? fileName,
  }) {
    final raw = (mimeType ?? '').trim().toLowerCase();
    if (raw == 'image/jpg' || raw == 'image/pjpeg') return 'image/jpeg';
    if (raw == 'image/jpeg' ||
        raw == 'image/png' ||
        raw == 'image/webp' ||
        raw == 'image/heic' ||
        raw == 'image/heif') {
      return raw == 'image/heif' ? 'image/heic' : raw;
    }

    final name = (fileName ?? '').toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.heic') || name.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }

  Future<String> uploadPhoto({
    required String userId,
    required Uint8List bytes,
    String? contentType,
    String? fileName,
  }) async {
    if (AppEnv.demoMode) {
      return 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800&demo=${_uuid.v4()}';
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    if (bytes.isEmpty) {
      throw StateError('Selected image was empty.');
    }
    if (bytes.lengthInBytes > _maxBytes) {
      throw StateError('Photo must be 5 MB or smaller.');
    }

    final mime = resolveContentType(mimeType: contentType, fileName: fileName);
    final ext = mime.contains('png')
        ? 'png'
        : mime.contains('webp')
            ? 'webp'
            : mime.contains('heic')
                ? 'heic'
                : 'jpg';
    final path = '$userId/${_uuid.v4()}.$ext';
    try {
      await client.storage.from(_bucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mime, upsert: true),
          );
    } on StorageException catch (e) {
      final detail = e.message.trim().isEmpty ? e.toString() : e.message;
      throw StateError(
        'Photo upload failed ($detail). '
        'Confirm the "$_bucket" bucket exists and Storage policies are applied, '
        'or skip photos and continue.',
      );
    } catch (e) {
      throw StateError(
        'Photo upload failed ($e). You can skip photos and continue.',
      );
    }
    return client.storage.from(_bucket).getPublicUrl(path);
  }

  Future<List<AthleteProfile>> fetchDiscoverDeck({
    required String selfId,
    String? showMe,
    Set<String> excludeIds = const {},
  }) async {
    final pref = DiscoverShowMe.normalize(showMe);

    List<AthleteProfile> applyFilters(List<AthleteProfile> raw) => raw
        .where(
          (p) =>
              p.id != selfId &&
              !excludeIds.contains(p.id) &&
              DiscoverShowMe.matches(pref, p.gender),
        )
        .toList();

    if (AppEnv.demoMode) {
      return applyFilters(cebuSeedAthletes(excludeId: selfId));
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      return applyFilters(cebuSeedAthletes(excludeId: selfId));
    }

    final swiped = await client
        .from('swipes')
        .select('target_id')
        .eq('swiper_id', selfId);
    final swipedIds = (swiped as List)
        .map((e) => (e as Map)['target_id'].toString())
        .toSet()
      ..add(selfId)
      ..addAll(excludeIds);

    var query = client
        .from('profiles')
        .select()
        .eq('onboarding_complete', true)
        .eq('city', 'Cebu City');
    if (pref == DiscoverShowMe.women) {
      query = query.eq('gender', 'female');
    } else if (pref == DiscoverShowMe.men) {
      query = query.eq('gender', 'male');
    }

    final rows = await query.limit(80);

    return (rows as List)
        .map((e) => AthleteProfile.fromRow(Map<String, dynamic>.from(e as Map)))
        .where(
          (p) =>
              !swipedIds.contains(p.id) &&
              DiscoverShowMe.matches(pref, p.gender),
        )
        .toList();
  }

  /// Records a swipe and returns a [MatchEntry] when the like is mutual.
  Future<MatchEntry?> recordSwipe({
    required String swiperId,
    required String targetId,
    required String direction, // like | pass
    AthleteProfile? targetProfile,
  }) async {
    if (AppEnv.demoMode) {
      if (direction != 'like') return null;
      if (!demoInboundLikes.contains(targetId)) return null;
      AthleteProfile? other = targetProfile;
      if (other == null) {
        try {
          other = cebuSeedAthletes().firstWhere((p) => p.id == targetId);
        } catch (_) {
          return null;
        }
      }
      final existing = _demoMatches.where((m) => m.other.id == targetId);
      if (existing.isNotEmpty) return existing.first;
      final entry = MatchEntry(
        id: 'demo-match-${_uuid.v4()}',
        other: other,
        createdAt: DateTime.now(),
      );
      _demoMatches.insert(0, entry);
      return entry;
    }

    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return null;

    await client.from('swipes').upsert({
      'swiper_id': swiperId,
      'target_id': targetId,
      'direction': direction,
    }, onConflict: 'swiper_id,target_id');

    if (direction != 'like') return null;
    return fetchMatchBetween(selfId: swiperId, otherId: targetId);
  }

  Future<MatchEntry?> fetchMatchBetween({
    required String selfId,
    required String otherId,
  }) async {
    if (AppEnv.demoMode) {
      try {
        return _demoMatches.firstWhere((m) => m.other.id == otherId);
      } catch (_) {
        return null;
      }
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return null;

    final a = selfId.compareTo(otherId) < 0 ? selfId : otherId;
    final b = selfId.compareTo(otherId) < 0 ? otherId : selfId;
    final row = await client
        .from('matches')
        .select()
        .eq('user_a', a)
        .eq('user_b', b)
        .maybeSingle();
    if (row == null) return null;

    final other = await _fetchProfileById(otherId);
    if (other == null) return null;
    return MatchEntry(
      id: row['id'].toString(),
      other: other,
      createdAt: DateTime.tryParse(row['created_at'].toString()) ??
          DateTime.now(),
    );
  }

  Future<List<MatchEntry>> fetchMatches(String selfId) async {
    if (AppEnv.demoMode) {
      return List<MatchEntry>.from(_demoMatches)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return const [];

    final rows = await client
        .from('matches')
        .select()
        .or('user_a.eq.$selfId,user_b.eq.$selfId')
        .order('created_at', ascending: false);

    final entries = <MatchEntry>[];
    for (final raw in rows as List) {
      final row = Map<String, dynamic>.from(raw as Map);
      final userA = row['user_a'].toString();
      final userB = row['user_b'].toString();
      final otherId = userA == selfId ? userB : userA;
      final other = await _fetchProfileById(otherId);
      if (other == null) continue;
      entries.add(
        MatchEntry(
          id: row['id'].toString(),
          other: other,
          createdAt: DateTime.tryParse(row['created_at'].toString()) ??
              DateTime.now(),
        ),
      );
    }
    return entries;
  }

  Future<AthleteProfile?> _fetchProfileById(String id) async {
    if (AppEnv.demoMode) {
      try {
        return cebuSeedAthletes().firstWhere((p) => p.id == id);
      } catch (_) {
        if (id == 'demo-self') return demoSelfProfile();
        return null;
      }
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return null;
    final row =
        await client.from('profiles').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return AthleteProfile.fromRow(Map<String, dynamic>.from(row));
  }

  /// Deletes like/pass rows written by [swiperId] so Discover can show them again.
  Future<void> clearMySwipes(String swiperId) async {
    if (AppEnv.demoMode) {
      _demoMatches.clear();
      return;
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    await client.from('swipes').delete().eq('swiper_id', swiperId);
  }
}
