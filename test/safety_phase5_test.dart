import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vo2match/data/cebu_seed.dart';
import 'package:vo2match/data/report_reasons.dart';
import 'package:vo2match/services/chat_service.dart';
import 'package:vo2match/services/profile_service.dart';
import 'package:vo2match/services/safety_service.dart';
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

  test('block removes match and excludes from deck (demo)', () async {
    final profiles = ProfileService();
    final chat = ChatService();
    final safety = SafetyService();
    final state = AppState(
      profileService: profiles,
      chatService: chat,
      safetyService: safety,
    );
    state.demoSignedIn = true;
    state.me = demoSelfProfile();
    await state.refreshDeck();

    final target = cebuSeedAthletes().firstWhere(
      (p) => p.id == ProfileService.demoInboundLikes.first,
    );
    expect(state.deck.any((p) => p.id == target.id), isTrue);

    final match = await state.swipe(target: target, liked: true);
    expect(match, isNotNull);
    expect(state.matches.any((m) => m.other.id == target.id), isTrue);

    await state.sendChatMessage(matchId: match!.id, body: 'Hey!');
    await state.blockUser(target.id);

    expect(state.blockedIds.contains(target.id), isTrue);
    expect(state.matches.any((m) => m.other.id == target.id), isFalse);
    expect(state.deck.any((p) => p.id == target.id), isFalse);

    await state.refreshDeck();
    expect(state.deck.any((p) => p.id == target.id), isFalse);
  });

  test('report stores reason; alsoBlock hides athlete (demo)', () async {
    final profiles = ProfileService();
    final safety = SafetyService();
    final state = AppState(
      profileService: profiles,
      safetyService: safety,
    );
    state.demoSignedIn = true;
    state.me = demoSelfProfile();
    await state.refreshDeck();

    final target = cebuSeedAthletes().firstWhere(
      (p) => p.id == 'a1000000-0000-4000-8000-000000000003',
    );

    await state.reportUser(
      targetId: target.id,
      reason: ReportReasons.spam,
      details: 'Looks automated',
      alsoBlock: true,
    );

    expect(safety.demoReports, hasLength(1));
    expect(safety.demoReports.first['reason'], ReportReasons.spam);
    expect(state.blockedIds.contains(target.id), isTrue);
    expect(state.deck.any((p) => p.id == target.id), isFalse);
  });

  test('chat send refused after block (demo)', () async {
    final profiles = ProfileService();
    final chat = ChatService();
    final safety = SafetyService();
    final state = AppState(
      profileService: profiles,
      chatService: chat,
      safetyService: safety,
    );
    state.demoSignedIn = true;
    state.me = demoSelfProfile();

    final target = cebuSeedAthletes().firstWhere(
      (p) => p.id == ProfileService.demoInboundLikes.first,
    );
    final match = await state.swipe(target: target, liked: true);
    expect(match, isNotNull);

    await state.blockUser(target.id);

    // Match is gone locally; simulate stale send against blocked id.
    await safety.blockUser(blockerId: state.userId!, blockedId: target.id);
    final blocked = await state.isChatBlocked(target.id);
    expect(blocked, isTrue);
  });

  test('cebu seed has 40 athletes (20F / 20M)', () {
    final all = cebuSeedAthletes();
    expect(all, hasLength(40));
    expect(all.where((p) => p.gender == 'female'), hasLength(20));
    expect(all.where((p) => p.gender == 'male'), hasLength(20));
    expect(all.every((p) => p.city == 'Cebu City'), isTrue);
    expect(all.every((p) => p.sports.isNotEmpty), isTrue);
    expect(all.every((p) => p.onboardingComplete), isTrue);
  });
}
