import 'package:flutter/material.dart';
import 'dart:async';
import 'home_screen.dart';
import 'tutorials_screen.dart';
import 'draw_screen.dart';
import 'explore_screen.dart';
import 'profile_screen.dart';
import '../widgets/bottom_nav_bar.dart';
import '../services/content_service.dart';
import '../services/realtime_service.dart';
import '../services/chat_service.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;
  int _unreadNotifications = 0;
  int _unreadConversations = 0;
  StreamSubscription? _notifSub;
  StreamSubscription? _notifReadSub;
  StreamSubscription? _notifReadAllSub;
  StreamSubscription? _chatMessageSub;
  StreamSubscription? _chatReadSub;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
    _refreshUnreadNotifications();
    _refreshUnreadConversations();
    RealtimeService.instance.ensureConnected();
    _notifSub = RealtimeService.instance.notificationStream.listen((_) {
      if (!mounted) return;
      setState(() => _unreadNotifications = _unreadNotifications + 1);
    });
    _notifReadSub = RealtimeService.instance.notificationReadStream.listen((_) {
      if (!mounted) return;
      setState(() {
        if (_unreadNotifications > 0) _unreadNotifications -= 1;
      });
    });
    _notifReadAllSub = RealtimeService.instance.notificationReadAllStream.listen((_) {
      if (!mounted) return;
      setState(() => _unreadNotifications = 0);
    });
    _chatMessageSub = RealtimeService.instance.chatMessageStream.listen((_) {
      _refreshUnreadConversations();
    });
    _chatReadSub = RealtimeService.instance.chatReadStream.listen((_) {
      _refreshUnreadConversations();
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _notifReadSub?.cancel();
    _notifReadAllSub?.cancel();
    _chatMessageSub?.cancel();
    _chatReadSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(showBottomNav: false, onTabChanged: _onTabChanged),
          TutorialsScreen(showBottomNav: false, onTabChanged: _onTabChanged),
          DrawScreen(showBottomNav: false, onTabChanged: _onTabChanged),
          ExploreScreen(showBottomNav: false, onTabChanged: _onTabChanged),
          ProfileScreen(showBottomNav: false, onTabChanged: _onTabChanged),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabChanged,
        unreadNotifications: _unreadNotifications + _unreadConversations,
      ),
    );
  }

  void _onTabChanged(int index) {
    if (!mounted) return;
    setState(() => _currentIndex = index);
  }

  Future<void> _refreshUnreadNotifications() async {
    final items = await ContentService.fetchNotifications();
    if (!mounted) return;
    final unread = items.where((n) => n['isRead'] != true).length;
    if (unread == _unreadNotifications) return;
    setState(() => _unreadNotifications = unread);
  }

  Future<void> _refreshUnreadConversations() async {
    final conversations = await ChatService.fetchConversations();
    if (!mounted) return;
    final unread = conversations.where((c) => c.unreadCount > 0).length;
    if (unread == _unreadConversations) return;
    setState(() => _unreadConversations = unread);
  }
}
