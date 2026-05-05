import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/content_service.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import 'artwork_detail_screen.dart';
import 'tutorial_detail_screen.dart';
import 'challenge_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  IconData _iconForType(String type) {
    switch (type) {
      case 'comment_artwork':
      case 'artwork_comment':
        return Icons.comment;
      case 'review_tutorial':
      case 'tutorial_review':
        return Icons.star_rate_rounded;
      case 'challenge_scored':
        return Icons.emoji_events;
      case 'like_artwork':
      case 'artwork_like':
      default:
        return Icons.favorite;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'comment_artwork':
      case 'artwork_comment':
        return AppColors.primary;
      case 'review_tutorial':
      case 'tutorial_review':
        return Colors.amber.shade700;
      case 'challenge_scored':
        return Colors.deepPurpleAccent;
      case 'like_artwork':
      case 'artwork_like':
      default:
        return Colors.redAccent;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final items = await ContentService.fetchNotifications();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _openFromNotification(Map<String, dynamic> n) async {
    final entityType = (n['entityType'] ?? '').toString();
    final entityId = (n['entityId'] ?? '').toString();
    if (entityId.isEmpty) return;

    if (entityType == 'artwork') {
      final artwork = await ContentService.fetchArtworkDetail(entityId);
      if (!mounted) return;
      if (artwork == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('notificationArtworkNotFound'))),
        );
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ArtworkDetailScreen(artwork: artwork)),
      );
      return;
    }

    if (entityType == 'tutorial') {
      final tutorial = await ContentService.fetchTutorialDetail(entityId);
      if (!mounted) return;
      if (tutorial == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('notificationTutorialNotFound'))),
        );
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TutorialDetailScreen(tutorial: tutorial)),
      );
      return;
    }

    if (entityType == 'challenge') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChallengeDetailScreen(challengeId: entityId)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        title: Text(context.t('notifications'), style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () async {
              await ContentService.markAllNotificationsRead();
              await _load();
            },
            child: Text(context.t('readAll')),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? Center(child: Text(context.t('noNotifications')))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final n = _items[i];
                      final isRead = n['isRead'] == true;
                      final type = (n['type'] ?? '').toString();
                      return ListTile(
                        tileColor: isRead ? Colors.transparent : Theme.of(context).cardColor,
                        leading: Icon(
                          _iconForType(type),
                          color: _colorForType(type),
                        ),
                        title: Text((n['title'] ?? '').toString()),
                        subtitle: Text((n['message'] ?? '').toString()),
                        trailing: Text(
                          (n['createdAt'] ?? '').toString().split('T').first,
                          style: GoogleFonts.inter(fontSize: 11, color: AppColors.textLight),
                        ),
                        onTap: () async {
                          final id = (n['id'] ?? '').toString();
                          if (id.isNotEmpty) {
                            await ContentService.markNotificationRead(id);
                          }
                          await _openFromNotification(n);
                          if (!mounted) return;
                          await _load();
                        },
                      );
                    },
                  ),
                ),
    );
  }
}
