import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../state/app_state.dart';

/// Phase 2 placeholder — mutual match list lands in Phase 3.
class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final likes = appState.likedIds.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Matches')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite_border, size: 56, color: Vo2Colors.heart),
              const SizedBox(height: 16),
              Text(
                'Mutual matches soon',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                likes == 0
                    ? 'Like athletes on Discover. When they like you back, they’ll land here (Phase 3).'
                    : 'You’ve liked $likes athlete${likes == 1 ? '' : 's'}. Mutual matches unlock chat in Phase 3.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Vo2Colors.inkSoft,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
