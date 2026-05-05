import 'dart:convert';
import 'dart:io';
import '../config/api_config.dart';
import '../models/chat.dart';
import 'auth_service.dart';

class ChatService {
  static final HttpClient _httpClient = HttpClient();

  static Future<List<ChatConversation>> fetchConversations() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/chat/conversations', token: token);
    if (res['statusCode'] != 200 || res['data'] is! List) return [];
    return (res['data'] as List)
        .whereType<Map>()
        .map((e) => ChatConversation.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final q = Uri.encodeQueryComponent(query.trim());
    final res = await _get('/users/search?search=$q', token: token);
    if (res['statusCode'] != 200 || res['data'] is! List) return [];
    return (res['data'] as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<({ChatConversation? conversation, String? error})> createDirectConversation(
    String targetUserId, {
    String? targetUsername,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) {
      return (conversation: null, error: 'Bạn chưa đăng nhập');
    }
    final res = await _post(
      '/chat/conversations/direct',
      {
        if (targetUserId.trim().isNotEmpty) 'targetUserId': targetUserId.trim(),
        if ((targetUsername ?? '').trim().isNotEmpty)
          'targetUsername': targetUsername!.trim().toLowerCase(),
      },
      token: token,
    );
    if (res['statusCode'] == 200 || res['statusCode'] == 201) {
      if (res['data'] is! Map) {
        return (conversation: null, error: 'Phản hồi máy chủ không hợp lệ');
      }
      return (
        conversation: ChatConversation.fromJson(Map<String, dynamic>.from(res['data'])),
        error: null,
      );
    }
    final data = res['data'];
    if (data is Map<String, dynamic>) {
      final m = data['message'];
      if (m is String && m.trim().isNotEmpty) {
        return (conversation: null, error: m);
      }
      if (m is List && m.isNotEmpty) {
        return (conversation: null, error: m.first.toString());
      }
    }
    return (conversation: null, error: 'Không thể tạo cuộc trò chuyện');
  }

  static Future<List<ChatMessage>> fetchMessages(
    String conversationId, {
    DateTime? before,
    int limit = 30,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final params = <String>[
      'limit=$limit',
      if (before != null) 'before=${Uri.encodeQueryComponent(before.toUtc().toIso8601String())}',
    ].join('&');
    final res = await _get('/chat/conversations/$conversationId/messages?$params', token: token);
    if (res['statusCode'] != 200 || res['data'] is! List) return [];
    return (res['data'] as List)
        .whereType<Map>()
        .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<ChatMessage?> sendMessage(String conversationId, String content) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _post(
      '/chat/conversations/$conversationId/messages',
      {'content': content.trim()},
      token: token,
    );
    if ((res['statusCode'] != 200 && res['statusCode'] != 201) || res['data'] is! Map) {
      return null;
    }
    return ChatMessage.fromJson(Map<String, dynamic>.from(res['data']));
  }

  static Future<void> markConversationRead(String conversationId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return;
    await _patch('/chat/conversations/$conversationId/read', {}, token: token);
  }

  static Future<bool> fetchReadState(String conversationId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _get('/chat/conversations/$conversationId/read-state', token: token);
    if (res['statusCode'] != 200 || res['data'] is! Map) return false;
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return data['seen'] == true;
  }

  static Future<Map<String, dynamic>> _get(
    String path, {
    String? token,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final req = await _httpClient.getUrl(url);
    req.headers.contentType = ContentType.json;
    if (token != null && token.isNotEmpty) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    final response = await req.close();
    final text = await utf8.decodeStream(response);
    final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    return {'statusCode': response.statusCode, 'data': decoded};
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final req = await _httpClient.postUrl(url);
    req.headers.contentType = ContentType.json;
    if (token != null && token.isNotEmpty) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    req.write(jsonEncode(body));
    final response = await req.close();
    final text = await utf8.decodeStream(response);
    final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    return {'statusCode': response.statusCode, 'data': decoded};
  }

  static Future<Map<String, dynamic>> _patch(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final req = await _httpClient.patchUrl(url);
    req.headers.contentType = ContentType.json;
    if (token != null && token.isNotEmpty) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    req.write(jsonEncode(body));
    final response = await req.close();
    final text = await utf8.decodeStream(response);
    final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    return {'statusCode': response.statusCode, 'data': decoded};
  }
}
