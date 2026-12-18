import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/profile.dart';
import '../../state/app_state.dart';
import '../../widgets/sport_chips.dart';
import '../safety/report_sheet.dart';

/// Read-only athlete profile with Block / Report actions.
class OtherProfileScreen extends StatelessWidget {
  const OtherProfileScreen({
    super.key,
    required this.appState,
    required this.profile,
    this.matchId,
  });

  final AppState appState;
  final AthleteProfile profile;

  /// When opened from a match/chat, used to leave chat after block.
  final String? matchId;

  Future<void> _block(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Block ${profile.displayName}?'),
        content: const Text(
          'They’ll leave your Discover deck and Matches. You won’t be able to message each other.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await appState.blockUser(profile.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${profile.displayName} blocked.')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  Future<void> _report(BuildContext context) async {
    final submission = await showReportSheet(
      context,
      displayName: profile.displayName,
    );
    if (submission == null || !context.mounted) return;
    try {
      await appState.reportUser(
        targetId: profile.id,
        reason: submission.reason,
        details: submission.details,
        alsoBlock: submission.alsoBlock,
      );
      if (!context.mounted) return;
      final msg = submission.alsoBlock
          ? 'Report submitted. ${profile.displayName} was also blocked.'
          : 'Report submitted. Thanks for helping keep vo2match safe.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      if (submission.alsoBlock) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(profile.displayName),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'report') {
                _report(context);
              } else if (value == 'block') {
                _block(context);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'report', child: Text('Report')),
              PopupMenuItem(value: 'block', child: Text('Block')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: profile.primaryPhoto.isEmpty
                  ? Container(
                      width: 200,
                      height: 260,
                      color: Vo2Colors.creamDeep,
                      child: const Icon(Icons.person, size: 72),
                    )
                  : CachedNetworkImage(
                      imageUrl: profile.primaryPhoto,
                      width: 200,
                      height: 260,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${profile.displayName}, ${profile.age}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            profile.city,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Vo2Colors.inkSoft,
                ),
          ),
          if (profile.vo2max != null) ...[
            const SizedBox(height: 8),
            Text(
              'VO₂max ${profile.vo2max!.toStringAsFixed(1)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Vo2Colors.heart,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
          if (profile.raceName != null && profile.raceName!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              profile.raceDate == null
                  ? profile.raceName!
                  : '${profile.raceName} · ${DateFormat.yMMMd().format(profile.raceDate!)}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 20),
          Text('Sports', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          SportChipDisplay(sports: profile.sports),
          const SizedBox(height: 20),
          Text('Bio', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            profile.bio.isEmpty ? '—' : profile.bio,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (profile.photoUrls.length > 1) ...[
            const SizedBox(height: 20),
            Text('Photos', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: profile.photoUrls.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: profile.photoUrls[i],
                    width: 90,
                    height: 110,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: () => _report(context),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Report'),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: () => _block(context),
            icon: const Icon(Icons.block),
            label: const Text('Block'),
            style: FilledButton.styleFrom(
              foregroundColor: Vo2Colors.heartDeep,
            ),
          ),
        ],
      ),
    );
  }
}
