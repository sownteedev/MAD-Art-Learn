import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Color;
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/tutorial.dart';
import '../models/artwork.dart';
import '../models/challenge.dart';
import '../models/creative_project.dart';
import 'auth_service.dart';

class ContentService {
  static final HttpClient _httpClient = HttpClient();

  static Future<List<Tutorial>> fetchTutorials({
    String? query,
    String? category,
  }) async {
    final params = <String>[];
    if (query != null && query.trim().isNotEmpty) {
      params.add('q=${Uri.encodeQueryComponent(query.trim())}');
    }
    if (category != null &&
        category.trim().isNotEmpty &&
        category.trim() != 'Tất cả') {
      params.add('category=${Uri.encodeQueryComponent(category.trim())}');
    }
    final suffix = params.isEmpty ? '' : '?${params.join('&')}';
    final res = await _get('/tutorials$suffix');
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => _tutorialFromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<Tutorial?> fetchTutorialDetail(String tutorialId) async {
    final token = await AuthService.getAccessToken();
    final res = await _get(
      '/tutorials/$tutorialId',
      token: (token != null && token.isNotEmpty) ? token : null,
    );
    if (res['statusCode'] != 200) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return _tutorialFromJson(Map<String, dynamic>.from(data));
  }

  static Future<List<TutorialReview>> fetchTutorialReviews(String tutorialId) async {
    final res = await _get('/tutorials/$tutorialId/reviews');
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => _reviewFromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<List<Artwork>> fetchArtworksFeed({String? query}) async {
    final token = await AuthService.getAccessToken();
    final suffix = (query != null && query.trim().isNotEmpty)
        ? '?q=${Uri.encodeQueryComponent(query.trim())}'
        : '';
    final res = await _get(
      '/artworks/feed$suffix',
      token: (token != null && token.isNotEmpty) ? token : null,
    );
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => _artworkFromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<Artwork?> fetchArtworkDetail(String artworkId) async {
    final token = await AuthService.getAccessToken();
    final res = await _get(
      '/artworks/$artworkId',
      token: (token != null && token.isNotEmpty) ? token : null,
    );
    if (res['statusCode'] != 200) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return _artworkFromJson(Map<String, dynamic>.from(data));
  }

  static Future<List<ArtworkComment>> fetchArtworkComments(String artworkId) async {
    final res = await _get('/artworks/$artworkId/comments');
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => _commentFromJson(Map<String, dynamic>.from(e))).toList();
  }

  /// Returns `{ likeCount, isLiked }` on success, or `null` if not logged in / error.
  static Future<Map<String, dynamic>?> setArtworkLiked({
    required String artworkId,
    required bool liked,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final path = '/artworks/$artworkId/like';
    final res = liked
        ? await _post(path, {}, token: token)
        : await _delete(path, token: token);
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return Map<String, dynamic>.from(data);
  }

  static Future<ArtworkComment?> postArtworkComment({
    required String artworkId,
    required String content,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _post(
      '/artworks/$artworkId/comments',
      {'content': content},
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return _commentFromJson(Map<String, dynamic>.from(data));
  }

  static Future<bool> deleteArtworkComment(String commentId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _delete('/artworks/comments/$commentId', token: token);
    return res['statusCode'] == 200;
  }

  static Future<bool?> setTutorialFavorite({
    required String tutorialId,
    required bool favorite,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final path = '/tutorials/$tutorialId/favorite';
    final res = favorite
        ? await _post(path, {}, token: token)
        : await _delete(path, token: token);
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is Map && data['isFavorite'] is bool) {
      return data['isFavorite'] as bool;
    }
    return favorite;
  }

  static Future<String?> postTutorialReview({
    required String tutorialId,
    required int rating,
    String? comment,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return 'Ban chua dang nhap';
    final res = await _post(
      '/tutorials/$tutorialId/reviews',
      {'rating': rating, if (comment != null && comment.isNotEmpty) 'comment': comment},
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) {
      return _extractError(res['data']) ?? 'Gui danh gia that bai';
    }
    return null;
  }

  static Future<Artwork?> createArtwork({
    required String title,
    String? description,
    required String imageUrl,
    String sourceType = 'draw',
    bool isPublic = true,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _post(
      '/artworks',
      {
        'title': title.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        'imageUrl': imageUrl,
        'sourceType': sourceType,
        'isPublic': isPublic,
      },
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return _artworkFromJson(Map<String, dynamic>.from(data));
  }

  /// Gemini-backed title + description (JSON). Requires title and/or image bytes.
  static Future<
      ({
        String? title,
        String? description,
        String? errorKey,
      })> suggestArtworkDescription({
    String? title,
    Uint8List? imageBytes,
    String mimeType = 'image/png',
    String locale = 'vi',
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) {
      return (title: null, description: null, errorKey: 'aiNeedLogin');
    }
    final trimmedTitle = title?.trim() ?? '';
    final hasTitle = trimmedTitle.isNotEmpty;
    final img = imageBytes;
    final hasImage = img != null && img.isNotEmpty;
    if (!hasImage && !hasTitle) {
      return (title: null, description: null, errorKey: 'aiFailed');
    }
    final res = await _post(
      '/ai/suggest-artwork-description',
      {
        'locale': locale,
        if (hasTitle) 'title': trimmedTitle,
        if (hasImage) 'imageBase64': base64Encode(img),
        if (hasImage) 'mimeType': mimeType,
      },
      token: token,
    );
    if (res['statusCode'] == 200 || res['statusCode'] == 201) {
      final data = res['data'];
      if (data is Map && data['description'] is String) {
        final d = (data['description'] as String).trim();
        if (d.isNotEmpty) {
          final t = data['title']?.toString().trim();
          return (
            title: (t != null && t.isNotEmpty) ? t : null,
            description: d,
            errorKey: null,
          );
        }
      }
    }
    return (title: null, description: null, errorKey: 'aiFailed');
  }

  /// Gemini-backed palette from canvas snapshot (#RRGGBB list).
  static Future<({List<Color>? colors, String? errorKey})> suggestDrawPalette({
    required Uint8List imageBytes,
    String mimeType = 'image/png',
    String locale = 'vi',
    String? accentHex,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) {
      return (colors: null, errorKey: 'aiNeedLogin');
    }
    final res = await _post(
      '/ai/suggest-draw-palette',
      {
        'locale': locale,
        'imageBase64': base64Encode(imageBytes),
        'mimeType': mimeType,
        if (accentHex != null && accentHex.trim().isNotEmpty)
          'accentHex': accentHex.trim(),
      },
      token: token,
    );
    if (res['statusCode'] == 200 || res['statusCode'] == 201) {
      final data = res['data'];
      if (data is Map && data['colors'] is List) {
        final list = <Color>[];
        for (final e in data['colors'] as List) {
          final c = _parseHexColor(e.toString());
          if (c != null) list.add(c);
        }
        if (list.length >= 4) return (colors: list, errorKey: null);
      }
    }
    return (colors: null, errorKey: 'aiFailed');
  }

  static Color? _parseHexColor(String raw) {
    var h = raw.trim();
    if (h.startsWith('#')) h = h.substring(1);
    if (h.length == 8) h = h.substring(0, 6);
    if (h.length == 6) {
      final v = int.tryParse(h, radix: 16);
      if (v != null) return Color(0xFF000000 | v);
    }
    if (h.length == 3) {
      final v = int.tryParse(
        '${h[0]}${h[0]}${h[1]}${h[1]}${h[2]}${h[2]}',
        radix: 16,
      );
      if (v != null) return Color(0xFF000000 | v);
    }
    return null;
  }

  /// Gemini-backed draft for challenge form.
  static Future<
      ({
        String? title,
        String? description,
        String? criteria,
        String? errorKey,
      })> suggestChallengeDraft({
    required String idea,
    String locale = 'vi',
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) {
      return (title: null, description: null, criteria: null, errorKey: 'aiNeedLogin');
    }
    final res = await _post(
      '/ai/suggest-challenge-draft',
      {'locale': locale, 'idea': idea.trim()},
      token: token,
    );
    if (res['statusCode'] == 200 || res['statusCode'] == 201) {
      final data = res['data'];
      if (data is Map) {
        final t = data['title']?.toString().trim() ?? '';
        final d = data['description']?.toString().trim() ?? '';
        final c = data['criteria']?.toString().trim() ?? '';
        if (t.isNotEmpty && d.isNotEmpty) {
          return (
            title: t,
            description: d,
            criteria: c,
            errorKey: null,
          );
        }
      }
    }
    return (title: null, description: null, criteria: null, errorKey: 'aiFailed');
  }

  static Future<Tutorial?> createTutorial({
    required String title,
    required String category,
    required String description,
    String? thumbnailUrl,
    String? difficultyLevel,
    required List<Map<String, String?>> steps,
    required List<Map<String, String?>> materials,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _post(
      '/tutorials',
      {
        'title': title.trim(),
        'category': category.trim(),
        'description': description.trim(),
        if (thumbnailUrl != null && thumbnailUrl.trim().isNotEmpty)
          'thumbnailUrl': thumbnailUrl.trim(),
        if (difficultyLevel != null && difficultyLevel.trim().isNotEmpty)
          'difficultyLevel': difficultyLevel.trim(),
        'steps': steps
            .map(
              (s) => {
                'title': (s['title'] ?? '').trim(),
                'content': (s['content'] ?? '').trim(),
                if ((s['imageUrl'] ?? '').trim().isNotEmpty)
                  'imageUrl': (s['imageUrl'] ?? '').trim(),
              },
            )
            .toList(),
        'materials': materials
            .where((m) => (m['name'] ?? '').trim().isNotEmpty)
            .map(
              (m) => {
                'name': (m['name'] ?? '').trim(),
                if ((m['quantity'] ?? '').trim().isNotEmpty)
                  'quantity': (m['quantity'] ?? '').trim(),
                if ((m['note'] ?? '').trim().isNotEmpty)
                  'note': (m['note'] ?? '').trim(),
              },
            )
            .toList(),
      },
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return _tutorialFromJson(Map<String, dynamic>.from(data));
  }

  static Future<Tutorial?> updateTutorial({
    required String tutorialId,
    required String title,
    required String category,
    required String description,
    String? thumbnailUrl,
    String? difficultyLevel,
    required List<Map<String, String?>> steps,
    required List<Map<String, String?>> materials,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _put(
      '/tutorials/$tutorialId',
      {
        'title': title.trim(),
        'category': category.trim(),
        'description': description.trim(),
        if (thumbnailUrl != null && thumbnailUrl.trim().isNotEmpty)
          'thumbnailUrl': thumbnailUrl.trim(),
        if (difficultyLevel != null && difficultyLevel.trim().isNotEmpty)
          'difficultyLevel': difficultyLevel.trim(),
        'steps': steps
            .map(
              (s) => {
                'title': (s['title'] ?? '').trim(),
                'content': (s['content'] ?? '').trim(),
                if ((s['imageUrl'] ?? '').trim().isNotEmpty)
                  'imageUrl': (s['imageUrl'] ?? '').trim(),
              },
            )
            .toList(),
        'materials': materials
            .where((m) => (m['name'] ?? '').trim().isNotEmpty)
            .map(
              (m) => {
                'name': (m['name'] ?? '').trim(),
                if ((m['quantity'] ?? '').trim().isNotEmpty)
                  'quantity': (m['quantity'] ?? '').trim(),
                if ((m['note'] ?? '').trim().isNotEmpty)
                  'note': (m['note'] ?? '').trim(),
              },
            )
            .toList(),
      },
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return _tutorialFromJson(Map<String, dynamic>.from(data));
  }

  static Future<String?> uploadArtworkImageBytes(
    Uint8List bytes, {
    String filename = 'drawing.png',
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final uri = Uri.parse('${ApiConfig.baseUrl}/artworks/upload');
    final req = http.MultipartRequest('POST', uri)
      ..headers[HttpHeaders.authorizationHeader] = 'Bearer $token'
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final streamed = await req.send();
    final resBody = await streamed.stream.bytesToString();
    if (streamed.statusCode != 200 && streamed.statusCode != 201) return null;
    final decoded = jsonDecode(resBody);
    if (decoded is Map && decoded['imageUrl'] != null) {
      return _absoluteUrl(decoded['imageUrl'].toString());
    }
    return null;
  }

  static Future<String?> uploadAvatar(String localPath) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final file = File(localPath);
    if (!file.existsSync()) return null;
    final uri = Uri.parse('${ApiConfig.baseUrl}/users/avatar');
    final req = http.MultipartRequest('POST', uri)
      ..headers[HttpHeaders.authorizationHeader] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('file', localPath));
    final streamed = await req.send();
    final resBody = await streamed.stream.bytesToString();
    if (streamed.statusCode != 200 && streamed.statusCode != 201) return null;
    final decoded = jsonDecode(resBody);
    if (decoded is Map && decoded['avatarUrl'] != null) {
      return _absoluteUrl(decoded['avatarUrl'].toString());
    }
    return null;
  }

  static Future<List<Artwork>> fetchMyArtworks() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/me/artworks', token: token);
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => _artworkFromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<List<Artwork>> fetchLikedArtworks() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/me/liked-artworks', token: token);
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => _artworkFromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<List<Tutorial>> fetchFavoriteTutorials() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/me/favorite-tutorials', token: token);
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => _tutorialFromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<List<CreativeProjectSummary>> fetchMyCreativeProjects() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/creative-projects/me', token: token);
    if (res['statusCode'] != 200) return [];
    final data = res['data'];
    if (data is! List) return [];
    return data
        .map((e) => CreativeProjectSummary.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<CreativeProjectDetail?> fetchCreativeProjectDetail(String id) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _get('/creative-projects/$id', token: token);
    if (res['statusCode'] != 200) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return CreativeProjectDetail.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<CreativeProjectDetail?> createCreativeProject({
    required String title,
    String? description,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _post(
      '/creative-projects',
      {
        'title': title.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
      },
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return CreativeProjectDetail.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<CreativeProjectDetail?> updateCreativeProject(
    String id, {
    String? title,
    String? description,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title.trim();
    if (description != null) body['description'] = description.trim();
    if (body.isEmpty) return fetchCreativeProjectDetail(id);
    final res = await _patch('/creative-projects/$id', body, token: token);
    if (res['statusCode'] != 200) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return CreativeProjectDetail.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<bool> deleteCreativeProject(String id) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _delete('/creative-projects/$id', token: token);
    return res['statusCode'] == 200;
  }

  static Future<List<Artwork>> fetchAvailableArtworksForProject(String projectId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get(
      '/creative-projects/$projectId/available-artworks',
      token: token,
    );
    if (res['statusCode'] != 200) return [];
    final data = res['data'];
    if (data is! List) return [];
    return data
        .map((e) => Artwork.fromApiJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<CreativeProjectDetail?> addArtworkToCreativeProject(
    String projectId,
    String artworkId,
  ) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _post(
      '/creative-projects/$projectId/artworks',
      {'artworkId': artworkId},
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return CreativeProjectDetail.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<CreativeProjectDetail?> removeArtworkFromCreativeProject(
    String projectId,
    String artworkId,
  ) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _delete(
      '/creative-projects/$projectId/artworks/$artworkId',
      token: token,
    );
    if (res['statusCode'] != 200) return null;
    final data = res['data'];
    if (data is! Map) return null;
    return CreativeProjectDetail.fromJson(Map<String, dynamic>.from(data));
  }

  static Future<bool> deleteArtwork(String artworkId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _delete('/artworks/$artworkId', token: token);
    return res['statusCode'] == 200;
  }

  static Future<List<Map<String, dynamic>>> fetchNotifications() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/notifications', token: token);
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<bool> markNotificationRead(String id) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _patch('/notifications/$id/read', {}, token: token);
    return res['statusCode'] == 200;
  }

  static Future<bool> markAllNotificationsRead() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _patch('/notifications/read-all', {}, token: token);
    return res['statusCode'] == 200;
  }

  static Future<List<Map<String, dynamic>>> searchUsers(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return [];
    final res = await _get('/users/search?search=${Uri.encodeQueryComponent(q)}');
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<bool> deleteAccount() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _delete('/users/me', token: token);
    return res['statusCode'] == 200;
  }

  static Future<Map<String, dynamic>?> fetchPublicUserProfile(String userId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return null;
    final res = await _get('/users/$userId/profile', token: token);
    if (res['statusCode'] != 200 || res['data'] is! Map) return null;
    return Map<String, dynamic>.from(res['data'] as Map);
  }

  static Future<List<Artwork>> fetchUserPublicArtworks(String userId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/users/$userId/artworks', token: token);
    final data = res['data'];
    if (res['statusCode'] != 200 || data is! List) return [];
    return data.map((e) => _artworkFromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<List<Map<String, dynamic>>> adminListUsers() async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return [];
    final res = await _get('/users/admin/list', token: token);
    final data = res['data'];
    if (data is! List) return [];
    return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<bool> adminSetUserActive(String userId, bool isActive) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res =
        await _patch('/users/admin/$userId/active', {'isActive': isActive}, token: token);
    return res['statusCode'] == 200;
  }

  static Future<bool> adminDeleteUser(String userId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _delete('/users/admin/$userId', token: token);
    return res['statusCode'] == 200;
  }

  static Future<bool> adminDeleteArtwork(String artworkId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _delete('/admin/artworks/$artworkId', token: token);
    return res['statusCode'] == 200;
  }

  static Future<List<Challenge>> fetchChallenges() async {
    final token = await AuthService.getAccessToken();
    final res = await _get(
      '/challenges',
      token: (token != null && token.isNotEmpty) ? token : null,
    );
    final data = res['data'];
    if (data is! List) return [];
    return data
        .map((e) => _challengeFromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  static Future<Map<String, dynamic>?> fetchChallengeDetail(String challengeId) async {
    final token = await AuthService.getAccessToken();
    final res = await _get(
      '/challenges/$challengeId',
      token: (token != null && token.isNotEmpty) ? token : null,
    );
    if (res['statusCode'] != 200 || res['data'] is! Map) return null;
    final data = Map<String, dynamic>.from(res['data'] as Map);
    final challenge = _challengeFromJson(data);
    final rawSubs = data['submissions'];
    final submissions = (rawSubs is List)
        ? rawSubs
            .map((e) => _challengeSubmissionFromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : <ChallengeSubmission>[];
    return {'challenge': challenge, 'submissions': submissions};
  }

  static Future<bool> createChallenge({
    required String title,
    required String description,
    String? criteria,
    required DateTime deadline,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _post(
      '/challenges',
      {
        'title': title.trim(),
        'description': description.trim(),
        if (criteria != null && criteria.trim().isNotEmpty) 'criteria': criteria.trim(),
        'deadline': deadline.toIso8601String(),
      },
      token: token,
    );
    return res['statusCode'] == 200 || res['statusCode'] == 201;
  }

  static Future<bool> acceptChallenge(String challengeId) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return false;
    final res = await _post('/challenges/$challengeId/accept', {}, token: token);
    return res['statusCode'] == 200 || res['statusCode'] == 201;
  }

  static Future<String?> submitChallenge({
    required String challengeId,
    required String artworkId,
    String? note,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return 'Ban chua dang nhap';
    final res = await _post(
      '/challenges/$challengeId/submissions',
      {'artworkId': artworkId, if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
      token: token,
    );
    if (res['statusCode'] == 200 || res['statusCode'] == 201) return null;
    return _extractError(res['data']) ?? 'Nop bai that bai';
  }

  static Future<String?> scoreChallengeSubmission({
    required String challengeId,
    required String submissionId,
    required double score,
    String? feedback,
  }) async {
    final token = await AuthService.getAccessToken();
    if (token == null || token.isEmpty) return 'Ban chua dang nhap';
    final res = await _patch(
      '/challenges/$challengeId/submissions/$submissionId/score',
      {'score': score, if (feedback != null && feedback.trim().isNotEmpty) 'feedback': feedback},
      token: token,
    );
    if (res['statusCode'] == 200 || res['statusCode'] == 201) return null;
    return _extractError(res['data']) ?? 'Cham diem that bai';
  }

  static Future<Map<String, dynamic>> _get(
    String path, {
    String? token,
  }) async {
    final req = await _httpClient.getUrl(Uri.parse('${ApiConfig.baseUrl}$path'));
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

  static Future<Map<String, dynamic>> _delete(
    String path, {
    String? token,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final req = await _httpClient.deleteUrl(url);
    req.headers.contentType = ContentType.json;
    if (token != null && token.isNotEmpty) {
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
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

  static Future<Map<String, dynamic>> _put(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$path');
    final req = await _httpClient.putUrl(url);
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

  static String? _extractError(dynamic data) {
    if (data is Map<String, dynamic>) {
      final message = data['message'];
      if (message is String) return message;
      if (message is List && message.isNotEmpty) {
        return message.first.toString();
      }
    }
    return null;
  }

  static Tutorial _tutorialFromJson(Map<String, dynamic> j) {
    final steps = (j['steps'] is List)
        ? (j['steps'] as List)
            .map((s) => TutorialStep(
                  id: (s as Map)['id']?.toString(),
                  stepOrder: _toInt(s['stepOrder']),
                  title: (s['title'] ?? '').toString(),
                  content: (s['content'] ?? '').toString(),
                  imageUrl: s['imageUrl']?.toString(),
                ))
            .toList()
        : null;

    final materials = (j['materials'] is List)
        ? (j['materials'] as List)
            .map((m) => TutorialMaterial(
                  id: (m as Map)['id']?.toString(),
                  name: (m['name'] ?? '').toString(),
                  quantity: m['quantity']?.toString(),
                  note: m['note']?.toString(),
                ))
            .toList()
        : null;

    return Tutorial(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      slug: j['slug']?.toString(),
      category: (j['category'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      thumbnailUrl: j['thumbnailUrl']?.toString(),
      difficultyLevel: j['difficultyLevel']?.toString(),
      createdBy: j['createdBy']?.toString(),
      createdAt: _toDateTime(j['createdAt']),
      updatedAt: _toDateTime(j['updatedAt']),
      authorName: (j['authorName'] ?? 'Unknown').toString(),
      authorUsername: (j['authorUsername'] ?? '').toString(),
      authorAvatarUrl: _absoluteUrl((j['authorAvatarUrl'] ?? '').toString()),
      stepCount: _toInt(j['stepCount']),
      steps: steps,
      materials: materials,
      reviewCount: _toInt(j['reviewCount']),
      averageRating: _toDouble(j['averageRating']),
      isSaved: _toBool(j['isFavorite'] ?? j['isSaved'], false),
    );
  }

  static TutorialReview _reviewFromJson(Map<String, dynamic> j) {
    return TutorialReview(
      id: (j['id'] ?? '').toString(),
      userId: (j['userId'] ?? '').toString(),
      userName: (j['userName'] ?? 'Unknown').toString(),
      userAvatarUrl: _absoluteUrl(j['userAvatarUrl']?.toString()),
      rating: _toInt(j['rating']),
      content: j['content']?.toString(),
      createdAt: _toDateTime(j['createdAt']) ?? DateTime.now(),
    );
  }

  static Artwork _artworkFromJson(Map<String, dynamic> j) {
    return Artwork(
      id: (j['id'] ?? '').toString(),
      userId: (j['userId'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      description: j['description']?.toString(),
      imageUrl: _absoluteUrl((j['imageUrl'] ?? '').toString()),
      sourceType: (j['sourceType'] ?? 'upload').toString(),
      isPublic: _toBool(j['isPublic'], true),
      createdAt: _toDateTime(j['createdAt']) ?? DateTime.now(),
      updatedAt: _toDateTime(j['updatedAt']),
      authorName: (j['authorName'] ?? 'Unknown').toString(),
      authorUsername: (j['authorUsername'] ?? '').toString(),
      authorAvatarUrl: _absoluteUrl((j['authorAvatarUrl'] ?? '').toString()),
      likeCount: _toInt(j['likeCount']),
      isLiked: _toBool(j['isLiked'], false),
    );
  }

  static ArtworkComment _commentFromJson(Map<String, dynamic> j) {
    return ArtworkComment(
      id: (j['id'] ?? '').toString(),
      artworkId: (j['artworkId'] ?? '').toString(),
      userId: (j['userId'] ?? '').toString(),
      authorName: (j['authorName'] ?? 'Unknown').toString(),
      authorUsername: (j['authorUsername'] ?? '').toString(),
      authorAvatarUrl: _absoluteUrl(j['authorAvatarUrl']?.toString()),
      content: (j['content'] ?? '').toString(),
      createdAt: _toDateTime(j['createdAt']) ?? DateTime.now(),
    );
  }

  static Challenge _challengeFromJson(Map<String, dynamic> j) {
    return Challenge(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      criteria: j['criteria']?.toString(),
      deadline: _toDateTime(j['deadline']) ?? DateTime.now(),
      status: (j['status'] ?? 'open').toString(),
      createdBy: (j['createdBy'] ?? '').toString(),
      creatorName: (j['creatorName'] ?? 'Unknown').toString(),
      creatorUsername: (j['creatorUsername'] ?? '').toString(),
      participantCount: _toInt(j['participantCount']),
      submissionCount: _toInt(j['submissionCount']),
      isAccepted: _toBool(j['isAccepted'], false),
    );
  }

  static ChallengeSubmission _challengeSubmissionFromJson(Map<String, dynamic> j) {
    return ChallengeSubmission(
      id: (j['id'] ?? '').toString(),
      challengeId: (j['challengeId'] ?? '').toString(),
      userId: (j['userId'] ?? '').toString(),
      userName: (j['userName'] ?? 'Unknown').toString(),
      userUsername: (j['userUsername'] ?? '').toString(),
      artworkId: (j['artworkId'] ?? '').toString(),
      artworkImageUrl: _absoluteUrl((j['artworkImageUrl'] ?? '').toString()),
      artworkTitle: (j['artworkTitle'] ?? '').toString(),
      note: j['note']?.toString(),
      score: j['score'] == null ? null : _toDouble(j['score']),
      feedback: j['feedback']?.toString(),
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    return int.tryParse('$v') ?? 0;
  }

  static double _toDouble(dynamic v) {
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse('$v') ?? 0;
  }

  static bool _toBool(dynamic v, bool fallback) {
    if (v is bool) return v;
    if (v is String) return v.toLowerCase() == 'true';
    return fallback;
  }

  static DateTime? _toDateTime(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  static String _absoluteUrl(String? raw) {
    final s = (raw ?? '').trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') ||
        s.startsWith('https://') ||
        s.startsWith('data:')) {
      return s;
    }
    if (!s.startsWith('/')) return s;
    final base = ApiConfig.baseUrl;
    final apiIndex = base.lastIndexOf('/api');
    final hostBase = apiIndex >= 0 ? base.substring(0, apiIndex) : base;
    return '$hostBase$s';
  }
}
