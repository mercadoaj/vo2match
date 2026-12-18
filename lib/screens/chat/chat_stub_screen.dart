import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../models/match_entry.dart';

/// Phase 4 placeholder — opens from Matches or match celebration.
class ChatStubScreen extends StatelessWidget {
  const ChatStubScreen({super.key, required this.match});

  final MatchEntry match;

  @override
  Widget build(BuildContext context) {
    final other = match.other;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipOval(
              child: other.primaryPhoto.isEmpty
                  ? Container(
                      width: 36,
                      height: 36,
                      color: Vo2Colors.creamDeep,
                      child: const Icon(Icons.person, size: 20),
                    )
                  : CachedNetworkImage(
                      imageUrl: other.primaryPhoto,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                other.displayName,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.chat_bubble_outline, size: 56, color: Vo2Colors.heart),
              const SizedBox(height: 16),
              Text(
                'Chat with ${other.displayName}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Realtime messaging lands in Phase 4. You’re matched — come back soon to say hi.',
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
