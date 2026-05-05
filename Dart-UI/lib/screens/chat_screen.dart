import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_text.dart';
import '../utils/ui_constants.dart';
import '../models/chat.dart';
import '../services/chat_service.dart';
import '../services/realtime_service.dart';

class ChatScreen extends StatefulWidget {
  final ChatConversation conversation;
  final String myUserId;

  const ChatScreen({
    super.key,
    required this.conversation,
    required this.myUserId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<ChatMessage> _messages = [];
  StreamSubscription<Map<String, dynamic>>? _messageSub;
  StreamSubscription<Map<String, dynamic>>? _typingSub;
  bool _loading = true;
  bool _otherTyping = false;
  Timer? _typingStopTimer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await RealtimeService.instance.ensureConnected();
    RealtimeService.instance.joinConversation(widget.conversation.id);
    _messageSub = RealtimeService.instance.chatMessageStream.listen(_onRealtimeMessage);
    _typingSub = RealtimeService.instance.chatTypingStream.listen(_onTypingEvent);
    final messages = await ChatService.fetchMessages(widget.conversation.id, limit: 50);
    if (!mounted) return;
    setState(() {
      _messages
        ..clear()
        ..addAll(messages);
      _loading = false;
    });
    await ChatService.markConversationRead(widget.conversation.id);
    _scrollToBottom();
  }

  @override
  void dispose() {
    _typingStopTimer?.cancel();
    _messageSub?.cancel();
    _typingSub?.cancel();
    RealtimeService.instance.leaveConversation(widget.conversation.id);
    _controller.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = _title();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.blueAccent.withValues(alpha: 0.15),
              child: const Icon(Icons.person, size: 16, color: Colors.blueAccent),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_titleUsername().isNotEmpty)
                    Text(
                      '@${_titleUsername()}',
                      style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_otherTyping)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(context.t('chatTyping'), style: GoogleFonts.inter(fontSize: 12, color: Colors.grey)),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final mine = m.senderId == widget.myUserId;
                      return Align(
                        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          constraints: const BoxConstraints(maxWidth: 300),
                          decoration: BoxDecoration(
                            color: mine ? Colors.blueAccent : Theme.of(context).cardColor,
                            borderRadius: UiConstants.brM,
                          ),
                          child: Text(
                            m.content,
                            style: GoogleFonts.inter(
                              color: mine ? Colors.white : null,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: context.t('chatTypeMessage'),
                        prefixIcon: const Icon(Icons.chat_outlined, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: UiConstants.brM,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (_) {
                        RealtimeService.instance.emitTyping(
                          conversationId: widget.conversation.id,
                          isTyping: true,
                        );
                        _typingStopTimer?.cancel();
                        _typingStopTimer = Timer(const Duration(milliseconds: 900), () {
                          RealtimeService.instance.emitTyping(
                            conversationId: widget.conversation.id,
                            isTyping: false,
                          );
                        });
                      },
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.blueAccent,
                    child: IconButton(
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _title() {
    if (widget.conversation.type != 'direct') return widget.conversation.title ?? context.t('chatGroup');
    final other =
        widget.conversation.participants.where((p) => p.userId != widget.myUserId).toList();
    return other.isNotEmpty ? other.first.fullName : context.t('chatConversation');
  }

  String _titleUsername() {
    if (widget.conversation.type != 'direct') return '';
    final other =
        widget.conversation.participants.where((p) => p.userId != widget.myUserId).toList();
    if (other.isEmpty) return '';
    return other.first.username.trim();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _controller.clear();
    final sent = await ChatService.sendMessage(widget.conversation.id, text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (sent != null) {
      if (_messages.any((x) => x.id == sent.id)) return;
      setState(() => _messages.add(sent));
      _scrollToBottom();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('chatSendFailed'))),
      );
    }
  }

  void _onRealtimeMessage(Map<String, dynamic> event) {
    final convoId = (event['conversationId'] ?? '').toString();
    if (convoId != widget.conversation.id) return;
    final msgData = event['message'];
    if (msgData is! Map) return;
    final m = ChatMessage.fromJson(Map<String, dynamic>.from(msgData));
    if (_messages.any((x) => x.id == m.id)) return;
    if (!mounted) return;
    setState(() => _messages.add(m));
    if (m.senderId != widget.myUserId) {
      // When a new incoming message appears while chat is open, mark as read immediately
      // to keep unread counters + read receipt in sync in real time.
      ChatService.markConversationRead(widget.conversation.id);
    }
    _scrollToBottom();
  }

  void _onTypingEvent(Map<String, dynamic> event) {
    final convoId = (event['conversationId'] ?? '').toString();
    if (convoId != widget.conversation.id) return;
    final userId = (event['userId'] ?? '').toString();
    if (userId == widget.myUserId) return;
    final isTyping = event['isTyping'] == true;
    if (!mounted) return;
    setState(() => _otherTyping = isTyping);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 60,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }
}
