import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vo2match/data/cebu_seed.dart';
import 'package:vo2match/services/chat_service.dart';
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

  test('send message persists history and updates match preview (demo)', () async {
    final profiles = ProfileService();
    final chat = ChatService();
    final state = AppState(profileService: profiles, chatService: chat);
    state.demoSignedIn = true;
    state.me = demoSelfProfile();

    final target = cebuSeedAthletes().firstWhere(
      (p) => p.id == ProfileService.demoInboundLikes.first,
    );
    final match = await state.swipe(target: target, liked: true);
    expect(match, isNotNull);

    final sent = await state.sendChatMessage(
      matchId: match!.id,
      body: '  Morning run?  ',
    );
    expect(sent.body, 'Morning run?');
    expect(state.matches.first.lastMessageBody, 'Morning run?');
    expect(state.matches.first.lastMessageSenderId, state.userId);
    expect(state.matches.first.unreadCount, 0);

    final history = await chat.fetchMessages(matchId: match.id);
    expect(history, hasLength(1));
    expect(history.first.body, 'Morning run?');
  });

  test('inbound message increments unread until marked read (demo)', () async {
    final profiles = ProfileService();
    final chat = ChatService();
    final state = AppState(profileService: profiles, chatService: chat);
    state.demoSignedIn = true;
    state.me = demoSelfProfile();

    final target = cebuSeedAthletes().firstWhere(
      (p) => p.id == ProfileService.demoInboundLikes.first,
    );
    final match = await state.swipe(target: target, liked: true);
    expect(match, isNotNull);

    // Simulate the other athlete sending (bypass sendChatMessage sender check).
    final inbound = await chat.sendMessage(
      matchId: match!.id,
      senderId: target.id,
      body: 'Hyrox tomorrow?',
    );
    state.onChatMessage(inbound);

    expect(state.matches.first.unreadCount, 1);
    expect(state.matches.first.lastMessageBody, 'Hyrox tomorrow?');
    expect(state.totalUnread, 1);

    state.setActiveChatMatchId(match.id);
    await state.markMatchRead(match.id);
    expect(state.matches.first.unreadCount, 0);
    expect(state.totalUnread, 0);
  });

  test('empty message is rejected (demo)', () async {
    final profiles = ProfileService();
    final chat = ChatService();
    final state = AppState(profileService: profiles, chatService: chat);
    state.demoSignedIn = true;
    state.me = demoSelfProfile();

    final target = cebuSeedAthletes().firstWhere(
      (p) => p.id == ProfileService.demoInboundLikes.first,
    );
    final match = await state.swipe(target: target, liked: true);

    expect(
      () => state.sendChatMessage(matchId: match!.id, body: '   '),
      throwsA(isA<StateError>()),
    );
  });
}
