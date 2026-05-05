import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import '../widgets/bottom_nav_bar.dart';
import '../services/storage_service.dart';
import '../services/content_service.dart';
import '../models/artwork.dart';
import '../models/tutorial.dart';
import '../models/chat.dart';
import '../services/chat_service.dart';
import '../services/realtime_service.dart';
import 'artwork_detail_screen.dart';
import 'tutorial_detail_screen.dart';
import 'draw_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onTabChanged;

  const ProfileScreen({super.key, this.showBottomNav = true, this.onTabChanged});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic> userProfile = {};
  int _selectedTab = 0; // 0: Tác phẩm, 1: Đã thích, 2: Đã lưu
  List<Artwork> _myArtworks = [];
  List<Artwork> _likedArtworks = [];
  List<Tutorial> _savedTutorials = [];
  int _unreadConversationCount = 0;
  StreamSubscription<Map<String, dynamic>>? _chatMessageSub;
  StreamSubscription<Map<String, dynamic>>? _chatReadSub;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadUnreadConversationCount();
    _initChatRealtime();
  }

  Future<void> _loadProfile() async {
    final profile = await StorageService.getProfile();
    final myArtworks = await ContentService.fetchMyArtworks();
    final liked = await ContentService.fetchLikedArtworks();
    final saved = await ContentService.fetchFavoriteTutorials();
    if (!mounted) return;
    setState(() {
      userProfile = profile;
      _myArtworks = myArtworks;
      _likedArtworks = liked;
      _savedTutorials = saved;
      final mergedLiked = _mergedLikedArtworks();
      userProfile['totalArtworks'] = _myArtworks.length;
      userProfile['totalLikes'] = mergedLiked.length;
      userProfile['totalSaved'] = _savedTutorials.length;
    });
  }

  Future<void> _loadUnreadConversationCount() async {
    final conversations = await ChatService.fetchConversations();
    if (!mounted) return;
    final unread = conversations.where((ChatConversation c) => c.unreadCount > 0).length;
    setState(() => _unreadConversationCount = unread);
  }

  Future<void> _initChatRealtime() async {
    await RealtimeService.instance.ensureConnected();
    _chatMessageSub = RealtimeService.instance.chatMessageStream.listen((_) {
      _loadUnreadConversationCount();
    });
    _chatReadSub = RealtimeService.instance.chatReadStream.listen((_) {
      _loadUnreadConversationCount();
    });
  }

  @override
  void dispose() {
    _chatMessageSub?.cancel();
    _chatReadSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Colors.white,
        elevation: 0,
        title: Text(
          context.t('profileTitle'),
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.chat_bubble_outline, color: Theme.of(context).iconTheme.color),
                if (_unreadConversationCount > 0)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.redAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        _unreadConversationCount > 99 ? '99+' : '$_unreadConversationCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () {
              Navigator.pushNamed(context, '/inbox').then((_) {
                _loadUnreadConversationCount();
              });
            },
          ),
          IconButton(
            icon: Icon(Icons.settings, color: Theme.of(context).iconTheme.color),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _buildProfileHeader(),
              _buildStats(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  tileColor: Theme.of(context).cardColor,
                  leading: Icon(Icons.folder_special_outlined, color: AppColors.primary),
                  title: Text(context.t('creativeProjectsTitle')),
                  trailing: Icon(Icons.chevron_right, color: Theme.of(context).iconTheme.color),
                  onTap: () {
                    Navigator.pushNamed(context, '/creative-projects');
                  },
                ),
              ),
              _buildTabs(),
              _buildTabContent(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavBar(
              currentIndex: 4,
              onTap: _handleTabTap,
            )
          : null,
    );
  }

  String? _profileAvatarPath() {
    final v = userProfile['avatarUrl'] ?? userProfile['avatar'];
    if (v == null) return null;
    final s = v.toString();
    return s.isEmpty ? null : s;
  }

  Widget _buildProfileHeader() {
    final avatar = _profileAvatarPath();
    final avatarProvider = _resolveAvatarProvider(avatar);
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: AppColors.primary,
                backgroundImage: avatarProvider,
                child: avatarProvider == null
                    ? const Icon(Icons.person, size: 50, color: Colors.white)
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickAndUploadAvatar,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt, size: 20, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            (userProfile['fullName'] ?? userProfile['name'] ?? 'MAD-N6')
                .toString(),
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
          if ((userProfile['username'] ?? '').toString().trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '@${(userProfile['username'] ?? '').toString().trim()}',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textLight,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            userProfile['bio'] ?? AppText.of('profileDefaultBio'),
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textLight,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem(
            '${userProfile['totalArtworks'] ?? 24}',
            AppText.of('profileStatArtworks'),
            Icons.brush_outlined,
            0,
          ),
          Container(
            height: 40,
            width: 1,
            color: AppColors.border,
          ),
          _buildStatItem(
            '${userProfile['totalLikes'] ?? 156}',
            AppText.of('profileStatLiked'),
            Icons.favorite_border,
            1,
          ),
          Container(
            height: 40,
            width: 1,
            color: AppColors.border,
          ),
          _buildStatItem(
            '${userProfile['totalSaved'] ?? 45}',
            AppText.of('profileStatSaved'),
            Icons.bookmark_border,
            2,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String number, String label, IconData icon, int tabIndex) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = tabIndex;
        });
      },
      child: Column(
        children: [
          Icon(icon, color: _selectedTab == tabIndex ? AppColors.primary : AppColors.textLight, size: 24),
          const SizedBox(height: 8),
          Text(
            number,
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _selectedTab == tabIndex
                  ? AppColors.primary
                  : Theme.of(context).textTheme.titleMedium?.color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildTabItem(AppText.of('profileTabArtworks'), 0),
          _buildTabItem(AppText.of('profileTabLiked'), 1),
          _buildTabItem(AppText.of('profileTabSaved'), 2),
        ],
      ),
    );
  }

  Widget _buildTabItem(String title, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? AppColors.primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: isSelected ? AppColors.primary : AppColors.textLight,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    if (_selectedTab == 0) {
      return _buildArtworksGrid();
    } else if (_selectedTab == 1) {
      return _buildLikedArtworks();
    } else {
      return _buildSavedTutorials();
    }
  }

  Widget _buildArtworksGrid() {
    if (_myArtworks.isEmpty) {
      return _buildEmptyProfileSection(
        icon: Icons.brush,
        text: AppText.of('profileEmptyArtworks'),
      );
    }
    return _buildArtworkGrid(_myArtworks);
  }

  Widget _buildLikedArtworks() {
    final likedItems = _mergedLikedArtworks();
    if (likedItems.isEmpty) {
      return _buildEmptyProfileSection(
        icon: Icons.favorite_border,
        text: AppText.of('profileEmptyLiked'),
      );
    }
    return _buildArtworkGrid(likedItems);
  }

  Widget _buildSavedTutorials() {
    if (_savedTutorials.isEmpty) {
      return _buildEmptyProfileSection(
        icon: Icons.bookmark_border,
        text: AppText.of('profileEmptySaved'),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _savedTutorials.length,
      itemBuilder: (context, index) {
        final t = _savedTutorials[index];
        final thumb = t.thumbnailUrl;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _isHttpUrl(thumb)
                  ? Image.network(
                      thumb!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 48,
                      height: 48,
                      color: AppColors.border,
                      child: const Icon(Icons.menu_book),
                    ),
            ),
            title: Text(
              t.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              t.authorName,
              style: GoogleFonts.inter(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TutorialDetailScreen(tutorial: t),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBase64Image(String dataUrl) {
    try {
      final normalized = dataUrl.trim();
      final commaIdx = normalized.indexOf(',');
      if (commaIdx < 0) {
        return Container(
          color: AppColors.border,
          child: const Icon(Icons.image_not_supported),
        );
      }
      final base64Part = normalized.substring(commaIdx + 1);
      final bytes = base64Decode(base64Part);
      return Image.memory(bytes, fit: BoxFit.cover);
    } catch (_) {
      return Container(
        color: AppColors.border,
        child: const Icon(Icons.image_not_supported),
      );
    }
  }

  bool _isDataImageUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    return url.trim().startsWith('data:');
  }

  Widget _buildArtworkGrid(List<Artwork> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final artwork = items[index];
        final imageValue = artwork.imageUrl.trim();
        return GestureDetector(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ArtworkDetailScreen(artwork: artwork),
              ),
            );
            await _loadProfile();
          },
          child: Card(
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _isHttpUrl(imageValue)
                      ? Image.network(imageValue, fit: BoxFit.cover)
                      : _isDataImageUrl(imageValue)
                          ? _buildBase64Image(imageValue)
                          : (imageValue.isNotEmpty && File(imageValue).existsSync()
                              ? Image.file(File(imageValue), fit: BoxFit.cover)
                              : Container(
                                  color: AppColors.border,
                                  child: const Icon(Icons.image_not_supported),
                                )),
                ),
                if (_selectedTab == 0)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () async {
                        final ok = await ContentService.deleteArtwork(artwork.id);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? AppText.of('artworkDeleted')
                                : AppText.of('artworkDeleteFailed')),
                          ),
                        );
                        if (ok) _loadProfile();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.delete, color: Colors.white, size: 16),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyProfileSection({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 64, color: AppColors.textLight),
            const SizedBox(height: 16),
            Text(text, style: GoogleFonts.inter(color: AppColors.textLight)),
            const SizedBox(height: 8),
            if (_selectedTab == 0)
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DrawScreen()),
                  );
                },
                child: Text(AppText.of('profileDrawNow')),
              ),
          ],
        ),
      ),
    );
  }

  List<Artwork> _mergedLikedArtworks() {
    final map = <String, Artwork>{};
    for (final a in _likedArtworks) {
      map[a.id] = a;
    }
    for (final a in _myArtworks) {
      if (a.isLiked) {
        map[a.id] = a;
      }
    }
    return map.values.toList();
  }

  bool _isHttpUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final normalized = url.trim();
    return normalized.startsWith('http://') || normalized.startsWith('https://');
  }

  ImageProvider? _resolveAvatarProvider(String? avatar) {
    if (avatar == null || avatar.isEmpty) return null;
    final normalized = avatar.trim();
    if (_isHttpUrl(normalized)) return NetworkImage(normalized);
    if (_isDataImageUrl(normalized)) {
      try {
        final commaIdx = normalized.indexOf(',');
        if (commaIdx < 0) return null;
        final base64Part = normalized.substring(commaIdx + 1);
        return MemoryImage(base64Decode(base64Part));
      } catch (_) {
        return null;
      }
    }
    final f = File(normalized);
    if (f.existsSync()) return FileImage(f);
    return null;
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final uploadedUrl = await ContentService.uploadAvatar(picked.path);
    if (!mounted) return;
    if (uploadedUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.of('avatarUpdateFailed'))),
      );
      return;
    }
    final existing = await StorageService.getProfile();
    await StorageService.saveProfile({
      ...existing,
      'avatarUrl': uploadedUrl,
      'avatar': uploadedUrl,
    });
    if (!mounted) return;
    await _loadProfile();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppText.of('avatarUpdated'))),
    );
  }

  void _handleTabTap(int index) {
    if (widget.onTabChanged != null) {
      widget.onTabChanged!(index);
      return;
    }
    if (index == 0) {
      Navigator.pushReplacementNamed(context, '/');
    } else if (index == 1) {
      Navigator.pushReplacementNamed(context, '/tutorials');
    } else if (index == 2) {
      Navigator.pushReplacementNamed(context, '/draw');
    } else if (index == 3) {
      Navigator.pushReplacementNamed(context, '/explore');
    }
  }
}