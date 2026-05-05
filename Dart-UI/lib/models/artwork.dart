import '../config/api_config.dart';

/// Maps to `artworks` + joined `users` (author) + `likeCount`/`isLiked` from `artwork_likes`.
class Artwork {
  final String id;
  final String userId;
  final String title;
  final String? description;
  final String imageUrl;
  final String sourceType;
  final bool isPublic;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// From `users.full_name`
  final String authorName;
  /// From `users.username`
  final String authorUsername;
  /// From `users.avatar_url`
  final String authorAvatarUrl;

  int likeCount;
  bool isLiked;

  Artwork({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    required this.imageUrl,
    this.sourceType = 'upload',
    this.isPublic = true,
    required this.createdAt,
    this.updatedAt,
    required this.authorName,
    this.authorUsername = '',
    required this.authorAvatarUrl,
    required this.likeCount,
    this.isLiked = false,
  });

  /// Same JSON shape as `/artworks/feed` and creative-project artwork rows.
  factory Artwork.fromApiJson(Map<String, dynamic> j) {
    return Artwork(
      id: (j['id'] ?? '').toString(),
      userId: (j['userId'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      description: j['description']?.toString(),
      imageUrl: _absoluteImageUrl((j['imageUrl'] ?? '').toString()),
      sourceType: (j['sourceType'] ?? 'upload').toString(),
      isPublic: j['isPublic'] != false,
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ?? DateTime.now(),
      updatedAt: DateTime.tryParse(j['updatedAt']?.toString() ?? ''),
      authorName: (j['authorName'] ?? 'Unknown').toString(),
      authorUsername: (j['authorUsername'] ?? '').toString(),
      authorAvatarUrl: _absoluteImageUrl((j['authorAvatarUrl'] ?? '').toString()),
      likeCount: j['likeCount'] is int ? j['likeCount'] as int : int.tryParse('${j['likeCount']}') ?? 0,
      isLiked: j['isLiked'] == true,
    );
  }
}

String _absoluteImageUrl(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return '';
  if (s.startsWith('http://') || s.startsWith('https://') || s.startsWith('data:')) {
    return s;
  }
  if (!s.startsWith('/')) return s;
  final base = ApiConfig.baseUrl;
  final apiIndex = base.lastIndexOf('/api');
  final hostBase = apiIndex >= 0 ? base.substring(0, apiIndex) : base;
  return '$hostBase$s';
}

/// Maps to `artwork_comments` + joined author (`users`)
class ArtworkComment {
  final String id;
  final String artworkId;
  final String userId;
  final String authorName;
  final String authorUsername;
  final String? authorAvatarUrl;
  final String content;
  final DateTime createdAt;

  ArtworkComment({
    required this.id,
    required this.artworkId,
    required this.userId,
    required this.authorName,
    this.authorUsername = '',
    this.authorAvatarUrl,
    required this.content,
    required this.createdAt,
  });
}
