import 'package:flutter/material.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'app_dependencies.dart';

class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String settings = '/settings';

  static Map<String, WidgetBuilder> routes(AppDependencies dependencies) => {
    login: (context) => LoginScreen(authService: dependencies.authService),
    register: (context) =>
        RegisterScreen(authService: dependencies.authService),
    home: (context) => HomeScreen(dependencies: dependencies),
    profile: (context) => ProfileScreen(
      authService: dependencies.authService,
      profileRepository: dependencies.profileRepository,
    ),
    settings: (context) => SettingsScreen(
      authService: dependencies.authService,
      profileRepository: dependencies.profileRepository,
    ),
  };
}
