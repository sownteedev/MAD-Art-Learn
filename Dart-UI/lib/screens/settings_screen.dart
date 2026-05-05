import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/app_settings_service.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../services/content_service.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import 'change_password_screen.dart';
import 'notifications_screen.dart';
import 'admin_screen.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final p = await StorageService.getProfile();
    if (!mounted) return;
    setState(() => _isAdmin = (p['role'] ?? '').toString() == 'admin');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).iconTheme.color),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.t('settings'),
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
      ),
      body: ListView(
        children: [
          _buildSection(context.t('account'), [
            _buildMenuItem(
              Icons.person_outline,
              context.t('editProfile'),
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                );
              },
            ),
            _buildMenuItem(
              Icons.lock_outline,
              context.t('changePassword'),
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
                );
              },
            ),
          ]),
          _buildSection(context.t('generalSettings'), [
            _buildSwitchItem(
              Icons.notifications_outlined,
              context.t('notifications'),
              AppSettingsService.instance.notificationsEnabled,
              (value) async {
                await AppSettingsService.instance.setNotificationsEnabled(value);
                if (mounted) setState(() {});
              },
            ),
            _buildMenuItem(
              Icons.notifications_active_outlined,
              context.t('viewNotifications'),
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
              },
            ),
            _buildSwitchItem(
              Icons.dark_mode_outlined,
              context.t('darkMode'),
              AppSettingsService.instance.themeMode == ThemeMode.dark,
              (value) async {
                await AppSettingsService.instance
                    .setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
                if (mounted) setState(() {});
              },
            ),
            _buildDropdownItem(
              Icons.language_outlined,
              context.t('language'),
              AppSettingsService.instance.languageCode,
              const {'vi': 'Tiếng Việt', 'en': 'English'},
              (value) async {
                if (value == null) return;
                await AppSettingsService.instance.setLanguageCode(value);
                if (mounted) setState(() {});
              },
            ),
          ]),
          _buildSection(context.t('data'), [
            _buildMenuItem(
              Icons.delete_forever_outlined,
              context.t('deleteAccount'),
                  () {
                _showDeleteAccountDialog();
              },
            ),
            _buildMenuItem(
              Icons.delete_outline,
              context.t('clearCache'),
                  () {
                _showClearCacheDialog();
              },
            ),
          ]),
          if (_isAdmin)
            _buildSection('Quản trị', [
              _buildMenuItem(
                Icons.admin_panel_settings_outlined,
                'Trang quản trị',
                    () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen()),
                  );
                },
              ),
            ]),
          _buildSection(context.t('aboutSection'), [
            _buildMenuItem(
              Icons.info_outline,
              context.t('aboutApp'),
                  () {
                _showAboutDialog();
              },
            ),
            _buildMenuItem(
              Icons.star_outline,
              context.t('rateApp'),
                  () {},
            ),
          ]),
          const SizedBox(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton(
              onPressed: () {
                _showLogoutDialog();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                context.t('logout'),
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textLight),
      onTap: onTap,
    );
  }

  Widget _buildSwitchItem(IconData icon, String title, bool value, Function(bool) onChanged) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.primary,
      ),
    );
  }

  Widget _buildDropdownItem(
    IconData icon,
    String title,
    String value,
    Map<String, String> items,
    Function(String?) onChanged,
  ) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 15,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
      ),
      trailing: DropdownButton<String>(
        value: value,
        items: items.entries.map((item) {
          return DropdownMenuItem(value: item.key, child: Text(item.value));
        }).toList(),
        onChanged: onChanged,
        underline: const SizedBox(),
      ),
    );
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('cacheTitle')),
        content: Text(context.t('cacheConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.t('cacheDone'))),
              );
            },
            child: Text(context.t('delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('aboutApp')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.brush, size: 48, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(
              'ArtLearn',
              style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '${context.t('version')} 1.0.0',
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.textLight),
            ),
            const SizedBox(height: 16),
            Text(
              context.t('aboutTagline'),
              style: GoogleFonts.inter(fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('close')),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('logoutTitle')),
        content: Text(context.t('logoutConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await AuthService.logout();
              if (!mounted) return;
              Navigator.of(context, rootNavigator: true)
                  .pushNamedAndRemoveUntil('/login', (route) => false);
            },
            child: Text(context.t('logout'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.t('deleteAccountTitle')),
        content: Text(context.t('deleteAccountConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await ContentService.deleteAccount();
              if (!mounted) return;
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.t('deleteAccountFailed'))),
                );
                return;
              }
              await AuthService.logout();
              if (!mounted) return;
              Navigator.of(context, rootNavigator: true)
                  .pushNamedAndRemoveUntil('/login', (route) => false);
            },
            child: Text(context.t('delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}