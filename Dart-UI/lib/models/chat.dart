class ChatParticipant {
  final String userId;
  final String fullName;
  final String username;
  final String avatarUrl;

  ChatParticipant({
    required this.userId,
    required this.fullName,
    required this.username,
    required this.avatarUrl,
  });

  factory ChatParticipant.fromJson(Map<String, dynamic> json) {
    return ChatParticipant(
      userId: (json['userId'] ?? '').toString(),
      fullName: (json['fullName'] ?? 'Unknown').toString(),
      username: (json['username'] ?? '').toString(),
      avatarUrl: (json['avatarUrl'] ?? '').toString(),
    );
  }
}

class ChatConversation {
  final String id;
  final String type;
  final String? title;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? lastMessageContent;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final List<ChatParticipant> participants;

  ChatConversation({
    required this.id,
    required this.type,
    this.title,
    this.createdAt,
    this.updatedAt,
    this.lastMessageContent,
    this.lastMessageAt,
    required this.unreadCount,
    required this.participants,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    final rawParticipants = (json['participants'] as List?) ?? const [];
    return ChatConversation(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'direct').toString(),
      title: json['title']?.toString(),
      createdAt: _tryParseDate(json['createdAt']),
      updatedAt: _tryParseDate(json['updatedAt']),
      lastMessageContent: json['lastMessageContent']?.toString(),
      lastMessageAt: _tryParseDate(json['lastMessageAt']),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      participants: rawParticipants
          .whereType<Map>()
          .map((e) => ChatParticipant.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String senderUsername;
  final String senderAvatarUrl;
  final String content;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.senderUsername,
    required this.senderAvatarUrl,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      conversationId: (json['conversationId'] ?? '').toString(),
      senderId: (json['senderId'] ?? '').toString(),
      senderName: (json['senderName'] ?? 'Unknown').toString(),
      senderUsername: (json['senderUsername'] ?? '').toString(),
      senderAvatarUrl: (json['senderAvatarUrl'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      createdAt: _tryParseDate(json['createdAt']) ?? DateTime.now(),
    );
  }
}

DateTime? _tryParseDate(dynamic value) {
  if (value == null) return null;
  try {
    return DateTime.parse(value.toString());
  } catch (_) {
    return null;
  }
}
