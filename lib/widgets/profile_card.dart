import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../config/theme.dart';
import '../models/profile.dart';
import 'sport_chips.dart';

/// Discover deck card — Stitch layout: photo, VO2max badge, sports, race.
class DiscoverProfileCard extends StatelessWidget {
  const DiscoverProfileCard({super.key, required this.profile});

  final AthleteProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Vo2Colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Vo2Colors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Photo(url: profile.primaryPhoto),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (profile.lookingFor != null &&
                          profile.lookingFor!.isNotEmpty)
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Vo2Colors.mintSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Vo2Colors.mint,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    profile.lookingFor!,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.lexend(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Vo2Colors.mint,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (profile.vo2max != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Vo2Colors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Vo2Colors.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.favorite,
                                size: 16,
                                color: Vo2Colors.heart,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'VO₂max',
                                style: GoogleFonts.lexend(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Vo2Colors.inkSoft,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                profile.vo2max!.toStringAsFixed(0),
                                style: GoogleFonts.jetBrainsMono(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Vo2Colors.heart,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${profile.displayName.toUpperCase()}, ${profile.age}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.barlowCondensed(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Vo2Colors.ink,
                      letterSpacing: -0.25,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 16,
                        color: Vo2Colors.heart,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          profile.city,
                          style: GoogleFonts.lexend(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Vo2Colors.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SportChipDisplay(
                    sports: profile.sports,
                    compact: true,
                    maxVisible: 4,
                  ),
                  if (profile.raceName != null &&
                      profile.raceName!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Vo2Colors.creamDeep,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Vo2Colors.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.flag,
                            size: 16,
                            color: Vo2Colors.heart,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Next: ${profile.raceName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.lexend(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Vo2Colors.ink,
                              ),
                            ),
                          ),
                          if (profile.raceDate != null)
                            Text(
                              DateFormat.yMMM().format(profile.raceDate!),
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Vo2Colors.mint,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (profile.bio.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      profile.bio,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.lexend(
                        fontSize: 13,
                        color: Vo2Colors.inkSoft,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return const ColoredBox(
        color: Vo2Colors.surfaceMid,
        child: Center(
          child: Icon(Icons.person, size: 72, color: Vo2Colors.inkSoft),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, _) => const ColoredBox(color: Vo2Colors.surfaceMid),
      errorWidget: (_, _, _) => const ColoredBox(
        color: Vo2Colors.surfaceMid,
        child: Center(child: Icon(Icons.broken_image_outlined)),
      ),
    );
  }
}
