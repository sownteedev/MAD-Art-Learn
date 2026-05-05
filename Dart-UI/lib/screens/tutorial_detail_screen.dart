import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/colors.dart';
import '../models/tutorial.dart';
import '../services/content_service.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import 'create_tutorial_screen.dart';
import 'public_user_profile_screen.dart';

class TutorialDetailScreen extends StatefulWidget {
  final Tutorial tutorial;
  const TutorialDetailScreen({super.key, required this.tutorial});

  @override
  State<TutorialDetailScreen> createState() => _TutorialDetailScreenState();
}

class _TutorialDetailScreenState extends State<TutorialDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Tutorial _tutorial;
  final TextEditingController _reviewController = TextEditingController();
  List<TutorialReview> _reviews = [];
  int _reviewRating = 5;
  bool _savingReview = false;
  bool _isOwner = false;

  @override
  void initState() {
    super.initState();
    _tutorial = widget.tutorial;
    _tabController = TabController(length: 3, vsync: this);
    _loadOwner();
    _loadTutorialDetail();
    _loadReviews();
  }

  Future<void> _loadOwner() async {
    final profile = await StorageService.getProfile();
    if (!mounted) return;
    setState(() {
      _isOwner =
          (profile['id'] ?? '').toString().isNotEmpty &&
          (profile['id'] ?? '').toString() == (_tutorial.createdBy ?? '');
    });
  }

  Future<void> _loadTutorialDetail() async {
    final detail = await ContentService.fetchTutorialDetail(_tutorial.id);
    if (!mounted || detail == null) return;
    setState(() {
      _tutorial = detail;
    });
  }

  Future<void> _loadReviews() async {
    final reviews = await ContentService.fetchTutorialReviews(_tutorial.id);
    if (!mounted) return;
    setState(() {
      _reviews = reviews;
      _recalculateAggregates();
    });
  }

  void _recalculateAggregates() {
    final n = _reviews.length;
    _tutorial.reviewCount = n;
    if (n == 0) {
      _tutorial.averageRating = 0;
      return;
    }
    final sum = _reviews.fold<double>(0, (a, r) => a + r.rating);
    _tutorial.averageRating = sum / n;
  }

  Future<void> _addReview() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (!loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập để đánh giá')),
      );
      return;
    }
    setState(() => _savingReview = true);
    final err = await ContentService.postTutorialReview(
      tutorialId: _tutorial.id,
      rating: _reviewRating,
      comment: _reviewController.text.trim().isEmpty
          ? null
          : _reviewController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _savingReview = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    _reviewController.clear();
    await _loadReviews();
    await _loadTutorialDetail();
  }

  Future<void> _toggleFavorite() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!mounted) return;
    if (!loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng nhập để lưu bài học')),
      );
      return;
    }
    final next = !_tutorial.isSaved;
    final ok = await ContentService.setTutorialFavorite(
      tutorialId: _tutorial.id,
      favorite: next,
    );
    if (!mounted) return;
    if (ok == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể cập nhật yêu thích.')),
      );
      return;
    }
    setState(() => _tutorial.isSaved = ok);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          if (_isOwner)
            IconButton(
              icon: const Icon(Icons.edit, color: AppColors.primary),
              onPressed: _editTutorial,
            ),
          IconButton(
            icon: Icon(
              _tutorial.isSaved ? Icons.bookmark : Icons.bookmark_border,
              color: AppColors.primary,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildThumbnail(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tutorial.title,
                          style: GoogleFonts.inter(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).textTheme.titleLarge?.color,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildAuthorInfo(),
                        const SizedBox(height: 16),
                        _buildStats(),
                        const SizedBox(height: 16),
                        Text(
                          _tutorial.description,
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            color: AppColors.textLight,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildTabs(),
                        const SizedBox(height: 16),
                        _buildTabContent(),
                      ],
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

  Widget _buildThumbnail() {
    final url = _tutorial.thumbnailUrl ?? '';
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.border,
        image: !_isHttpUrl(url)
            ? null
            : DecorationImage(
                image: NetworkImage(url),
                fit: BoxFit.cover,
              ),
      ),
      child: !_isHttpUrl(url)
          ? const Center(child: Icon(Icons.image_not_supported, size: 48))
          : null,
    );
  }

  Widget _buildAuthorInfo() {
    return Row(
      children: [
        GestureDetector(
          onTap: _openAuthorProfile,
          child: CircleAvatar(
            radius: 20,
            backgroundImage: _isHttpUrl(_tutorial.authorAvatarUrl)
                ? NetworkImage(_tutorial.authorAvatarUrl)
                : null,
            child: !_isHttpUrl(_tutorial.authorAvatarUrl)
                ? const Icon(Icons.person, size: 18)
                : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _openAuthorProfile,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tutorial.authorName,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).textTheme.titleMedium?.color,
                  ),
                ),
                if (_tutorial.authorUsername.trim().isNotEmpty)
                  Text(
                    '@${_tutorial.authorUsername}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textLight,
                    ),
                  ),
                Text(
                  'Họa sĩ và giảng viên nghệ thuật',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openAuthorProfile() async {
    final uid = (_tutorial.createdBy ?? '').trim();
    if (uid.isEmpty) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublicUserProfileScreen(userId: uid),
      ),
    );
  }

  Widget _buildStats() {
    final avg = _tutorial.averageRating;
    final hasReviews = _tutorial.reviewCount > 0;
    return Row(
      children: [
        Icon(Icons.star, color: Colors.amber.shade700, size: 20),
        const SizedBox(width: 4),
        Text(
          hasReviews ? avg.toStringAsFixed(1) : '—',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textLight,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '(${_tutorial.reviewCount} đánh giá)',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textLight,
          ),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textLight,
        indicatorColor: AppColors.primary,
        tabs: [
          const Tab(text: 'Hướng dẫn'),
          const Tab(text: 'Vật liệu'),
          Tab(text: 'Đánh giá (${_tutorial.reviewCount})'),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    return SizedBox(
      height: 400,
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildSteps(),
          _buildMaterials(),
          _buildReviews(),
        ],
      ),
    );
  }

  Widget _buildSteps() {
    final steps = _tutorial.steps;
    if (steps == null || steps.isEmpty) {
      return const Center(child: Text('Chưa có hướng dẫn chi tiết'));
    }
    return ListView.builder(
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final step = steps[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${step.stepOrder}',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        step.title,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                if (step.imageUrl != null &&
                    step.imageUrl!.isNotEmpty &&
                    _isHttpUrl(step.imageUrl)) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      step.imageUrl!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  step.content,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.textLight,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMaterials() {
    final materials = _tutorial.materials;
    if (materials == null || materials.isEmpty) {
      return Center(
        child: Text(
          'Chưa có danh sách vật liệu',
          style: GoogleFonts.inter(color: AppColors.textLight),
        ),
      );
    }
    return ListView.builder(
      itemCount: materials.length,
      itemBuilder: (context, index) {
        final m = materials[index];
        final subtitle = [m.quantity, m.note].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: const Icon(Icons.brush, color: AppColors.primary),
            title: Text(m.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
            subtitle: subtitle.isEmpty
                ? null
                : Text(subtitle, style: GoogleFonts.inter(fontSize: 13)),
          ),
        );
      },
    );
  }

  Widget _buildReviews() {
    return Column(
      children: [
        Row(
          children: List.generate(5, (i) {
            final n = i + 1;
            return IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: Icon(
                n <= _reviewRating ? Icons.star : Icons.star_border,
                color: Colors.amber.shade700,
                size: 28,
              ),
              onPressed: () => setState(() => _reviewRating = n),
            );
          }),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _reviewController,
                decoration: InputDecoration(
                  hintText: 'Nhận xét (tùy chọn)...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onSubmitted: (_) => _addReview(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: _savingReview
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send, color: AppColors.primary),
              onPressed: _savingReview ? null : _addReview,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: _reviews.isEmpty
              ? Center(
                  child: Text(
                    'Chưa có đánh giá. Hãy là người đầu tiên!',
                    style: GoogleFonts.inter(color: AppColors.textLight),
                  ),
                )
              : ListView.builder(
                  itemCount: _reviews.length,
                  itemBuilder: (context, index) {
                    return _buildReviewItem(_reviews[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildReviewItem(TutorialReview review) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: _isHttpUrl(review.userAvatarUrl)
                ? NetworkImage(review.userAvatarUrl!)
                : null,
            child: !_isHttpUrl(review.userAvatarUrl)
                ? Text(
                    review.userName.isEmpty
                        ? '?'
                        : review.userName.substring(0, 1).toUpperCase(),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      review.userName,
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _timeAgo(review.createdAt),
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppColors.textLight),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: List.generate(
                    5,
                    (i) => Icon(
                      i < review.rating ? Icons.star : Icons.star_border,
                      size: 14,
                      color: Colors.amber.shade700,
                    ),
                  ),
                ),
                if (review.content != null && review.content!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(review.content!,
                      style: GoogleFonts.inter(fontSize: 14)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inHours < 1) return '${difference.inMinutes} phút trước';
    if (difference.inHours < 24) return '${difference.inHours} giờ trước';
    if (difference.inDays < 7) return '${difference.inDays} ngày trước';
    return '${(difference.inDays / 7).floor()} tuần trước';
  }

  bool _isHttpUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    return url.startsWith('http://') || url.startsWith('https://');
  }

  Future<void> _editTutorial() async {
    final updated = await Navigator.push<Tutorial>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateTutorialScreen(initialTutorial: _tutorial),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _tutorial = updated);
    await _loadTutorialDetail();
  }
}
