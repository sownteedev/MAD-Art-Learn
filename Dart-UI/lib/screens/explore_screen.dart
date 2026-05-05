import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import '../utils/ui_constants.dart';
import '../widgets/bottom_nav_bar.dart';
import '../services/content_service.dart';
import '../services/auth_service.dart';
import '../models/artwork.dart';
import 'artwork_detail_screen.dart';
import 'public_user_profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onTabChanged;

  const ExploreScreen({super.key, this.showBottomNav = true, this.onTabChanged});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Artwork> _artworks = [];
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(_onSearchChanged);
    _loadData();
  }

  void _onSearchChanged() {
    final trimmed = _searchController.text.trim();
    if (_query != trimmed) {
      setState(() => _query = trimmed);
    }
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _loadData();
    });
  }

  Future<void> _loadData() async {
    try {
      final artworks = await ContentService.fetchArtworksFeed(query: _query);
      if (!mounted) return;
      setState(() => _artworks = artworks);
    } catch (_) {
      if (!mounted) return;
      setState(() => _artworks = []);
    }
  }

  Future<void> _onLikeTap(Artwork artwork) async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (!loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.of('needLoginToLike'))),
      );
      return;
    }
    final i = _artworks.indexWhere((a) => a.id == artwork.id);
    if (i < 0) return;
    final target = _artworks[i];
    final nextLiked = !target.isLiked;
    final res = await ContentService.setArtworkLiked(
      artworkId: target.id,
      liked: nextLiked,
    );
    if (!mounted) return;
    if (res == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.of('likeUpdateFailed'))),
      );
      return;
    }
    setState(() {
      target.isLiked = res['isLiked'] == true;
      final lc = res['likeCount'];
      if (lc is int) {
        target.likeCount = lc;
      } else {
        target.likeCount = int.tryParse('$lc') ?? target.likeCount;
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController.dispose();
    _searchController.dispose();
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
          context.t('exploreTitle'),
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textLight,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: AppText.of('exploreTabLatest')),
            Tab(text: AppText.of('exploreTabPopular')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          Column(
            children: [
              _buildSearchBar(),
              Expanded(child: _buildArtworkList(isPopular: false)),
            ],
          ),
          Column(
            children: [
              _buildSearchBar(),
              Expanded(child: _buildArtworkList(isPopular: true)),
            ],
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavBar(
              currentIndex: 3,
              onTap: _handleTabTap,
            )
          : null,
    );
  }

  Widget _buildSearchBar() {
    return Padding(
          padding: const EdgeInsets.fromLTRB(UiConstants.pagePadding, 12, UiConstants.pagePadding, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: AppText.of('exploreSearchHint'),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    _searchController.clear();
                  },
                  icon: const Icon(Icons.clear),
                ),
          border: OutlineInputBorder(
            borderRadius: UiConstants.brL,
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: UiConstants.brL,
            borderSide: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: UiConstants.brL,
            borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
          ),
          filled: true,
          fillColor: Theme.of(context).cardColor,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        onSubmitted: (_) {
          _searchDebounce?.cancel();
          setState(() => _query = _searchController.text.trim());
          _loadData();
        },
      ),
    );
  }

  Widget _buildArtworkList({required bool isPopular}) {
    List<Artwork> sortedArtworks;

    if (isPopular) {
      sortedArtworks = List.from(_artworks);
      sortedArtworks.sort((a, b) => b.likeCount.compareTo(a.likeCount));
    } else {
      sortedArtworks = List.from(_artworks);
    }

    if (sortedArtworks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_search_outlined, size: 56, color: AppColors.textLight),
            const SizedBox(height: 12),
            Text(
              _query.isNotEmpty
                  ? AppText.of('exploreEmptySearch')
                  : AppText.of('exploreEmpty'),
              style: GoogleFonts.inter(color: AppColors.textLight),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 14,
        childAspectRatio: 0.70,
      ),
      itemCount: sortedArtworks.length,
      itemBuilder: (context, index) {
        final artwork = sortedArtworks[index];
        final imageUrl = artwork.imageUrl;
        final avatar = artwork.authorAvatarUrl;
        return GestureDetector(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ArtworkDetailScreen(artwork: artwork),
              ),
            );
            await _loadData();
          },
          child: Card(
            color: Theme.of(context).cardColor,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: UiConstants.brL,
              side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
            ),
            shadowColor: Colors.black.withValues(alpha: 0.10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(UiConstants.radiusL)),
                  child: _buildArtworkThumb(imageUrl),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _openUserProfile(artwork.userId),
                            child: CircleAvatar(
                              radius: 12,
                              backgroundImage:
                                  _isHttpUrl(avatar) ? NetworkImage(avatar) : null,
                              child: !_isHttpUrl(avatar)
                                  ? const Icon(Icons.person, size: 12)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _openUserProfile(artwork.userId),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    artwork.authorName,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (artwork.authorUsername.trim().isNotEmpty)
                                    Text(
                                      '@${artwork.authorUsername}',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: AppColors.textLight,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        artwork.title,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _onLikeTap(artwork),
                            child: Row(
                              children: [
                                Icon(
                                  artwork.isLiked ? Icons.favorite : Icons.favorite_border,
                                  size: 13,
                                  color: artwork.isLiked ? Colors.red : AppColors.textLight,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${artwork.likeCount}',
                                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${artwork.createdAt.day}/${artwork.createdAt.month}',
                            style: GoogleFonts.inter(fontSize: 11, color: AppColors.textLight),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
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

  Widget _buildArtworkThumb(String? raw) {
    final imageUrl = (raw ?? '').trim();
    if (_isHttpUrl(imageUrl)) {
      return Image.network(
        imageUrl,
        height: 136,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    }
    if (_isDataImageUrl(imageUrl)) {
      try {
        final commaIdx = imageUrl.indexOf(',');
        if (commaIdx < 0) {
          return _thumbPlaceholder();
        }
        final bytes = base64Decode(imageUrl.substring(commaIdx + 1));
        return Image.memory(
          bytes,
          height: 136,
          width: double.infinity,
          fit: BoxFit.cover,
        );
      } catch (_) {
        return _thumbPlaceholder();
      }
    }
    return _thumbPlaceholder();
  }

  Widget _thumbPlaceholder() {
    return Container(
      height: 136,
      width: double.infinity,
      color: AppColors.border,
      child: const Icon(Icons.image_not_supported),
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
    } else if (index == 4) {
      Navigator.pushReplacementNamed(context, '/profile');
    }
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