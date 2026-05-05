import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsService extends ChangeNotifier {
  static const _themeKey = 'app_theme_mode';
  static const _langKey = 'app_language_code';
  static const _notifKey = 'app_notifications_enabled';

  static final AppSettingsService instance = AppSettingsService._();
  AppSettingsService._();

  ThemeMode _themeMode = ThemeMode.light;
  String _languageCode = 'vi';
  bool _notificationsEnabled = true;
  bool _initialized = false;

  ThemeMode get themeMode => _themeMode;
  String get languageCode => _languageCode;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get initialized => _initialized;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final themeRaw = prefs.getString(_themeKey) ?? 'light';
    _themeMode = themeRaw == 'dark' ? ThemeMode.dark : ThemeMode.light;
    _languageCode = prefs.getString(_langKey) ?? 'vi';
    _notificationsEnabled = prefs.getBool(_notifKey) ?? true;
    _initialized = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> setLanguageCode(String code) async {
    _languageCode = code == 'en' ? 'en' : 'vi';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, _languageCode);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifKey, enabled);
  }
}
