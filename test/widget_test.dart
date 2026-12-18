import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:vo2match/app.dart';
import 'package:vo2match/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    dotenv.loadFromString(envString: '''
SUPABASE_URL=
SUPABASE_ANON_KEY=
DEMO_MODE=true
''');
  });

  testWidgets('Splash shows brand and tagline', (tester) async {
    final state = AppState();
    await tester.pumpWidget(Vo2MatchApp(appState: state));
    expect(find.text('vo2match'), findsOneWidget);
    expect(find.text('FIND YOUR PACE. FIND YOUR PEOPLE.'), findsOneWidget);
  });
}
