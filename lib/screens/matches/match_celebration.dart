import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../models/match_entry.dart';
import '../../models/profile.dart';

/// Full-screen mutual-like celebration. Returns `true` if user chose chat.
Future<bool?> showMatchCelebration(
  BuildContext context, {
  required MatchEntry match,
  required AthleteProfile me,
}) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss match',
    barrierColor: Colors.black.withValues(alpha: 0.72),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (context, anim, secondary) {
      return MatchCelebration(
        match: match,
        me: me,
        onKeepSwiping: () => Navigator.of(context).pop(false),
        onOpenChat: () => Navigator.of(context).pop(true),
      );
    },
    transitionBuilder: (context, anim, secondary, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(scale: curved, child: child),
      );
    },
  );
}

class MatchCelebration extends StatelessWidget {
  const MatchCelebration({
    super.key,
    required this.match,
    required this.me,
    required this.onKeepSwiping,
    required this.onOpenChat,
  });

  final MatchEntry match;
  final AthleteProfile me;
  final VoidCallback onKeepSwiping;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    final other = match.other;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Material(
            color: Vo2Colors.surface,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "IT'S A MATCH",
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Vo2Colors.heart,
                          letterSpacing: 1.6,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You and ${other.displayName} both liked each other.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Vo2Colors.inkSoft,
                        ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Avatar(url: me.primaryPhoto, label: me.displayName),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.favorite,
                          color: Vo2Colors.heart,
                          size: 36,
                        ),
                      ),
                      _Avatar(url: other.primaryPhoto, label: other.displayName),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onOpenChat,
                      child: const Text('Say hello'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: onKeepSwiping,
                      child: const Text('Keep swiping'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.url, required this.label});

  final String url;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipOval(
          child: url.isEmpty
              ? Container(
                  width: 96,
                  height: 96,
                  color: Vo2Colors.creamDeep,
                  child: const Icon(Icons.person, size: 40),
                )
              : CachedNetworkImage(
                  imageUrl: url,
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 110,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
  }
}
