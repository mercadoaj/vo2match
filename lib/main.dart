import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'config/env.dart';
import 'services/supabase_bootstrap.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    await dotenv.load(fileName: '.env.example');
  }

  if (AppEnv.hasSupabase && !AppEnv.demoMode) {
    await SupabaseBootstrap.init();
  } else if (AppEnv.hasSupabase) {
    // Demo flag wins for UI, but still init client if keys present.
    await SupabaseBootstrap.init();
  }

  final appState = AppState();
  // Fire and forget bootstrap (splash gate watches booting).
  // ignore: unawaited_futures
  appState.bootstrap();

  runApp(Vo2MatchApp(appState: appState));
}
