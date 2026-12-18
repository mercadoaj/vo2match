import 'package:material_ui/material_ui.dart';

import 'config/theme.dart';
import 'screens/auth/phone_auth_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'screens/shell/home_shell.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';

class Vo2MatchApp extends StatelessWidget {
  const Vo2MatchApp({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'vo2match',
          debugShowCheckedModeBanner: false,
          theme: buildVo2Theme(),
          home: _Root(appState: appState),
        );
      },
    );
  }
}

class _Root extends StatelessWidget {
  const _Root({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    switch (appState.gate) {
      case AppRouteGate.splash:
        return const SplashScreen();
      case AppRouteGate.auth:
        return PhoneAuthScreen(appState: appState);
      case AppRouteGate.onboarding:
        return OnboardingFlow(appState: appState);
      case AppRouteGate.home:
        return HomeShell(appState: appState);
    }
  }
}
