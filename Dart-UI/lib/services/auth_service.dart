import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import 'storage_service.dart';

class AuthService {
  static const String _sessionTokenKey = 'auth_session_token';
  static const String _refreshTokenKey = 'auth_refresh_token';
  static const String _sessionEmailKey = 'auth_session_email';
  static const String _rememberMeKey = 'auth_remember_me';
  static final HttpClient _httpClient = HttpClient();

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_sessionTokenKey);
    return token != null && token.isNotEmpty;
  }

  static Future<bool> validateSession() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_rememberMeKey) ?? true;
    if (!remember) {
      await logout();
      return false;
    }

    final token = await getAccessToken();
    if (token == null || token.isEmpty) return false;
    try {
      final response = await _get('/auth/me', token: token);
      if (response['statusCode'] != 200) return false;
      final user = response['data'] as Map<String, dynamic>;
      await _saveUserProfileFromAuthResponse({'user': user});
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> getCurrentEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionEmailKey);
  }

  static Future<String?> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    try {
      final response = await _post(
        '/auth/register',
        {
          'fullName': fullName.trim(),
          'username': username.trim().toLowerCase(),
          'email': _normalizeEmail(email),
          'password': password,
        },
      );
      if (response['statusCode'] != 201 && response['statusCode'] != 200) {
        return _extractError(response['data']) ?? 'Dang ky that bai';
      }

      final data = response['data'] as Map<String, dynamic>;
      await _createSession(
        token: (data['accessToken'] ?? '').toString(),
        refreshToken: (data['refreshToken'] ?? '').toString(),
        email: ((data['user'] as Map<String, dynamic>?)?['email'] ?? email)
            .toString(),
        rememberMe: rememberMe,
      );
      await _saveUserProfileFromAuthResponse(data);
      return null;
    } catch (_) {
      return 'Khong the ket noi den may chu';
    }
  }

  static Future<String?> login({
    required String identifier,
    required String password,
    bool rememberMe = true,
  }) async {
    try {
      final response = await _post(
        '/auth/login',
        {
          'identifier': identifier.trim(),
          'password': password,
        },
      );
      if (response['statusCode'] != 200 && response['statusCode'] != 201) {
        return _extractError(response['data']) ?? 'Dang nhap that bai';
      }

      final data = response['data'] as Map<String, dynamic>;
      await _createSession(
        token: (data['accessToken'] ?? '').toString(),
        refreshToken: (data['refreshToken'] ?? '').toString(),
        email: ((data['user'] as Map<String, dynamic>?)?['email'] ?? identifier)
            .toString(),
        rememberMe: rememberMe,
      );
      await _saveUserProfileFromAuthResponse(data);
      return null;
    } catch (_) {
      return 'Khong the ket noi den may chu';
    }
  }

  static Future<void> logout() async {
    final token = await getAccessToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _post('/auth/logout', {}, token: token);
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_sessionEmailKey);
    await prefs.remove(_rememberMeKey);
  }

  static Future<void> seedDemoUserIfNeeded() async {
    return;
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sessionTokenKey);
  }

  static Future<Map<String, dynamic>?> fetchProfile() async {
    try {
      final token = await getAccessToken();
      if (token == null || token.isEmpty) return null;
      final res = await _get('/users/profile', token: token);
      if (res['statusCode'] != 200 || res['data'] is! Map) return null;
      final user = Map<String, dynamic>.from(res['data'] as Map);
      await _saveUserProfileFromAuthResponse({'user': user});
      return user;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> updateProfile({
    required String fullName,
    required String bio,
    required String avatarUrl,
  }) async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) return 'Ban chua dang nhap';
    final res = await _put(
      '/users/profile',
      {'fullName': fullName.trim(), 'bio': bio.trim(), 'avatarUrl': avatarUrl},
      token: token,
    );
    if (res['statusCode'] != 200 || res['data'] is! Map) {
      return _extractError(res['data']) ?? 'Cap nhat ho so that bai';
    }
    await _saveUserProfileFromAuthResponse({'user': res['data']});
    return null;
  }

  static Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = await getAccessToken();
    if (token == null || token.isEmpty) return 'Ban chua dang nhap';
    final res = await _post(
      '/auth/change-password',
      {'currentPassword': currentPassword, 'newPassword': newPassword},
      token: token,
    );
    if (res['statusCode'] != 200 && res['statusCode'] != 201) {
      return _extractError(res['data']) ?? 'Doi mat khau that bai';
    }
    return null;
  }

  static Future<Map<String, dynamic>> forgotPassword(String email) async {
    final res = await _post('/auth/forgot-password', {'email': _normalizeEmail(email)});
    if (res['statusCode'] != 200 && res['statusCode'] != 201) {
      return {'ok': false, 'message': _extractError(res['data']) ?? 'Yeu cau that bai'};
    }
    final data = (res['data'] is Map)
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return {'ok': true, ...data};
  }

  static Future<String?> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    final res = await _post('/auth/reset-password', {
      'token': token,
      'newPassword': newPassword,
    });
    if (res['statusCode'] != 200 && res['statusCode'] != 201) {
      return _extractError(res['data']) ?? 'Dat lai mat khau that bai';
    }
    return null;
  }

  static Future<void> _createSession({
    required String token,
    required String refreshToken,
    required String email,
    required bool rememberMe,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionTokenKey, token);
    await prefs.setString(_refreshTokenKey, refreshToken);
    await prefs.setString(_sessionEmailKey, email);
    await prefs.setBool(_rememberMeKey, rememberMe);
  }

  static String _normalizeEmail(String value) => value.trim().toLowerCase();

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
    final res = await req.close();
    final content = await utf8.decodeStream(res);
    final decoded =
        content.isEmpty ? <String, dynamic>{} : jsonDecode(content) as dynamic;
    return {
      'statusCode': res.statusCode,
      'data': decoded,
    };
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
    final res = await req.close();
    final content = await utf8.decodeStream(res);
    final decoded =
        content.isEmpty ? <String, dynamic>{} : jsonDecode(content) as dynamic;
    return {
      'statusCode': res.statusCode,
      'data': decoded,
    };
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
    final res = await req.close();
    final content = await utf8.decodeStream(res);
    final decoded =
        content.isEmpty ? <String, dynamic>{} : jsonDecode(content) as dynamic;
    return {
      'statusCode': res.statusCode,
      'data': decoded,
    };
  }

  static Future<void> _saveUserProfileFromAuthResponse(
    Map<String, dynamic> authResponse,
  ) async {
    final user =
        (authResponse['user'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{};
    if (user.isEmpty) return;

    final existing = await StorageService.getProfile();
    await StorageService.saveProfile({
      ...existing,
      'id': user['id'],
      'email': user['email'],
      'fullName': user['fullName'],
      'username': user['username'],
      'avatarUrl': user['avatarUrl'],
      'bio': user['bio'],
      'role': user['role'],
      'isActive': user['isActive'],
      'name': user['fullName'],
      'avatar': user['avatarUrl'] ?? '',
    });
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
}
