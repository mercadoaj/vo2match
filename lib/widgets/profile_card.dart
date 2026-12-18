import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../config/theme.dart';
import '../models/profile.dart';
import 'sport_chips.dart';

/// Discover deck card — sports chips are visible, not storage-only.
class DiscoverProfileCard extends StatelessWidget {
  const DiscoverProfileCard({super.key, required this.profile});

  final AthleteProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Vo2Colors.ink.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Photo(url: profile.primaryPhoto),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xCC1A1C1E),
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${profile.displayName}, ${profile.age}',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile.city,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                ),
                if (profile.vo2max != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'VO₂max ${profile.vo2max!.toStringAsFixed(1)}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
                if (profile.raceName != null && profile.raceName!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    _raceLine(profile),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                ],
                const SizedBox(height: 12),
                SportChipDisplay(
                  sports: profile.sports,
                  compact: true,
                  maxVisible: 6,
                ),
                if (profile.bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    profile.bio,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _raceLine(AthleteProfile p) {
    final date = p.raceDate == null
        ? ''
        : ' · ${DateFormat.MMMd().format(p.raceDate!)}';
    return '${p.raceName}$date';
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const ColoredBox(
        color: Vo2Colors.creamDeep,
        child: Center(
          child: Icon(Icons.person, size: 72, color: Vo2Colors.inkSoft),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, _) => const ColoredBox(color: Vo2Colors.creamDeep),
      errorWidget: (_, _, _) => const ColoredBox(
        color: Vo2Colors.creamDeep,
        child: Center(child: Icon(Icons.broken_image_outlined)),
      ),
    );
  }
}
