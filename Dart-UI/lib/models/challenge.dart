class Challenge {
  final String id;
  final String title;
  final String description;
  final String? criteria;
  final DateTime deadline;
  final String status;
  final String createdBy;
  final String creatorName;
  final String creatorUsername;
  final int participantCount;
  final int submissionCount;
  final bool isAccepted;

  Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.criteria,
    required this.deadline,
    required this.status,
    required this.createdBy,
    required this.creatorName,
    required this.creatorUsername,
    required this.participantCount,
    required this.submissionCount,
    required this.isAccepted,
  });
}

class ChallengeSubmission {
  final String id;
  final String challengeId;
  final String userId;
  final String userName;
  final String userUsername;
  final String artworkId;
  final String artworkImageUrl;
  final String artworkTitle;
  final String? note;
  final double? score;
  final String? feedback;

  ChallengeSubmission({
    required this.id,
    required this.challengeId,
    required this.userId,
    required this.userName,
    required this.userUsername,
    required this.artworkId,
    required this.artworkImageUrl,
    required this.artworkTitle,
    this.note,
    this.score,
    this.feedback,
  });
}
