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
            title: const Text('MATCHES & PACE'),
            actions: [
              if (items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Center(
                    child: Text(
                      '${items.length} Active',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Vo2Colors.heart,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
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
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      if (items.isNotEmpty) ...[
                        Text(
                          'NEW MATCHES',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: Vo2Colors.inkSoft,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: items.length.clamp(0, 8),
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              final match = items[index];
                              final other = match.other;
                              return InkWell(
                                onTap: () => _openChat(context, match),
                                borderRadius: BorderRadius.circular(12),
                                child: SizedBox(
                                  width: 72,
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Vo2Colors.heart,
                                            width: 2,
                                          ),
                                        ),
                                        padding: const EdgeInsets.all(2),
                                        child: ClipOval(
                                          child: other.primaryPhoto.isEmpty
                                              ? const ColoredBox(
                                                  color: Vo2Colors.creamDeep,
                                                  child: Icon(Icons.person),
                                                )
                                              : CachedNetworkImage(
                                                  imageUrl: other.primaryPhoto,
                                                  fit: BoxFit.cover,
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        other.displayName.split(' ').first,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'MESSAGES',
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: Vo2Colors.inkSoft,
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      for (final match in items) ...[
                        Material(
                          color: Vo2Colors.creamDeep,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openChat(context, match),
                            onLongPress: () => _openProfile(context, match),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  ClipOval(
                                    child: match.other.primaryPhoto.isEmpty
                                        ? Container(
                                            width: 48,
                                            height: 48,
                                            color: Vo2Colors.creamDeep,
                                            child: const Icon(Icons.person),
                                          )
                                        : CachedNetworkImage(
                                            imageUrl: match.other.primaryPhoto,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                match.other.displayName,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          match.hasUnread
                                                              ? FontWeight.w700
                                                              : FontWeight
                                                                  .w600,
                                                    ),
                                              ),
                                            ),
                                            Text(
                                              _timeLabel(match),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelSmall
                                                  ?.copyWith(
                                                    color: match.hasUnread
                                                        ? Vo2Colors.heart
                                                        : Vo2Colors.inkSoft,
                                                  ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                _previewText(match, selfId),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: match.hasUnread
                                                          ? Vo2Colors.ink
                                                          : Vo2Colors.inkSoft,
                                                      fontWeight:
                                                          match.hasUnread
                                                              ? FontWeight.w600
                                                              : FontWeight
                                                                  .w400,
                                                    ),
                                              ),
                                            ),
                                            if (match.hasUnread) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 10,
                                                height: 10,
                                                decoration:
                                                    const BoxDecoration(
                                                  color: Vo2Colors.heart,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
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
