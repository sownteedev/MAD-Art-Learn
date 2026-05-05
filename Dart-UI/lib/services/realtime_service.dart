import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../config/api_config.dart';
import 'auth_service.dart';

class RealtimeService {
  static final RealtimeService instance = RealtimeService._();
  RealtimeService._();

  io.Socket? _socket;
  bool _connecting = false;

  final _notificationController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get notificationStream => _notificationController.stream;
  final _notificationReadController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get notificationReadStream =>
      _notificationReadController.stream;
  final _notificationReadAllController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get notificationReadAllStream =>
      _notificationReadAllController.stream;

  final _artworkLikeController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get artworkLikeStream => _artworkLikeController.stream;

  final _artworkCommentController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get artworkCommentStream => _artworkCommentController.stream;
  final _chatMessageController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get chatMessageStream => _chatMessageController.stream;
  final _chatTypingController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get chatTypingStream => _chatTypingController.stream;
  final _chatReadController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get chatReadStream => _chatReadController.stream;

  bool get isConnected => _socket?.connected == true;

  Future<void> ensureConnected() async {
    if (isConnected || _connecting) return;
    _connecting = true;
    try {
      final token = await AuthService.getAccessToken();
      if (token == null || token.isEmpty) return;
      final socketBase = _socketBaseUrl(ApiConfig.baseUrl);

      final s = io.io(
        '$socketBase/realtime',
        io.OptionBuilder()
            .setTransports(['websocket'])
            .enableReconnection()
            .setAuth({'token': token})
            .build(),
      );

      s.on('connect', (_) {});
      s.on('disconnect', (_) {});
      s.on('notification:new', (data) {
        if (data is Map) {
          _notificationController.add(Map<String, dynamic>.from(data));
        }
      });
      s.on('notification:read', (data) {
        if (data is Map) {
          _notificationReadController.add(Map<String, dynamic>.from(data));
        }
      });
      s.on('notification:readAll', (data) {
        if (data is Map) {
          _notificationReadAllController.add(Map<String, dynamic>.from(data));
        }
      });
      s.on('artwork:like', (data) {
        if (data is Map) {
          _artworkLikeController.add(Map<String, dynamic>.from(data));
        }
      });
      s.on('artwork:comment', (data) {
        if (data is Map) {
          _artworkCommentController.add(Map<String, dynamic>.from(data));
        }
      });
      s.on('chat:message:new', (data) {
        if (data is Map) {
          _chatMessageController.add(Map<String, dynamic>.from(data));
        }
      });
      s.on('chat:typing', (data) {
        if (data is Map) {
          _chatTypingController.add(Map<String, dynamic>.from(data));
        }
      });
      s.on('chat:read', (data) {
        if (data is Map) {
          _chatReadController.add(Map<String, dynamic>.from(data));
        }
      });

      _socket = s;
    } finally {
      _connecting = false;
    }
  }

  void joinArtwork(String artworkId) {
    final s = _socket;
    if (s == null) return;
    s.emit('artwork:join', {'artworkId': artworkId});
  }

  void leaveArtwork(String artworkId) {
    final s = _socket;
    if (s == null) return;
    s.emit('artwork:leave', {'artworkId': artworkId});
  }

  void joinConversation(String conversationId) {
    final s = _socket;
    if (s == null) return;
    s.emit('chat:join', {'conversationId': conversationId});
  }

  void leaveConversation(String conversationId) {
    final s = _socket;
    if (s == null) return;
    s.emit('chat:leave', {'conversationId': conversationId});
  }

  void sendChatMessage({
    required String conversationId,
    required String content,
  }) {
    final s = _socket;
    if (s == null) return;
    s.emit('chat:message:send', {
      'conversationId': conversationId,
      'content': content,
    });
  }

  void emitTyping({
    required String conversationId,
    required bool isTyping,
  }) {
    final s = _socket;
    if (s == null) return;
    s.emit('chat:typing', {
      'conversationId': conversationId,
      'isTyping': isTyping,
    });
  }

  Future<void> disconnect() async {
    _socket?.dispose();
    _socket = null;
  }

  static String _socketBaseUrl(String apiBaseUrl) {
    // ApiConfig.baseUrl is like: http://host:3000/api
    final s = apiBaseUrl.trim();
    final apiIndex = s.lastIndexOf('/api');
    if (apiIndex >= 0) return s.substring(0, apiIndex);
    return s;
  }
}

