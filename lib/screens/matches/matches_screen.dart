import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/match_entry.dart';
import '../../state/app_state.dart';
import '../chat/chat_screen.dart';
import '../profile/other_profile_screen.dart';

class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key, required this.appState});

  final AppState appState;

  void _openChat(BuildContext context, MatchEntry match) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(appState: appState, match: match),
      ),
    );
  }

  void _openProfile(BuildContext context, MatchEntry match) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OtherProfileScreen(
          appState: appState,
          profile: match.other,
          matchId: match.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final items = appState.matches;
        final selfId = appState.userId;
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
                      final preview = _previewText(match, selfId);
                      return Material(
                        color: Vo2Colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _openChat(context, match),
                          onLongPress: () => _openProfile(context, match),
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
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${other.displayName}, ${other.age}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: match.hasUnread
                                                        ? FontWeight.w800
                                                        : FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          if (match.hasUnread)
                                            _UnreadBadge(
                                              count: match.unreadCount,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        preview,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: match.hasUnread
                                                  ? Vo2Colors.ink
                                                  : Vo2Colors.inkSoft,
                                              fontWeight: match.hasUnread
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _timeLabel(match),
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
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.chevron_right,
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

  String _previewText(MatchEntry match, String? selfId) {
    final body = match.lastMessageBody?.trim();
    if (body == null || body.isEmpty) {
      return 'Say hi — start the chat';
    }
    final mine =
        selfId != null && match.lastMessageSenderId == selfId;
    return mine ? 'You: $body' : body;
  }

  String _timeLabel(MatchEntry match) {
    final at = match.lastMessageAt ?? match.createdAt;
    if (match.lastMessageAt == null) {
      return 'Matched ${DateFormat.MMMd().add_jm().format(at.toLocal())}';
    }
    return DateFormat.MMMd().add_jm().format(at.toLocal());
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: Vo2Colors.heart,
        borderRadius: BorderRadius.circular(11),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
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
