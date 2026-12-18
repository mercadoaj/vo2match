import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

class SupabaseBootstrap {
  static bool initialized = false;

  static Future<void> init() async {
    if (!AppEnv.hasSupabase) {
      initialized = false;
      return;
    }
    // Accepts sb_publishable_… or legacy anon JWT (eyJ…). Never pass a secret key.
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      publishableKey: AppEnv.supabaseAnonKey,
    );
    initialized = true;
  }

  static SupabaseClient? get clientOrNull =>
      initialized ? Supabase.instance.client : null;
}
