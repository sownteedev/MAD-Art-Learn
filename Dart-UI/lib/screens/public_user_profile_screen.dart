import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/artwork.dart';
import '../services/chat_service.dart';
import '../services/content_service.dart';
import '../services/storage_service.dart';
import 'artwork_detail_screen.dart';
import 'chat_screen.dart';

class PublicUserProfileScreen extends StatefulWidget {
  final String userId;

  const PublicUserProfileScreen({super.key, required this.userId});

  @override
  State<PublicUserProfileScreen> createState() => _PublicUserProfileScreenState();
}

class _PublicUserProfileScreenState extends State<PublicUserProfileScreen> {
  Map<String, dynamic>? _profile;
  List<Artwork> _artworks = [];
  String _myUserId = '';
  bool _loading = true;
  bool _openingChat = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final me = await StorageService.getProfile();
    final profile = await ContentService.fetchPublicUserProfile(widget.userId);
    final artworks = await ContentService.fetchUserPublicArtworks(widget.userId);
    if (!mounted) return;
    setState(() {
      _myUserId = (me['id'] ?? '').toString();
      _profile = profile;
      _artworks = artworks;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      appBar: AppBar(
        title: Text('Hồ sơ', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : p == null
              ? const Center(child: Text('Không tìm thấy người dùng'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundImage: _isHttpUrl((p['avatarUrl'] ?? '').toString())
                                ? NetworkImage((p['avatarUrl'] ?? '').toString())
                                : null,
                            child: !_isHttpUrl((p['avatarUrl'] ?? '').toString())
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (p['fullName'] ?? 'Unknown').toString(),
                                  style: GoogleFonts.inter(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if ((p['username'] ?? '').toString().trim().isNotEmpty)
                                  Text(
                                    '@${(p['username'] ?? '').toString().trim()}',
                                    style: GoogleFonts.inter(fontSize: 13, color: Colors.grey),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        (p['bio'] ?? '').toString(),
                        style: GoogleFonts.inter(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            '${_artworks.length} tác phẩm',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          if (widget.userId != _myUserId)
                            FilledButton.icon(
                              onPressed: _openingChat ? null : _openChat,
                              icon: const Icon(Icons.chat_bubble_outline, size: 16),
                              label: Text(_openingChat ? 'Đang mở...' : 'Nhắn tin'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: _artworks.length,
                        itemBuilder: (_, i) {
                          final a = _artworks[i];
                          return GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ArtworkDetailScreen(artwork: a),
                                ),
                              );
                              await _load();
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: _isHttpUrl(a.imageUrl)
                                  ? Image.network(a.imageUrl, fit: BoxFit.cover)
                                  : Container(
                                      color: Colors.grey.shade300,
                                      child: const Icon(Icons.image_not_supported),
                                    ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }

  bool _isHttpUrl(String url) => url.startsWith('http://') || url.startsWith('https://');

  Future<void> _openChat() async {
    final username = (_profile?['username'] ?? '').toString().trim();
    if (username.isEmpty) return;
    setState(() => _openingChat = true);
    final result = await ChatService.createDirectConversation('', targetUsername: username);
    if (!mounted) return;
    setState(() => _openingChat = false);
    if (result.conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Không thể mở hội thoại')),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(conversation: result.conversation!, myUserId: _myUserId),
      ),
    );
  }
}
