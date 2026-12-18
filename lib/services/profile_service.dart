import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/env.dart';
import '../data/cebu_seed.dart';
import '../models/discover_show_me.dart';
import '../models/profile.dart';
import 'supabase_bootstrap.dart';

class ProfileService {
  static const _bucket = 'profile-photos';
  final _uuid = const Uuid();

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
  }) async {
    final pref = DiscoverShowMe.normalize(showMe);

    List<AthleteProfile> applyFilters(List<AthleteProfile> raw) => raw
        .where(
          (p) =>
              p.id != selfId && DiscoverShowMe.matches(pref, p.gender),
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
      ..add(selfId);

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

    final rows = await query.limit(50);

    return (rows as List)
        .map((e) => AthleteProfile.fromRow(Map<String, dynamic>.from(e as Map)))
        .where(
          (p) =>
              !swipedIds.contains(p.id) &&
              DiscoverShowMe.matches(pref, p.gender),
        )
        .toList();
  }

  Future<void> recordSwipe({
    required String swiperId,
    required String targetId,
    required String direction, // like | pass
  }) async {
    if (AppEnv.demoMode) return;
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return;
    await client.from('swipes').upsert({
      'swiper_id': swiperId,
      'target_id': targetId,
      'direction': direction,
    }, onConflict: 'swiper_id,target_id');
  }

  /// Deletes like/pass rows written by [swiperId] so Discover can show them again.
  Future<void> clearMySwipes(String swiperId) async {
    if (AppEnv.demoMode) return;
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    await client.from('swipes').delete().eq('swiper_id', swiperId);
  }
}
