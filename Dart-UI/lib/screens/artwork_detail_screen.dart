import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import '../utils/colors.dart';
import '../models/artwork.dart';
import '../services/content_service.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../services/realtime_service.dart';
import 'public_user_profile_screen.dart';

class ArtworkDetailScreen extends StatefulWidget {
  final Artwork artwork;
  const ArtworkDetailScreen({super.key, required this.artwork});

  @override
  State<ArtworkDetailScreen> createState() => _ArtworkDetailScreenState();
}

class _ArtworkDetailScreenState extends State<ArtworkDetailScreen> {
  late Artwork _artwork;
  List<ArtworkComment> _comments = [];
  bool _loading = true;
  String? _currentUserId;
  final TextEditingController _commentController = TextEditingController();
  bool _sendingComment = false;
  StreamSubscription? _likeSub;
  StreamSubscription? _commentSub;

  @override
  void initState() {
    super.initState();
    _artwork = widget.artwork;
    _load();
    _initRealtime();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final profile = await StorageService.getProfile();
    _currentUserId = profile['id']?.toString();

    final detail = await ContentService.fetchArtworkDetail(_artwork.id);
    final comments = await ContentService.fetchArtworkComments(_artwork.id);
    if (!mounted) return;
    setState(() {
      if (detail != null) {
        _artwork = detail;
        widget.artwork.isLiked = detail.isLiked;
        widget.artwork.likeCount = detail.likeCount;
      }
      _comments = comments;
      _loading = false;
    });
  }

  Future<void> _onLikeTap() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (!loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập để thích tác phẩm')),
      );
      return;
    }
    final nextLiked = !_artwork.isLiked;
    final res = await ContentService.setArtworkLiked(
      artworkId: _artwork.id,
      liked: nextLiked,
    );
    if (!mounted) return;
    if (res == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể cập nhật thích.')),
      );
      return;
    }
    setState(() {
      _artwork.isLiked = res['isLiked'] == true;
      final lc = res['likeCount'];
      if (lc is int) {
        _artwork.likeCount = lc;
      } else {
        _artwork.likeCount = int.tryParse('$lc') ?? _artwork.likeCount;
      }
      widget.artwork.isLiked = _artwork.isLiked;
      widget.artwork.likeCount = _artwork.likeCount;
    });
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (!loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập để bình luận')),
      );
      return;
    }
    setState(() => _sendingComment = true);
    final posted = await ContentService.postArtworkComment(
      artworkId: _artwork.id,
      content: text,
    );
    if (!mounted) return;
    setState(() => _sendingComment = false);
    if (posted == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể gửi bình luận.')),
      );
      return;
    }
    _commentController.clear();
    setState(() => _comments = [..._comments, posted]);
  }

  Future<void> _deleteComment(ArtworkComment c) async {
    final ok = await ContentService.deleteArtworkComment(c.id);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xóa bình luận.')),
      );
      return;
    }
    setState(() => _comments = _comments.where((x) => x.id != c.id).toList());
  }

  @override
  void dispose() {
    RealtimeService.instance.leaveArtwork(_artwork.id);
    _likeSub?.cancel();
    _commentSub?.cancel();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _artwork.imageUrl;
    final avatar = _artwork.authorAvatarUrl;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).iconTheme.color),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.share, color: Theme.of(context).iconTheme.color),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              color: Theme.of(context).cardColor,
              child: Center(child: _buildArtworkImage(imageUrl)),
            ),
          ),
          Expanded(
            flex: 6,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _openUserProfile(_artwork.userId),
                            child: CircleAvatar(
                              radius: 25,
                              backgroundImage: _isHttpUrl(avatar) ? NetworkImage(avatar) : null,
                              child:
                                  !_isHttpUrl(avatar) ? const Icon(Icons.person, size: 24) : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _openUserProfile(_artwork.userId),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _artwork.authorName,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Theme.of(context).textTheme.titleMedium?.color,
                                    ),
                                  ),
                                  if (_artwork.authorUsername.trim().isNotEmpty)
                                    Text(
                                      '@${_artwork.authorUsername}',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: AppColors.textLight,
                                      ),
                                    ),
                                  Text(
                                    '${_artwork.createdAt.day}/${_artwork.createdAt.month}/${_artwork.createdAt.year}',
                                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _onLikeTap,
                            child: Column(
                              children: [
                                Icon(
                                  _artwork.isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: _artwork.isLiked ? Colors.red : AppColors.textLight,
                                  size: 28,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_artwork.likeCount}',
                                  style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _artwork.title,
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).textTheme.titleMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _artwork.description ?? '',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.textLight,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Bình luận',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Theme.of(context).textTheme.titleMedium?.color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _commentController,
                              decoration: InputDecoration(
                                hintText: 'Viết bình luận...',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              minLines: 1,
                              maxLines: 3,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: _sendingComment
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.send, color: AppColors.primary),
                            onPressed: _sendingComment ? null : _submitComment,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _comments.isEmpty
                            ? Center(
                                child: Text(
                                  'Chưa có bình luận',
                                  style: GoogleFonts.inter(color: AppColors.textLight),
                                ),
                              )
                            : ListView.builder(
                                itemCount: _comments.length,
                                itemBuilder: (_, i) => _buildCommentTile(_comments[i]),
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

  Widget _buildCommentTile(ArtworkComment c) {
    final mine = _currentUserId != null && c.userId == _currentUserId;
    final av = c.authorAvatarUrl;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _openUserProfile(c.userId),
            child: CircleAvatar(
              radius: 18,
              backgroundImage: _isHttpUrl(av) ? NetworkImage(av!) : null,
              child: !_isHttpUrl(av)
                  ? Text(
                      c.authorName.isEmpty
                          ? '?'
                          : c.authorName.substring(0, 1).toUpperCase(),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _openUserProfile(c.userId),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.authorName,
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            if (c.authorUsername.trim().isNotEmpty)
                              Text(
                                '@${c.authorUsername}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppColors.textLight,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (mine)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => _deleteComment(c),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                  ],
                ),
                Text(
                  c.content,
                  style: GoogleFonts.inter(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool _isHttpUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final s = url.trim();
    return s.startsWith('http://') || s.startsWith('https://');
  }

  bool _isDataImageUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    return url.trim().startsWith('data:');
  }

  Widget _buildArtworkImage(String? raw) {
    final imageUrl = (raw ?? '').trim();
    if (_isHttpUrl(imageUrl)) {
      return Container(
        color: Colors.white,
        child: Image.network(
          imageUrl,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.image_not_supported,
            color: Colors.grey,
            size: 72,
          ),
        ),
      );
    }
    if (_isDataImageUrl(imageUrl)) {
      try {
        final commaIdx = imageUrl.indexOf(',');
        if (commaIdx < 0) {
          return const Icon(
            Icons.image_not_supported,
            color: Colors.grey,
            size: 72,
          );
        }
        final bytes = base64Decode(imageUrl.substring(commaIdx + 1));
        return Container(
          color: Colors.white,
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.image_not_supported,
              color: Colors.grey,
              size: 72,
            ),
          ),
        );
      } catch (_) {
        return const Icon(
          Icons.image_not_supported,
          color: Colors.grey,
          size: 72,
        );
      }
    }
    return const Icon(
      Icons.image_not_supported,
      color: Colors.grey,
      size: 72,
    );
  }

  Future<void> _initRealtime() async {
    await RealtimeService.instance.ensureConnected();
    RealtimeService.instance.joinArtwork(_artwork.id);

    _likeSub = RealtimeService.instance.artworkLikeStream.listen((evt) async {
      if (!mounted) return;
      if ((evt['artworkId'] ?? '').toString() != _artwork.id) return;
      final lc = evt['likeCount'];
      setState(() {
        _artwork.likeCount = (lc is int) ? lc : int.tryParse('$lc') ?? _artwork.likeCount;
        widget.artwork.likeCount = _artwork.likeCount;
      });
    });

    _commentSub = RealtimeService.instance.artworkCommentStream.listen((evt) async {
      if (!mounted) return;
      if ((evt['artworkId'] ?? '').toString() != _artwork.id) return;
      // Easiest + consistent: refetch comments (keeps ordering, avoids dup handling)
      final comments = await ContentService.fetchArtworkComments(_artwork.id);
      if (!mounted) return;
      setState(() => _comments = comments);
    });
  }

  Future<void> _openUserProfile(String userId) async {
    if (userId.trim().isEmpty) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicUserProfileScreen(userId: userId),
      ),
    );
  }
}
