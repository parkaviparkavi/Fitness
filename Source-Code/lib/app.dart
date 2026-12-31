import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'services/walk_store.dart';
import 'screens/dashboard_screen.dart';
import 'theme/app_theme.dart';

class WalkingDistanceLogApp extends StatefulWidget {
  const WalkingDistanceLogApp({super.key});

  @override
  State<WalkingDistanceLogApp> createState() => _WalkingDistanceLogAppState();
}

class _WalkingDistanceLogAppState extends State<WalkingDistanceLogApp> {
  final _store = const WalkStore();
  bool _isDarkMode = false;
  bool _isThemeReady = false;
  Object? _themeLoadError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadThemeMode());
  }

  Future<void> _loadThemeMode() async {
    try {
      final isDarkMode = await _store.loadDarkMode();
      if (!mounted) return;
      setState(() {
        _isDarkMode = isDarkMode;
        _isThemeReady = true;
        _themeLoadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _themeLoadError = error);
    }
  }

  Future<void> _saveThemeMode(bool isDarkMode) async {
    await _store.saveDarkMode(isDarkMode);
    if (!mounted) return;
    setState(() => _isDarkMode = isDarkMode);
  }

  Future<void> _resetThemeMode() async {
    if (!mounted) return;
    setState(() => _isDarkMode = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Walking Distance Log',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _themeLoadError == null
          ? _SplashScreenGate(
              store: _store,
              isDarkMode: _isDarkMode,
              isThemeReady: _isThemeReady,
              onThemeModeChanged: _saveThemeMode,
              onAllDataCleared: _resetThemeMode,
            )
          : _ThemeLoadError(
              error: _themeLoadError!,
              onRetry: () {
                setState(() {
                  _themeLoadError = null;
                  _isThemeReady = false;
                });
                unawaited(_loadThemeMode());
              },
            ),
    );
  }
}

class _SplashScreenGate extends StatefulWidget {
  const _SplashScreenGate({
    required this.store,
    required this.isDarkMode,
    required this.isThemeReady,
    required this.onThemeModeChanged,
    required this.onAllDataCleared,
  });

  final WalkStore store;
  final bool isDarkMode;
  final bool isThemeReady;
  final Future<void> Function(bool isDarkMode) onThemeModeChanged;
  final Future<void> Function() onAllDataCleared;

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
      child: _showDashboard && widget.isThemeReady
          ? DashboardScreen(
              key: const ValueKey('dashboard'),
              store: widget.store,
              isDarkMode: widget.isDarkMode,
              onThemeModeChanged: widget.onThemeModeChanged,
              onAllDataCleared: widget.onAllDataCleared,
            )
          : const _SplashScreen(key: ValueKey('splash')),
    );
  }
}

class _ThemeLoadError extends StatelessWidget {
  const _ThemeLoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Appearance settings could not be loaded.'),
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      ),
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
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.88)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
