/// Maps to `tutorials` + joined `users` (author) + aggregates from `tutorial_steps`,
/// `materials`, `tutorial_reviews`, `tutorial_favorites` (isSaved).
class Tutorial {
  final String id;
  final String title;
  final String? slug;
  final String category;
  final String description;
  final String? thumbnailUrl;
  final String? difficultyLevel;
  /// `users.id` of author (`tutorials.created_by`)
  final String? createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Denormalized from `users.full_name` / `users.avatar_url`
  final String authorName;
  final String authorUsername;
  final String authorAvatarUrl;

  /// Count of rows in `tutorial_steps` (or derived from `steps?.length`)
  final int stepCount;
  final List<TutorialStep>? steps;
  final List<TutorialMaterial>? materials;

  /// From `tutorial_reviews` (count + average `rating`)
  int reviewCount;
  double averageRating;

  /// Maps to row in `tutorial_favorites` for current user
  bool isSaved;

  Tutorial({
    required this.id,
    required this.title,
    this.slug,
    required this.category,
    required this.description,
    this.thumbnailUrl,
    this.difficultyLevel,
    this.createdBy,
    this.createdAt,
    this.updatedAt,
    required this.authorName,
    this.authorUsername = '',
    required this.authorAvatarUrl,
    required this.stepCount,
    this.steps,
    this.materials,
    this.reviewCount = 0,
    this.averageRating = 0,
    this.isSaved = false,
  });
}

/// Maps to `tutorial_steps`
class TutorialStep {
  final String? id;
  final int stepOrder;
  final String title;
  final String content;
  final String? imageUrl;

  TutorialStep({
    this.id,
    required this.stepOrder,
    required this.title,
    required this.content,
    this.imageUrl,
  });
}

/// Maps to `materials`
class TutorialMaterial {
  final String? id;
  final String name;
  final String? quantity;
  final String? note;

  TutorialMaterial({
    this.id,
    required this.name,
    this.quantity,
    this.note,
  });
}

/// Maps to `tutorial_reviews` + joined author (`users`)
class TutorialReview {
  final String id;
  final String userId;
  final String userName;
  final String? userAvatarUrl;
  final int rating;
  final String? content;
  final DateTime createdAt;

  TutorialReview({
    required this.id,
    required this.userId,
    required this.userName,
    this.userAvatarUrl,
    required this.rating,
    this.content,
    required this.createdAt,
  });
}
