import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/dashboard_screen.dart';
import 'theme/app_theme.dart';

class WalkingDistanceLogApp extends StatelessWidget {
  const WalkingDistanceLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Walking Distance Log',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      home: const _SplashScreenGate(),
    );
  }
}

class _SplashScreenGate extends StatefulWidget {
  const _SplashScreenGate();

  @override
  State<_SplashScreenGate> createState() => _SplashScreenGateState();
}

class _SplashScreenGateState extends State<_SplashScreenGate> {
  Timer? _timer;
  bool _showDashboard = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _showDashboard = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _showDashboard
          ? const DashboardScreen(key: ValueKey('dashboard'))
          : const _SplashScreen(key: ValueKey('splash')),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.seed,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: const SizedBox(
                    width: 112,
                    height: 112,
                    child: Icon(
                      Icons.directions_walk_rounded,
                      size: 68,
                      color: AppTheme.seed,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Walking Distance Log',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  'A little farther every day',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
