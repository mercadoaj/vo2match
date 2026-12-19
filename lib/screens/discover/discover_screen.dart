import 'package:material_ui/material_ui.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';

import '../../config/theme.dart';
import '../../models/profile.dart';
import '../../state/app_state.dart';
import '../../widgets/profile_card.dart';
import '../chat/chat_screen.dart';
import '../matches/match_celebration.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _controller = CardSwiperController();
  bool _showingCelebration = false;
  String? _refreshError;

  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_onAppState);
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onAppState);
    _controller.dispose();
    super.dispose();
  }

  void _onAppState() {
    final pending = widget.appState.pendingCelebration;
    if (pending == null || _showingCelebration || !mounted) return;
    final me = widget.appState.me;
    if (me == null) return;
    _showingCelebration = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final openChat = await showMatchCelebration(
        context,
        match: pending,
        me: me,
      );
      widget.appState.clearPendingCelebration();
      _showingCelebration = false;
      if (!mounted) return;
      if (openChat == true) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ChatScreen(
              appState: widget.appState,
              match: pending,
            ),
          ),
        );
      }
    });
  }

  Future<bool> _onSwipe(
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
  ) async {
    final deck = widget.appState.deck;
    if (previousIndex < 0 || previousIndex >= deck.length) return false;
    final target = deck[previousIndex];
    final liked = direction == CardSwiperDirection.right;
    try {
      await widget.appState.swipe(target: target, liked: liked);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Swipe didn’t save. Check connection.')),
        );
      }
    }
    return true;
  }

  Future<void> _refresh() async {
    setState(() => _refreshError = null);
    try {
      await widget.appState.refreshDeck();
    } catch (_) {
      if (mounted) {
        setState(() => _refreshError = 'Couldn’t refresh. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final deck = widget.appState.deck;
        return Scaffold(
          appBar: AppBar(
            title: const Text('vo2match'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Center(
                  child: Text(
                    'Cebu',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: Vo2Colors.inkSoft,
                        ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                children: [
                  if (_refreshError != null) ...[
                    Material(
                      color: Vo2Colors.creamDeep,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.wifi_off_rounded,
                              color: Vo2Colors.inkSoft,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _refreshError!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: Vo2Colors.inkSoft),
                              ),
                            ),
                            TextButton(
                              onPressed: _refresh,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Expanded(
                    child: deck.isEmpty
                        ? _EmptyDeck(onRetry: _refresh)
                        : Column(
                            children: [
                              Expanded(
                                child: CardSwiper(
                                  key: ValueKey(
                                    deck.map((e) => e.id).join(','),
                                  ),
                                  controller: _controller,
                                  cardsCount: deck.length,
                                  numberOfCardsDisplayed:
                                      deck.length < 3 ? deck.length : 3,
                                  isLoop: false,
                                  padding: EdgeInsets.zero,
                                  onSwipe: _onSwipe,
                                  cardBuilder: (
                                    context,
                                    index,
                                    horizontalThresholdPercentage,
                                    verticalThresholdPercentage,
                                  ) {
                                    return DiscoverProfileCard(
                                      profile: deck[index],
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                              _ActionRow(
                                onPass: () => _controller
                                    .swipe(CardSwiperDirection.left),
                                onLike: () => _controller
                                    .swipe(CardSwiperDirection.right),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.onPass, required this.onLike});

  final VoidCallback onPass;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Material(
          color: Vo2Colors.surface,
          shape: const CircleBorder(),
          elevation: 1,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPass,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Vo2Colors.line),
              ),
              child: const Icon(Icons.close, color: Vo2Colors.inkSoft, size: 28),
            ),
          ),
        ),
        const SizedBox(width: 28),
        Material(
          color: Vo2Colors.heart,
          shape: const CircleBorder(),
          elevation: 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onLike,
            child: const SizedBox(
              width: 56,
              height: 56,
              child: Icon(Icons.favorite, color: Colors.white, size: 28),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyDeck extends StatelessWidget {
  const _EmptyDeck({this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.directions_run, size: 64, color: Vo2Colors.heart),
            const SizedBox(height: 16),
            Text(
              'No more athletes nearby',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'You’ve swiped through the Cebu deck for now. Check back later or refresh.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Vo2Colors.inkSoft,
                  ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Helper for tests / screenshots — expose card with known profile.
class DiscoverCardPreview extends StatelessWidget {
  const DiscoverCardPreview({super.key, required this.profile});
  final AthleteProfile profile;

  @override
  Widget build(BuildContext context) {
    return DiscoverProfileCard(profile: profile);
  }
}
