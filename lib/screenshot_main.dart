import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'config/theme.dart';
import 'data/cebu_seed.dart';
import 'models/chat_message.dart';
import 'models/match_entry.dart';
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
    'Matches unread',
    'Edit profile',
    'Chat thread',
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
        3 => _MatchesUnreadShot(),
        4 => const _EditShot(),
        _ => _ChatThreadShot(),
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

class _MatchesUnreadShot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = cebuSeedAthletes().take(4).toList();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final other = items[index];
        final unread = index == 0 ? 2 : 0;
        final preview = index == 0
            ? 'Hyrox partner drills this weekend?'
            : index == 1
                ? 'You: Morning loop at Ayala?'
                : 'Say hi — start the chat';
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${other.displayName}, ${other.age}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: unread > 0
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                            ),
                          ),
                          if (unread > 0)
                            Container(
                              constraints: const BoxConstraints(
                                minWidth: 22,
                                minHeight: 22,
                              ),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: Vo2Colors.heart,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '$unread',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: unread > 0
                                  ? Vo2Colors.ink
                                  : Vo2Colors.inkSoft,
                              fontWeight: unread > 0
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        unread > 0 ? 'Just now' : 'Matched just now',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Vo2Colors.heart,
                            ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Vo2Colors.inkSoft),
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

class _ChatThreadShot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final other = cebuSeedAthletes().first;
    final now = DateTime.now();
    final messages = [
      ChatMessage(
        id: '1',
        matchId: 'shot',
        senderId: other.id,
        body: 'Matched! Want to pace a 10k this weekend?',
        createdAt: now.subtract(const Duration(minutes: 18)),
      ),
      ChatMessage(
        id: '2',
        matchId: 'shot',
        senderId: 'demo-self',
        body: 'I’m in — Ayala sunrise loop?',
        createdAt: now.subtract(const Duration(minutes: 12)),
      ),
      ChatMessage(
        id: '3',
        matchId: 'shot',
        senderId: other.id,
        body: 'Perfect. Bring the VO₂ energy.',
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
    ];

    return Column(
      children: [
        Material(
          color: Vo2Colors.cream,
          child: ListTile(
            leading: ClipOval(
              child: Image.network(
                other.primaryPhoto,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
              ),
            ),
            title: Text(
              other.displayName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(
              other.sports.take(2).join(' · '),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Vo2Colors.inkSoft,
                  ),
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[index];
              final mine = msg.senderId == 'demo-self';
              final bg = mine ? Vo2Colors.heart : Vo2Colors.surface;
              final fg = mine ? Colors.white : Vo2Colors.ink;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Align(
                  alignment:
                      mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(mine ? 16 : 4),
                          bottomRight: Radius.circular(mine ? 4 : 16),
                        ),
                        border: mine ? null : Border.all(color: Vo2Colors.line),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Text(
                          msg.body,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: fg,
                                    height: 1.35,
                                  ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Material(
          color: Vo2Colors.surface,
          elevation: 6,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    readOnly: true,
                    controller: TextEditingController(text: ''),
                    decoration: const InputDecoration(
                      hintText: 'Message…',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: null,
                  style: IconButton.styleFrom(
                    backgroundColor: Vo2Colors.heart,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
