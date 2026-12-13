import 'dart:async';

import 'package:flutter/material.dart';

import '../features/auth/domain/auth_service.dart';
import 'app_dependencies.dart';
import 'routes.dart';
import 'theme/app_theme.dart';

class AgriSmartGuideApp extends StatefulWidget {
  final String initialRoute;
  final AppDependencies dependencies;

  const AgriSmartGuideApp({
    super.key,
    required this.initialRoute,
    required this.dependencies,
  });

  AuthService get authService => dependencies.authService;

  @override
  State<AgriSmartGuideApp> createState() => _AgriSmartGuideAppState();
}

class _AgriSmartGuideAppState extends State<AgriSmartGuideApp> {
  late StreamSubscription<AuthUser?> _authSubscription;
  late String? _userId;
  late String _initialRoute;
  int _session = 0;

  @override
  void initState() {
    super.initState();
    _userId = widget.authService.currentUser?.uid;
    _initialRoute = _userId == null && widget.initialRoute != AppRoutes.register
        ? AppRoutes.login
        : widget.initialRoute;
    _watchAuth();
  }

  void _watchAuth() {
    _authSubscription = widget.authService.authStateChanges().listen((user) {
      if (_userId == user?.uid) return;
      setState(() => _startSession(user?.uid));
    });
  }

  void _startSession(String? userId) {
    _userId = userId;
    _initialRoute = userId == null ? AppRoutes.login : AppRoutes.home;
    _session++;
  }

  @override
  void didUpdateWidget(AgriSmartGuideApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authService == widget.authService) return;
    unawaited(_authSubscription.cancel());
    _startSession(widget.authService.currentUser?.uid);
    _watchAuth();
  }

  @override
  void dispose() {
    unawaited(_authSubscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Discard the previous account's routes, dialogs, and data subscriptions.
      key: ValueKey(_session),
      title: 'Agri Smart Guide',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      initialRoute: _initialRoute,
      routes: AppRoutes.routes(widget.dependencies),
    );
  }
}
