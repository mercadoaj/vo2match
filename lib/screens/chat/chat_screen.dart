import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/env.dart';
import '../../config/theme.dart';
import '../../models/chat_message.dart';
import '../../models/match_entry.dart';
import '../../services/supabase_bootstrap.dart';
import '../../state/app_state.dart';
import '../profile/other_profile_screen.dart';
import '../safety/report_sheet.dart';

/// Realtime text chat for one mutual match.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.appState,
    required this.match,
  });

  final AppState appState;
  final MatchEntry match;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();

  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _sending = false;
  bool _blocked = false;
  String? _error;
  RealtimeChannel? _channel;

  String get _selfId => widget.appState.userId ?? '';
  MatchEntry get _match => widget.match;

  @override
  void initState() {
    super.initState();
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    unawaited(_channel?.unsubscribe());
    widget.appState.setActiveChatMatchId(null);
    _controller.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    widget.appState.setActiveChatMatchId(_match.id);
    try {
      final blocked =
          await widget.appState.isChatBlocked(_match.other.id);
      final msgs = await widget.appState.chat.fetchMessages(matchId: _match.id);
      if (!mounted) return;
      setState(() {
        _blocked = blocked;
        _messages = msgs;
        _loading = false;
      });
      if (!blocked) {
        await widget.appState.markMatchRead(_match.id);
        _subscribe();
      }
      _scrollToBottom(animate: false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OtherProfileScreen(
          appState: widget.appState,
          profile: _match.other,
          matchId: _match.id,
        ),
      ),
    );
  }

  Future<void> _block() async {
    final name = _match.other.displayName;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Block $name?'),
        content: const Text(
          'They’ll leave Matches and Discover. Messaging stops both ways.',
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
    if (confirmed != true || !mounted) return;
    try {
      await widget.appState.blockUser(_match.other.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name blocked.')),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _report() async {
    final submission = await showReportSheet(
      context,
      displayName: _match.other.displayName,
    );
    if (submission == null || !mounted) return;
    try {
      await widget.appState.reportUser(
        targetId: _match.other.id,
        reason: submission.reason,
        details: submission.details,
        alsoBlock: submission.alsoBlock,
      );
      if (!mounted) return;
      final name = _match.other.displayName;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            submission.alsoBlock
                ? 'Report submitted. $name was also blocked.'
                : 'Report submitted. Thanks for keeping vo2match safe.',
          ),
        ),
      );
      if (submission.alsoBlock) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  void _subscribe() {
    if (AppEnv.demoMode) return;
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) return;

    unawaited(_channel?.unsubscribe());
    _channel = client
        .channel('messages-${_match.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'match_id',
            value: _match.id,
          ),
          callback: (payload) {
            final msg = ChatMessage.fromRow(
              Map<String, dynamic>.from(payload.newRecord),
            );
            _onIncoming(msg);
          },
        )
        .subscribe();
  }

  void _onIncoming(ChatMessage msg) {
    if (!mounted) return;
    final exists = _messages.any((m) => m.id == msg.id);
    if (exists) return;
    setState(() => _messages = [..._messages, msg]);
    widget.appState.onChatMessage(msg);
    if (!msg.isMine(_selfId)) {
      unawaited(widget.appState.markMatchRead(_match.id));
    }
    _scrollToBottom();
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty || _sending || _blocked) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final msg = await widget.appState.sendChatMessage(
        matchId: _match.id,
        body: text,
      );
      _controller.clear();
      if (!mounted) return;
      // Demo has no Realtime — append locally. Live may also get Realtime echo.
      final exists = _messages.any((m) => m.id == msg.id);
      if (!exists) {
        setState(() => _messages = [..._messages, msg]);
      }
      _scrollToBottom();
      _focus.requestFocus();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final target = _scroll.position.maxScrollExtent;
      if (animate) {
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      } else {
        _scroll.jumpTo(target);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final other = _match.other;
    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          onTap: _openProfile,
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              ClipOval(
                child: other.primaryPhoto.isEmpty
                    ? Container(
                        width: 36,
                        height: 36,
                        color: Vo2Colors.creamDeep,
                        child: const Icon(Icons.person, size: 20),
                      )
                    : CachedNetworkImage(
                        imageUrl: other.primaryPhoto,
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  other.displayName,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'profile':
                  _openProfile();
                case 'report':
                  unawaited(_report());
                case 'block':
                  unawaited(_block());
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'profile', child: Text('View profile')),
              PopupMenuItem(value: 'report', child: Text('Report')),
              PopupMenuItem(value: 'block', child: Text('Block')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? _EmptyThread(name: other.displayName)
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final mine = msg.isMine(_selfId);
                          final showTime = index == 0 ||
                              msg.createdAt
                                      .difference(_messages[index - 1].createdAt)
                                      .inMinutes
                                      .abs() >=
                                  8;
                          return _Bubble(
                            message: msg,
                            mine: mine,
                            showTime: showTime,
                          );
                        },
                      ),
          ),
          if (_blocked)
            Material(
              color: Vo2Colors.creamDeep,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Text(
                  'You can’t message this person.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Vo2Colors.inkSoft,
                      ),
                ),
              ),
            )
          else ...[
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Vo2Colors.heartDeep,
                      ),
                ),
              ),
            _Composer(
              controller: _controller,
              focusNode: _focus,
              sending: _sending,
              onSend: _send,
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyThread extends StatelessWidget {
  const _EmptyThread({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble_outline, size: 48, color: Vo2Colors.heart),
            const SizedBox(height: 14),
            Text(
              'Say hi to $name',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'You’re matched — send a text to start the thread.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Vo2Colors.inkSoft,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.showTime,
  });

  final ChatMessage message;
  final bool mine;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final align = mine ? Alignment.centerRight : Alignment.centerLeft;
    final bg = mine ? Vo2Colors.heart : Vo2Colors.creamDeep;
    final fg = mine ? Colors.white : Vo2Colors.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (showTime)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  DateFormat.MMMd().add_jm().format(message.createdAt.toLocal()),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Vo2Colors.inkSoft,
                      ),
                ),
              ),
            ),
          Align(
            alignment: align,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.78,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(mine ? 16 : 4),
                    bottomRight: Radius.circular(mine ? 4 : 16),
                  ),
                  border: mine
                      ? null
                      : Border.all(color: Vo2Colors.line),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Text(
                    message.body,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: fg,
                          height: 1.35,
                        ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Material(
        color: Vo2Colors.surface,
        elevation: 6,
        shadowColor: Colors.black26,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  decoration: const InputDecoration(
                    hintText: 'Message…',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: sending ? null : onSend,
                style: IconButton.styleFrom(
                  backgroundColor: Vo2Colors.heart,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Vo2Colors.line,
                ),
                icon: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
