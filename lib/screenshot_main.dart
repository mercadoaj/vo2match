import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'config/theme.dart';
import 'data/cebu_seed.dart';
import 'screens/discover/discover_screen.dart';
import 'widgets/sport_chips.dart';

/// Dev-only entry for artifact screenshots:
/// `flutter run -d chrome -t lib/screenshot_main.dart`
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  dotenv.loadFromString(envString: '''
SUPABASE_URL=
SUPABASE_ANON_KEY=
DEMO_MODE=true
''');
  runApp(const ScreenshotApp());
}

class ScreenshotApp extends StatelessWidget {
  const ScreenshotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'vo2match screenshots',
      debugShowCheckedModeBanner: false,
      theme: buildVo2Theme(),
      home: const ScreenshotHome(),
    );
  }
}

class ScreenshotHome extends StatefulWidget {
  const ScreenshotHome({super.key});

  @override
  State<ScreenshotHome> createState() => _ScreenshotHomeState();
}

class _ScreenshotHomeState extends State<ScreenshotHome> {
  int tab = 0;
  final selected = <String>{
    'Running',
    'Hyrox',
    'Cycling',
    'Strength Training',
    'Swimming',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tab == 0 ? 'Sport chips' : 'Discover deck'),
        actions: [
          TextButton(
            onPressed: () => setState(() => tab = tab == 0 ? 1 : 0),
            child: Text(tab == 0 ? 'Show deck' : 'Show chips'),
          ),
        ],
      ),
      body: tab == 0 ? _chips() : _deck(),
    );
  }

  Widget _chips() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Multi-select sports', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Chosen chips display on Discover cards and Me.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Vo2Colors.inkSoft,
              ),
        ),
        const SizedBox(height: 16),
        SportChipPicker(
          selected: selected,
          onChanged: (next) => setState(() {
            selected
              ..clear()
              ..addAll(next);
          }),
        ),
        const SizedBox(height: 24),
        Text('Card preview', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        SportChipDisplay(sports: selected.toList()..sort()),
      ],
    );
  }

  Widget _deck() {
    final profile = cebuSeedAthletes().first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          Expanded(child: DiscoverCardPreview(profile: profile)),
          const SizedBox(height: 12),
          Text(
            '${profile.displayName} · ${profile.sports.length} sports on card',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}
