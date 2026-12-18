import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/env.dart';
import '../data/cebu_seed.dart';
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

  Future<String> uploadPhoto({
    required String userId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (AppEnv.demoMode) {
      return 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800&demo=${_uuid.v4()}';
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    final ext = contentType.contains('png')
        ? 'png'
        : contentType.contains('webp')
            ? 'webp'
            : 'jpg';
    final path = '$userId/${_uuid.v4()}.$ext';
    await client.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return client.storage.from(_bucket).getPublicUrl(path);
  }

  Future<List<AthleteProfile>> fetchDiscoverDeck({
    required String selfId,
  }) async {
    if (AppEnv.demoMode) {
      return cebuSeedAthletes(excludeId: selfId);
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return cebuSeedAthletes(excludeId: selfId);

    final swiped = await client
        .from('swipes')
        .select('target_id')
        .eq('swiper_id', selfId);
    final swipedIds = (swiped as List)
        .map((e) => (e as Map)['target_id'].toString())
        .toSet()
      ..add(selfId);

    final rows = await client
        .from('profiles')
        .select()
        .eq('onboarding_complete', true)
        .eq('city', 'Cebu City')
        .limit(50);

    return (rows as List)
        .map((e) => AthleteProfile.fromRow(Map<String, dynamic>.from(e as Map)))
        .where((p) => !swipedIds.contains(p.id))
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
}
