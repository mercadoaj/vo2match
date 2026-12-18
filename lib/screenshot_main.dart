import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'config/theme.dart';
import 'data/cebu_seed.dart';
import 'models/match_entry.dart';
import 'screens/chat/chat_stub_screen.dart';
import 'screens/discover/discover_screen.dart';
import 'screens/matches/match_celebration.dart';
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

  static const _labels = [
    'Sport chips',
    'Discover',
    'Match celebration',
    'Matches list',
    'Edit profile',
    'Chat stub',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_labels[tab]),
        actions: [
          TextButton(
            onPressed: () => setState(() => tab = (tab + 1) % _labels.length),
            child: const Text('Next'),
          ),
        ],
      ),
      body: switch (tab) {
        0 => const _ChipsShot(),
        1 => _DeckShot(),
        2 => _CelebrationShot(),
        3 => _MatchesShot(),
        4 => const _EditShot(),
        _ => _ChatShot(),
      },
    );
  }
}

class _ChipsShot extends StatelessWidget {
  const _ChipsShot();

  @override
  Widget build(BuildContext context) {
    final selected = <String>{
      'Running',
      'Hyrox',
      'Cycling',
      'Strength Training',
      'Swimming',
    };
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
          onChanged: (_) {},
        ),
        const SizedBox(height: 24),
        Text('Card preview', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        SportChipDisplay(sports: selected.toList()..sort()),
      ],
    );
  }
}

class _DeckShot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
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

class _CelebrationShot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final me = demoSelfProfile();
    final other = cebuSeedAthletes().first;
    final match = MatchEntry(
      id: 'shot-match',
      other: other,
      createdAt: DateTime.now(),
    );
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.72),
      child: MatchCelebration(
        match: match,
        me: me,
        onKeepSwiping: () {},
        onOpenChat: () {},
      ),
    );
  }
}

class _MatchesShot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = cebuSeedAthletes().take(4).toList();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final other = items[index];
        return Material(
          color: Vo2Colors.surface,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    other.primaryPhoto,
                    width: 72,
                    height: 88,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${other.displayName}, ${other.age}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        other.sports.take(3).join(' · '),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Vo2Colors.inkSoft,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Matched just now',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Vo2Colors.heart,
                            ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chat_bubble_outline, color: Vo2Colors.inkSoft),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EditShot extends StatelessWidget {
  const _EditShot();

  @override
  Widget build(BuildContext context) {
    final me = demoSelfProfile();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text('Edit profile', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        TextField(
          readOnly: true,
          controller: TextEditingController(text: me.displayName),
          decoration: const InputDecoration(labelText: 'Display name'),
        ),
        const SizedBox(height: 12),
        TextField(
          readOnly: true,
          controller: TextEditingController(text: me.bio),
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Short bio'),
        ),
        const SizedBox(height: 16),
        Text('Sports', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        SportChipPicker(
          selected: me.sports.toSet(),
          onChanged: (_) {},
        ),
        const SizedBox(height: 16),
        TextField(
          readOnly: true,
          controller: TextEditingController(text: '${me.vo2max}'),
          decoration: const InputDecoration(labelText: 'VO₂max (optional)'),
        ),
        const SizedBox(height: 12),
        TextField(
          readOnly: true,
          controller: TextEditingController(text: me.city),
          decoration: const InputDecoration(labelText: 'City'),
        ),
        const SizedBox(height: 20),
        const FilledButton(onPressed: null, child: Text('Save changes')),
      ],
    );
  }
}

class _ChatShot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final match = MatchEntry(
      id: 'shot-chat',
      other: cebuSeedAthletes().first,
      createdAt: DateTime.now(),
    );
    return ChatStubScreen(match: match);
  }
}
