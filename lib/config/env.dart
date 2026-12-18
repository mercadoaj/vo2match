import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppEnv {
  AppEnv._();

  static String get supabaseUrl => dotenv.env['SUPABASE_URL']?.trim() ?? '';
  static String get supabaseAnonKey =>
      dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';

  static bool get demoMode {
    final flag = (dotenv.env['DEMO_MODE'] ?? 'false').toLowerCase();
    if (flag == 'true' || flag == '1') return true;
    // No credentials → safe local UI mode (no invented secrets).
    return supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;
  }

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
