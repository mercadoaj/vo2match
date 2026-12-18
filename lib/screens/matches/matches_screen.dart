import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/match_entry.dart';
import '../../state/app_state.dart';
import '../chat/chat_stub_screen.dart';

class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key, required this.appState});

  final AppState appState;

  void _openChat(BuildContext context, MatchEntry match) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatStubScreen(match: match),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final items = appState.matches;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Matches'),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: () => appState.refreshMatches(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: items.isEmpty
              ? _EmptyMatches(likedCount: appState.likedIds.length)
              : RefreshIndicator(
                  onRefresh: () => appState.refreshMatches(),
                  color: Vo2Colors.heart,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final match = items[index];
                      final other = match.other;
                      return Material(
                        color: Vo2Colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _openChat(context, match),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: other.primaryPhoto.isEmpty
                                      ? Container(
                                          width: 72,
                                          height: 88,
                                          color: Vo2Colors.creamDeep,
                                          child: const Icon(Icons.person),
                                        )
                                      : CachedNetworkImage(
                                          imageUrl: other.primaryPhoto,
                                          width: 72,
                                          height: 88,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${other.displayName}, ${other.age}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        other.sports.take(3).join(' · '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Vo2Colors.inkSoft,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Matched ${DateFormat.MMMd().add_jm().format(match.createdAt.toLocal())}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              color: Vo2Colors.heart,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chat_bubble_outline,
                                  color: Vo2Colors.inkSoft,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        );
      },
    );
  }
}

class _EmptyMatches extends StatelessWidget {
  const _EmptyMatches({required this.likedCount});

  final int likedCount;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.favorite_border, size: 56, color: Vo2Colors.heart),
            const SizedBox(height: 16),
            Text(
              'No matches yet',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              likedCount == 0
                  ? 'Like athletes on Discover. When they like you back, they land here.'
                  : 'You’ve liked $likedCount athlete${likedCount == 1 ? '' : 's'}. Mutual likes will show up here.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Vo2Colors.inkSoft,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
