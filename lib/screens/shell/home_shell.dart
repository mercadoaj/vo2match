import 'package:material_ui/material_ui.dart';

import '../../config/theme.dart';
import '../../state/app_state.dart';
import '../discover/discover_screen.dart';
import '../matches/matches_screen.dart';
import '../me/me_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.appState});

  final AppState appState;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Ensure Matches is warm after onboarding / cold start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.appState.refreshMatches();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DiscoverScreen(appState: widget.appState),
      MatchesScreen(appState: widget.appState),
      MeScreen(appState: widget.appState),
    ];

    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final unread = widget.appState.totalUnread;
        return Scaffold(
          body: IndexedStack(index: _index, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) {
              setState(() => _index = i);
              if (i == 1) {
                widget.appState.refreshMatches();
              }
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Discover',
              ),
              NavigationDestination(
                icon: _MatchesIcon(unread: unread, selected: false),
                selectedIcon: _MatchesIcon(unread: unread, selected: true),
                label: 'Matches',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MatchesIcon extends StatelessWidget {
  const _MatchesIcon({required this.unread, required this.selected});

  final int unread;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(selected ? Icons.chat_bubble : Icons.chat_bubble_outline);
    if (unread <= 0) return icon;
    return Badge(
      backgroundColor: Vo2Colors.heart,
      label: Text(unread > 99 ? '99+' : '$unread'),
      child: icon,
    );
  }
}
