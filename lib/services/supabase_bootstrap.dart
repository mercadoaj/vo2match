import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';

class SupabaseBootstrap {
  static bool initialized = false;

  static Future<void> init() async {
    if (!AppEnv.hasSupabase) {
      initialized = false;
      return;
    }
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      // Public anon / publishable key from Project Settings → API
      publishableKey: AppEnv.supabaseAnonKey,
    );
    initialized = true;
  }

  static SupabaseClient? get clientOrNull =>
      initialized ? Supabase.instance.client : null;
}
