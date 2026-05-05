import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import '../utils/ui_constants.dart';
import '../models/chat.dart';
import '../services/chat_service.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import 'chat_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  bool _loading = true;
  List<ChatConversation> _items = [];
  String _myUserId = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    // Refresh profile from server so current user id is accurate
    await AuthService.fetchProfile();
    final profile = await StorageService.getProfile();
    final items = await ChatService.fetchConversations();
    if (!mounted) return;
    setState(() {
      _myUserId = (profile['id'] ?? '').toString();
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        title: Row(
          children: [
            const Icon(Icons.chat_bubble_outline, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(context.t('chatTitle'), style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showNewChatDialog,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_comment_outlined),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.forum_outlined, size: 56, color: AppColors.textLight),
                      const SizedBox(height: 8),
                      Text(context.t('chatEmpty'), style: GoogleFonts.inter(color: AppColors.textLight)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final c = _items[i];
                      final title = _conversationTitle(c, _myUserId);
                      final subtitle = (c.lastMessageContent ?? '').trim().isEmpty
                          ? context.t('chatStartConversation')
                          : c.lastMessageContent!;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: UiConstants.brM,
                          border: Border.all(color: Colors.black12.withValues(alpha: 0.08)),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                            child: Text(
                              title.isEmpty ? '?' : title.substring(0, 1).toUpperCase(),
                              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                            ),
                          ),
                          title: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          trailing: c.unreadCount > 0
                              ? CircleAvatar(
                                  radius: 11,
                                  backgroundColor: Colors.redAccent,
                                  child: Text(
                                    '${c.unreadCount}',
                                    style: const TextStyle(fontSize: 11, color: Colors.white),
                                  ),
                                )
                              : const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(conversation: c, myUserId: _myUserId),
                              ),
                            );
                            await _load();
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  String _conversationTitle(ChatConversation c, String myId) {
    if (c.type != 'direct') return c.title ?? context.t('chatGroup');
    final other = c.participants.where((p) => p.userId != myId).toList();
    if (other.isNotEmpty) return other.first.fullName;
    return context.t('chatConversation');
  }

  Future<void> _showNewChatDialog() async {
    final searchCtrl = TextEditingController();
    List<Map<String, dynamic>> users = [];
    bool loading = false;
    final selectedUsername = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setD) {
            return AlertDialog(
              title: Text(context.t('chatCreateDirect')),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: searchCtrl,
                      decoration: InputDecoration(
                        hintText: context.t('chatSearchUsernameHint'),
                      ),
                      onSubmitted: (_) async {
                        setD(() => loading = true);
                        final rawUsers = await ChatService.searchUsers(searchCtrl.text);
                        users = rawUsers
                            .where((u) => (u['id'] ?? '').toString() != _myUserId)
                            .toList();
                        if (!mounted) return;
                        setD(() => loading = false);
                      },
                    ),
                    const SizedBox(height: 12),
                    if (loading) const CircularProgressIndicator(),
                    if (!loading)
                      SizedBox(
                        height: 220,
                        child: ListView.builder(
                          itemCount: users.length,
                          itemBuilder: (_, i) {
                            final u = users[i];
                            final name = (u['fullName'] ?? 'Unknown').toString();
                            final username = (u['username'] ?? '').toString();
                            return ListTile(
                              title: Text(name),
                              subtitle: Text(
                                username.isEmpty
                                    ? (u['email'] ?? '').toString()
                                    : '@$username',
                              ),
                              onTap: () {
                                Navigator.pop(ctx, username);
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, ''),
                  child: Text(context.t('chatClose')),
                ),
              ],
            );
          },
        );
      },
    );
    searchCtrl.dispose();
    final targetUsername = (selectedUsername ?? '').trim();
    if (targetUsername.isEmpty) return;
    final result = await ChatService.createDirectConversation(
      '',
      targetUsername: targetUsername,
    );
    if (!mounted) return;
    if (result.conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.error?.trim().isNotEmpty == true
                ? result.error!
                : context.t('chatCreateFailed'),
          ),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(conversation: result.conversation!, myUserId: _myUserId),
      ),
    );
    await _load();
  }
}
