import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import '../utils/ui_constants.dart';
import '../widgets/bottom_nav_bar.dart';
import '../services/content_service.dart';
import '../services/storage_service.dart';
import '../models/tutorial.dart';
import '../models/artwork.dart';
import '../models/challenge.dart';
import 'tutorial_detail_screen.dart';
import 'profile_screen.dart';
import 'artwork_detail_screen.dart';
import 'challenge_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onTabChanged;

  const HomeScreen({super.key, this.showBottomNav = true, this.onTabChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Tutorial> _latestTutorials = [];
  List<Artwork> _featuredArtworks = [];
  List<Challenge> _latestChallenges = [];
  String _avatarUrl = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final profile = await StorageService.getProfile();
      final tutorials = await ContentService.fetchTutorials();
      final artworks = await ContentService.fetchArtworksFeed();
      final challenges = await ContentService.fetchChallenges();
      if (!mounted) return;
      setState(() {
        _avatarUrl = (profile['avatarUrl'] ?? profile['avatar'] ?? '').toString();
        _latestTutorials = tutorials.take(3).toList();
        _featuredArtworks = artworks.take(3).toList();
        _latestChallenges = challenges.take(3).toList();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _avatarUrl = '';
        _latestTutorials = [];
        _featuredArtworks = [];
        _latestChallenges = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.brush, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 8),
            Text(
              'ArtLearn',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.titleLarge?.color,
              ),
            ),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
            child: CircleAvatar(
              radius: 20,
              backgroundImage: _isHttpUrl(_avatarUrl) ? NetworkImage(_avatarUrl) : null,
              child: !_isHttpUrl(_avatarUrl) ? const Icon(Icons.person, size: 18) : null,
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(UiConstants.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeSection(),
              const SizedBox(height: UiConstants.sectionGap),
              _buildSectionHeader(
                title: context.t('homeLatestTutorials'),
                onSeeAll: () {
                  _goToTab(1);
                },
              ),
              const SizedBox(height: 12),
              _buildLatestTutorials(),
              const SizedBox(height: UiConstants.sectionGap),
              _buildSectionHeader(
                title: context.t('challengeNewSection'),
                onSeeAll: () {
                  Navigator.pushNamed(context, '/challenges');
                },
              ),
              const SizedBox(height: 12),
              _buildLatestChallenges(),
              const SizedBox(height: UiConstants.sectionGap),
              _buildSectionHeader(
                title: context.t('homeFeaturedArtworks'),
                onSeeAll: () {
                  _goToTab(3);
                },
              ),
              const SizedBox(height: 12),
              _buildFeaturedArtworks(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavBar(
              currentIndex: 0,
              onTap: _handleTabTap,
            )
          : null,
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: UiConstants.brL,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppText.of('homeHeroTitle'),
            style: GoogleFonts.inter(
              fontSize: 18,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppText.of('homeHeroSubtitle'),
            style: GoogleFonts.inter(
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({required String title, required VoidCallback onSeeAll}) {
    IconData icon = Icons.widgets_outlined;
    if (title == context.t('homeLatestTutorials')) icon = Icons.menu_book_rounded;
    if (title == context.t('challengeNewSection')) icon = Icons.emoji_events_rounded;
    if (title == context.t('homeFeaturedArtworks')) icon = Icons.image_rounded;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).textTheme.titleMedium?.color,
              ),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: onSeeAll,
          icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
          label: Text(
            AppText.of('seeAll'),
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLatestTutorials() {
    if (_latestTutorials.isEmpty) {
      return _buildSectionEmpty(
        icon: Icons.menu_book_outlined,
        text: AppText.of('noTutorials'),
      );
    }
    return SizedBox(
      height: 280,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _latestTutorials.length,
        itemBuilder: (context, index) {
          final tutorial = _latestTutorials[index];
          final thumb = tutorial.thumbnailUrl;
          return Container(
            width: 280,
            margin: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TutorialDetailScreen(tutorial: tutorial),
                  ),
                );
              },
              child: Card(
                color: Theme.of(context).cardColor,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: UiConstants.brM,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                      child: _isHttpUrl(thumb)
                          ? Image.network(
                              thumb!,
                              height: 140,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              height: 140,
                              width: double.infinity,
                              color: AppColors.border,
                              child: const Icon(Icons.image_not_supported),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tutorial.category,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tutorial.title,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.star, size: 12, color: Colors.amber.shade700),
                              const SizedBox(width: 4),
                              Text(
                                tutorial.reviewCount == 0
                                    ? '—'
                                    : tutorial.averageRating.toStringAsFixed(1),
                                style: GoogleFonts.inter(fontSize: 11),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.rate_review_outlined, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                '${tutorial.reviewCount}',
                                style: GoogleFonts.inter(fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeaturedArtworks() {
    if (_featuredArtworks.isEmpty) {
      return _buildSectionEmpty(
        icon: Icons.image_outlined,
        text: AppText.of('noFeaturedArtworks'),
      );
    }
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _featuredArtworks.length,
        itemBuilder: (context, index) {
          final artwork = _featuredArtworks[index];
          final imageUrl = artwork.imageUrl;
          return Container(
            width: 200,
            margin: const EdgeInsets.only(right: 16),
            child: GestureDetector(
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
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                      child: _isHttpUrl(imageUrl)
                          ? Image.network(
                              imageUrl,
                              height: 120,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              height: 120,
                              width: double.infinity,
                              color: AppColors.border,
                              child: const Icon(Icons.image_not_supported),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            artwork.title,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.favorite, size: 10, color: Colors.red),
                              const SizedBox(width: 2),
                              Text(
                                '${artwork.likeCount}',
                                style: GoogleFonts.inter(fontSize: 10),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLatestChallenges() {
    if (_latestChallenges.isEmpty) {
      return _buildSectionEmpty(
        icon: Icons.emoji_events_outlined,
        text: AppText.of('challengeEmpty'),
      );
    }
    return SizedBox(
      height: 170,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _latestChallenges.length,
        itemBuilder: (context, index) {
          final challenge = _latestChallenges[index];
          return Container(
            width: 280,
            margin: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChallengeDetailScreen(challengeId: challenge.id),
                  ),
                );
                await _loadData();
              },
              child: Card(
                color: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(borderRadius: UiConstants.brM),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.emoji_events, color: AppColors.primary, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              challenge.title,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        challenge.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight),
                      ),
                      const Spacer(),
                      Text(
                        '${AppText.of('challengeDeadline')}: ${challenge.deadline.toLocal().toString().substring(0, 16)}',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textLight),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${AppText.of('participants')}: ${challenge.participantCount} | '
                        '${AppText.of('submissions')}: ${challenge.submissionCount}',
                        style: GoogleFonts.inter(fontSize: 11, color: AppColors.textLight),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  bool _isHttpUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    return url.startsWith('http://') || url.startsWith('https://');
  }

  Widget _buildSectionEmpty({required IconData icon, required String text}) {
    return Container(
      height: 120,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.textLight),
          const SizedBox(height: 8),
          Text(text, style: GoogleFonts.inter(color: AppColors.textLight)),
        ],
      ),
    );
  }

  void _handleTabTap(int index) {
    if (widget.onTabChanged != null) {
      widget.onTabChanged!(index);
      return;
    }
    if (index == 0) return;
    if (index == 1) {
      Navigator.pushReplacementNamed(context, '/tutorials');
    } else if (index == 2) {
      Navigator.pushReplacementNamed(context, '/draw');
    } else if (index == 3) {
      Navigator.pushReplacementNamed(context, '/explore');
    } else if (index == 4) {
      Navigator.pushReplacementNamed(context, '/profile');
    }
  }

  void _goToTab(int index) {
    if (widget.onTabChanged != null) {
      widget.onTabChanged!(index);
      return;
    }
    if (index == 1) {
      Navigator.pushReplacementNamed(context, '/tutorials');
    } else if (index == 3) {
      Navigator.pushReplacementNamed(context, '/explore');
    } else if (index == 0) {
      Navigator.pushReplacementNamed(context, '/');
    } else if (index == 2) {
      Navigator.pushReplacementNamed(context, '/draw');
    } else if (index == 4) {
      Navigator.pushReplacementNamed(context, '/profile');
    }
  }
}