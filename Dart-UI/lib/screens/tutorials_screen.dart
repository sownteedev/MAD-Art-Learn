import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import '../utils/ui_constants.dart';
import '../widgets/bottom_nav_bar.dart';
import '../services/content_service.dart';
import '../models/tutorial.dart';
import 'tutorial_detail_screen.dart';
import 'create_tutorial_screen.dart';

class TutorialsScreen extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onTabChanged;

  const TutorialsScreen({super.key, this.showBottomNav = true, this.onTabChanged});

  @override
  State<TutorialsScreen> createState() => _TutorialsScreenState();
}

class _TutorialsScreenState extends State<TutorialsScreen> {
  List<Tutorial> _filteredTutorials = [];
  String _selectedCategory = 'Tất cả';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  final List<String> _categories = ['Tất cả', 'Vẽ', 'Thủ công'];

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_onSearchChanged);
  }

  Future<void> _loadData() async {
    try {
      final tutorials = await ContentService.fetchTutorials(
        query: _searchQuery,
        category: _selectedCategory,
      );
      setState(() {
        _filteredTutorials = tutorials;
      });
    } catch (_) {
      setState(() {
        _filteredTutorials = [];
      });
    }
  }

  void _onSearchChanged() {
    final v = _searchController.text;
    if (_searchQuery != v) {
      setState(() => _searchQuery = v);
    }
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _loadData();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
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
          context.t('tutorialsTitle'),
          style: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.t('chatTooltipOpenChallenges'),
            icon: const Icon(Icons.emoji_events_rounded, color: AppColors.primary),
            onPressed: () {
              Navigator.pushNamed(context, '/challenges');
            },
          ),
          IconButton(
            tooltip: context.t('chatTooltipCreateTutorial'),
            icon: const Icon(Icons.add_circle_rounded, color: AppColors.primary),
            onPressed: () async {
              final createdText = context.t('tutorialCreated');
              final created = await Navigator.push<Tutorial>(
                context,
                MaterialPageRoute(builder: (_) => const CreateTutorialScreen()),
              );
              if (!context.mounted) return;
              if (created != null) {
                _loadData();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(createdText)),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildCategoryChips(),
          Expanded(
            child: _filteredTutorials.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredTutorials.length,
              itemBuilder: (context, index) {
                return _buildTutorialCard(_filteredTutorials[index]);
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavBar(
              currentIndex: 1,
              onTap: _handleTabTap,
            )
          : null,
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(UiConstants.pagePadding),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: UiConstants.brM,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: AppText.of('tutorialsSearchHint'),
            hintStyle: GoogleFonts.inter(color: AppColors.textLight),
            prefixIcon: const Icon(Icons.search, color: AppColors.textLight),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
              icon: const Icon(Icons.clear, color: AppColors.textLight),
              onPressed: () {
                _searchController.clear();
              },
            )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(16),
          ),
          onSubmitted: (value) {
            _searchDebounce?.cancel();
            setState(() => _searchQuery = value);
            _loadData();
          },
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategory = category;
              });
              _loadData();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                index == 0
                    ? AppText.of('tutorialsCatAll')
                    : index == 1
                        ? AppText.of('tutorialsCatDrawing')
                        : AppText.of('tutorialsCatHandmade'),
                style: GoogleFonts.inter(
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).textTheme.bodyMedium?.color,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTutorialCard(Tutorial tutorial) {
    final thumb = tutorial.thumbnailUrl;
    final authorAvatar = tutorial.authorAvatarUrl;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TutorialDetailScreen(tutorial: tutorial),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        color: Theme.of(context).cardColor,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: UiConstants.brM,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(UiConstants.radiusM)),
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
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundImage:
                            _isHttpUrl(authorAvatar) ? NetworkImage(authorAvatar) : null,
                        child: !_isHttpUrl(authorAvatar)
                            ? const Icon(Icons.person, size: 14)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tutorial.authorName,
                          style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.star, size: 14, color: Colors.amber.shade700),
                      const SizedBox(width: 4),
                      Text(
                        tutorial.reviewCount == 0
                            ? '—'
                            : tutorial.averageRating.toStringAsFixed(1),
                        style: GoogleFonts.inter(fontSize: 12),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.rate_review_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${tutorial.reviewCount}',
                        style: GoogleFonts.inter(fontSize: 12),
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
  }

  Widget _buildEmptyState() {
    final hasFilter = _searchQuery.trim().isNotEmpty || _selectedCategory != 'Tất cả';
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: AppColors.textLight),
          const SizedBox(height: 16),
          Text(
            hasFilter
                ? AppText.of('tutorialsEmptyFilterTitle')
                : AppText.of('tutorialsEmptyTitle'),
            style: GoogleFonts.inter(
              fontSize: 16,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilter
                ? AppText.of('tutorialsEmptyFilterSubtitle')
                : AppText.of('tutorialsEmptySubtitle'),
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  bool _isHttpUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    return url.startsWith('http://') || url.startsWith('https://');
  }

  void _handleTabTap(int index) {
    if (widget.onTabChanged != null) {
      widget.onTabChanged!(index);
      return;
    }
    if (index == 0) {
      Navigator.pushReplacementNamed(context, '/');
    } else if (index == 2) {
      Navigator.pushReplacementNamed(context, '/draw');
    } else if (index == 3) {
      Navigator.pushReplacementNamed(context, '/explore');
    } else if (index == 4) {
      Navigator.pushReplacementNamed(context, '/profile');
    }
  }
}