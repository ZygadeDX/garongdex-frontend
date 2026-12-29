import 'package:flutter/material.dart';

import 'models/user_model.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'widgets/garongdex_logo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppTheme.loadSavedThemeMode();
  runApp(const GarongDexApp());
}

/// Root widget aplikasi GarongDex.
class GarongDexApp extends StatelessWidget {
  final AuthService? authService;

  const GarongDexApp({
    super.key,
    this.authService,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'GarongDex',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: _AuthGate(authService: authService),
        );
      },
    );
  }
}

class _AuthGate extends StatefulWidget {
  final AuthService? authService;

  const _AuthGate({this.authService});

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final AuthService _authService;
  late final Future<User?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _sessionFuture = _loadSavedSession();
  }

  Future<User?> _loadSavedSession() async {
    final hasSession = await _authService.hasActiveSession();
    if (!hasSession) return null;
    return _authService.getSavedUser();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppTheme.forestGreen,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GarongDexLogo(size: 76, lightMode: true),
                  SizedBox(height: 24),
                  CircularProgressIndicator(
                    color: AppTheme.cream,
                    strokeWidth: 2.5,
                  ),
                ],
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user != null) {
          return DashboardScreen(
            user: user,
            authService: _authService,
          );
        }

        return LoginScreen(authService: _authService);
      },
    );
  }
}
