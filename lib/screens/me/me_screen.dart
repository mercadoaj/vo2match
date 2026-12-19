import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../config/env.dart';
import '../../config/theme.dart';
import '../../models/discover_show_me.dart';
import '../../state/app_state.dart';
import '../../widgets/sport_chips.dart';
import 'edit_profile_screen.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key, required this.appState});

  final AppState appState;

  Future<void> _openEditor(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(appState: appState),
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final me = appState.me;
        if (me == null) {
          return const Scaffold(body: Center(child: Text('No profile')));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('PROFILE'),
            actions: [
              TextButton(
                onPressed: () => _openEditor(context),
                child: const Text('Edit'),
              ),
              TextButton(
                onPressed: () async {
                  await appState.signOut();
                },
                child: const Text('Sign out'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: me.primaryPhoto.isEmpty
                      ? Container(
                          width: 160,
                          height: 200,
                          color: Vo2Colors.creamDeep,
                          child: const Icon(Icons.person, size: 64),
                        )
                      : CachedNetworkImage(
                          imageUrl: me.primaryPhoto,
                          width: 160,
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${me.displayName}, ${me.age}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                me.city,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Vo2Colors.inkSoft,
                    ),
              ),
              if (me.vo2max != null) ...[
                const SizedBox(height: 8),
                Text(
                  'VO₂max ${me.vo2max!.toStringAsFixed(1)}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Vo2Colors.heart,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
              if (me.raceName != null && me.raceName!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  me.raceDate == null
                      ? me.raceName!
                      : '${me.raceName} · ${DateFormat.yMMMd().format(me.raceDate!)}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 16),
              Center(
                child: FilledButton.icon(
                  onPressed: () => _openEditor(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit profile'),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Show me on Discover',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                DiscoverShowMe.label(me.showMe),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Vo2Colors.heart,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              if (AppEnv.testingResetSwipes) ...[
                const SizedBox(height: 24),
                Text('Testing', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Reset clears your like and pass history so people show up in Discover again. '
                  'Hidden unless DEMO_MODE or TESTING_RESET_SWIPES (debug).',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Vo2Colors.inkSoft,
                      ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: appState.busy
                      ? null
                      : () => _confirmResetSwipes(context, appState),
                  icon: const Icon(Icons.restart_alt),
                  label: Text(
                    appState.busy ? 'Working…' : 'Reset swiped people',
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text('Sports', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              SportChipDisplay(sports: me.sports),
              const SizedBox(height: 20),
              Text('Bio', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                me.bio.isEmpty ? '—' : me.bio,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (me.photoUrls.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Photos', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: me.photoUrls.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: me.photoUrls[i],
                        width: 90,
                        height: 110,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

Future<void> _confirmResetSwipes(BuildContext context, AppState appState) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Reset swiped people?'),
      content: const Text(
        'This clears your likes and passes so Discover can show those athletes again. Existing matches are kept on live accounts; demo matches reset too.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Reset'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  try {
    await appState.resetSwipeHistory();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Swipe history cleared. Check Discover.')),
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$e')),
    );
  }
}
