import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local profile keys aligned with `users` + BTL (`GET/PUT /api/users/profile`).
/// `phone` / `location` are not in [create_tables.sql]; kept for UI until API extends schema.
class StorageService {
  static const String _profileKey = 'user_profile';
  static const String _artworksKey = 'user_artworks';

  static Future<void> saveProfile(Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile));
  }

  /// Normalizes legacy keys (`name`, `avatar`) → API/SQL names (`fullName`, `avatarUrl`).
  static Future<Map<String, dynamic>> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final String? profileStr = prefs.getString(_profileKey);
    if (profileStr != null) {
      final Map<String, dynamic> raw =
          Map<String, dynamic>.from(jsonDecode(profileStr) as Map);
      return _normalizeProfile(raw);
    }
    return _defaultProfile();
  }

  static Map<String, dynamic> _normalizeProfile(Map<String, dynamic> raw) {
    final name = raw['fullName'] ?? raw['name'];
    final avatar = raw['avatarUrl'] ?? raw['avatar'];
    final username = raw['username'];
    return {
      ...raw,
      if (name != null) 'fullName': name,
      if (avatar != null) 'avatarUrl': avatar,
      if (username != null) 'username': username,
    };
  }

  /// Defaults match `users` columns used by BTL; stats are client-only aggregates.
  static Map<String, dynamic> _defaultProfile() {
    return {
      'id': '00000000-0000-0000-0000-000000000000',
      'email': 'madn6@artlearn.com',
      'username': 'madn6',
      'fullName': 'MAD-N6',
      'bio': 'Đam mê nghệ thuật và sáng tạo',
      'avatarUrl': 'https://i.pravatar.cc/150?img=4',
      'phone': '+84 123 456 789',
      'location': 'Hà Nội, Việt Nam',
      'totalLessons': 12,
      'totalArtworks': 24,
      'followers': 156,
      'totalLikes': 156,
      'totalSaved': 45,
    };
  }

  static Future<void> saveArtwork(String imagePath) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? artworks = prefs.getStringList(_artworksKey);
    final List<String> newArtworks = artworks ?? [];
    newArtworks.add(imagePath);
    await prefs.setStringList(_artworksKey, newArtworks);
  }

  static Future<List<String>> getArtworks() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_artworksKey) ?? [];
  }
}
