import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/splash_screen.dart';
import 'services/budget_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Pre-load persisted envelopes & transactions during Splash so HomeScreen
  // already has the real saved balances on its very first frame.
  BudgetController.instance.initialize();

  // Royal Indigo splash status bar with light icons for a seamless app launch
  SystemChrome.setSystemUIOverlayStyle(AppTheme.pureBlackOverlay);

  runApp(const BudgetMateApp());
}

/// Root application widget wiring the animated Splash -> Login / Register -> Home flow.
class BudgetMateApp extends StatelessWidget {
  const BudgetMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Budget Mate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
      },
    );
  }
}
