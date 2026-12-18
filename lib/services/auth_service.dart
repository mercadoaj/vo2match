import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';
import 'supabase_bootstrap.dart';

class AuthService {
  Session? get session =>
      SupabaseBootstrap.clientOrNull?.auth.currentSession;

  User? get user => SupabaseBootstrap.clientOrNull?.auth.currentUser;

  Stream<AuthState>? get authStateChanges =>
      SupabaseBootstrap.clientOrNull?.auth.onAuthStateChange;

  Future<void> sendPhoneOtp(String e164Phone) async {
    if (AppEnv.demoMode) {
      // Demo: OTP step accepts any 6-digit code.
      return;
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured. Set SUPABASE_URL and SUPABASE_ANON_KEY.');
    }
    await client.auth.signInWithOtp(phone: e164Phone);
  }

  Future<AuthResponse?> verifyPhoneOtp({
    required String e164Phone,
    required String token,
  }) async {
    if (AppEnv.demoMode) {
      return null; // AppState handles demo session.
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    return client.auth.verifyOTP(
      phone: e164Phone,
      token: token,
      type: OtpType.sms,
    );
  }

  Future<void> signOut() async {
    final client = SupabaseBootstrap.clientOrNull;
    if (client != null) {
      await client.auth.signOut();
    }
  }
}
