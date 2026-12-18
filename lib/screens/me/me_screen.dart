import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/discover_show_me.dart';
import '../../state/app_state.dart';
import '../../widgets/show_me_picker.dart';
import '../../widgets/sport_chips.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final me = appState.me;
    if (me == null) {
      return const Scaffold(body: Center(child: Text('No profile')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Me'),
        actions: [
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
          const SizedBox(height: 24),
          ShowMePicker(
            value: me.showMe,
            onChanged: (next) async {
              if (DiscoverShowMe.normalize(next) ==
                  DiscoverShowMe.normalize(me.showMe)) {
                return;
              }
              try {
                await appState.updateShowMe(next);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Discover will show ${DiscoverShowMe.label(next).toLowerCase()}.',
                    ),
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$e')),
                );
              }
            },
          ),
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
          if (me.photoUrls.length > 1) ...[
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
  }
}
