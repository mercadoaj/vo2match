import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppEnv {
  AppEnv._();

  static String get supabaseUrl => dotenv.env['SUPABASE_URL']?.trim() ?? '';
  static String get supabaseAnonKey =>
      dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';

  static bool get demoMode {
    if (_envTruthy('DEMO_MODE')) return true;
    // No credentials → safe local UI mode (no invented secrets).
    return supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;
  }

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Me → “Reset swiped people” (testing only; never a production setting).
  ///
  /// On when [demoMode], or when `TESTING_RESET_SWIPES=true` in a **debug**
  /// build. Release/profile builds hide the control even if the env flag is set.
  static bool get testingResetSwipes {
    if (demoMode) return true;
    return _envTruthy('TESTING_RESET_SWIPES') && kDebugMode;
  }

  static bool _envTruthy(String key) {
    final flag = (dotenv.env[key] ?? 'false').toLowerCase();
    return flag == 'true' || flag == '1';
  }
}
