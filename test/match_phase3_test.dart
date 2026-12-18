import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vo2match/data/cebu_seed.dart';
import 'package:vo2match/services/profile_service.dart';
import 'package:vo2match/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    dotenv.loadFromString(envString: '''
SUPABASE_URL=
SUPABASE_ANON_KEY=
DEMO_MODE=true
''');
  });

  test('mutual like with inbound seed creates match (demo)', () async {
    final profiles = ProfileService();
    final state = AppState(profileService: profiles);
    state.demoSignedIn = true;
    state.me = demoSelfProfile();

    final target = cebuSeedAthletes().firstWhere(
      (p) => p.id == ProfileService.demoInboundLikes.first,
    );
    final match = await state.swipe(target: target, liked: true);

    expect(match, isNotNull);
    expect(match!.other.id, target.id);
    expect(state.matches, isNotEmpty);
    expect(state.pendingCelebration?.other.id, target.id);
  });

  test('like without inbound seed does not match (demo)', () async {
    final profiles = ProfileService();
    final state = AppState(profileService: profiles);
    state.demoSignedIn = true;
    state.me = demoSelfProfile();

    final target = cebuSeedAthletes().firstWhere(
      (p) => !ProfileService.demoInboundLikes.contains(p.id),
    );
    final match = await state.swipe(target: target, liked: true);

    expect(match, isNull);
    expect(state.matches, isEmpty);
    expect(state.pendingCelebration, isNull);
  });

  test('updateMe persists profile fields in demo', () async {
    final state = AppState();
    state.demoSignedIn = true;
    state.me = demoSelfProfile();

    final next = state.me!.copyWith(
      displayName: 'Pace Partner',
      bio: 'Edited bio',
      city: 'Cebu City',
      sports: const ['Running', 'Yoga'],
      vo2max: 51.5,
      raceName: 'Cebu Marathon',
      showMe: 'women',
    );
    await state.updateMe(next);

    expect(state.me!.displayName, 'Pace Partner');
    expect(state.me!.bio, 'Edited bio');
    expect(state.me!.sports, ['Running', 'Yoga']);
    expect(state.me!.vo2max, 51.5);
    expect(state.me!.showMe, 'women');
  });
}
