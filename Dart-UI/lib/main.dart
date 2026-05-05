import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/auth_service.dart';
import 'services/app_settings_service.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/admin_screen.dart';
import 'utils/colors.dart';
import 'screens/create_tutorial_screen.dart';
import 'screens/inbox_screen.dart';
import 'screens/challenges_screen.dart';
import 'screens/creative_projects_screen.dart';

void main() {
  runApp(const ArtLearnApp());
}

class ArtLearnApp extends StatefulWidget {
  const ArtLearnApp({super.key});

  @override
  State<ArtLearnApp> createState() => _ArtLearnAppState();
}

class _ArtLearnAppState extends State<ArtLearnApp> {
  @override
  void initState() {
    super.initState();
    AppSettingsService.instance.init();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettingsService.instance,
      builder: (context, _) {
        final settings = AppSettingsService.instance;
        return MaterialApp(
          title: 'ArtLearn',
          debugShowCheckedModeBanner: false,
          locale: Locale(settings.languageCode),
          supportedLocales: const [Locale('vi'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          themeMode: settings.themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            fontFamily: GoogleFonts.inter().fontFamily,
            primaryColor: AppColors.primary,
            scaffoldBackgroundColor: AppColors.background,
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              secondary: AppColors.secondary,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: IconThemeData(color: AppColors.text),
            ),
        ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            fontFamily: GoogleFonts.inter().fontFamily,
            scaffoldBackgroundColor: const Color(0xFF0B0D12),
            cardColor: const Color(0xFF171B22),
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              secondary: AppColors.secondary,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF171B22),
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.white),
            ),
          ),
          initialRoute: '/auth-gate',
          routes: {
            '/auth-gate': (context) => const AuthGate(),
            '/': (context) => const MainNavigationScreen(initialIndex: 0),
            '/tutorials': (context) => const MainNavigationScreen(initialIndex: 1),
            '/draw': (context) => const MainNavigationScreen(initialIndex: 2),
            '/explore': (context) => const MainNavigationScreen(initialIndex: 3),
            '/profile': (context) => const MainNavigationScreen(initialIndex: 4),
            '/login': (context) => const LoginScreen(),
            '/register': (context) => const RegisterScreen(),
            '/forgot-password': (context) => const ForgotPasswordScreen(),
            '/notifications': (context) => const NotificationsScreen(),
            '/admin': (context) => const AdminScreen(),
            '/create-tutorial': (context) => const CreateTutorialScreen(),
            '/inbox': (context) => const InboxScreen(),
            '/challenges': (context) => const ChallengesScreen(),
            '/creative-projects': (context) => const CreativeProjectsScreen(),
            '/reset-password': (context) {
              final args = ModalRoute.of(context)?.settings.arguments;
              return ResetPasswordScreen(initialToken: args as String?);
            },
          },
        );
      },
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<bool> _future;

  @override
  void initState() {
    super.initState();
    _future = _prepare();
  }

  Future<bool> _prepare() async {
    await AuthService.seedDemoUserIfNeeded();
    return AuthService.validateSession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data == true
            ? const MainNavigationScreen(initialIndex: 0)
            : const LoginScreen();
      },
    );
  }
}