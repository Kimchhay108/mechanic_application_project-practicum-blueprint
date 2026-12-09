import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'providers/app_providers.dart';
import 'screens/garages_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const ProviderScope(child: MotoCareApp()));
}

class MotoCareApp extends ConsumerStatefulWidget {
  const MotoCareApp({super.key});

  @override
  ConsumerState<MotoCareApp> createState() => _MotoCareAppState();
}

class _MotoCareAppState extends ConsumerState<MotoCareApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authProvider.notifier).checkSavedToken());
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return MaterialApp(
      title: 'MotoCare Cambodia',
      debugShowCheckedModeBanner: false,
      theme: MotoCareTheme.light,
      home: auth.isAuthenticated ? const MainShell() : const LoginScreen(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _screens = [
    HomeScreen(),
    GaragesScreen(),
    HistoryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: MotoCareColors.surface,
        indicatorColor: MotoCareColors.navySoft,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: MotoCareColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.location_on_outlined),
            selectedIcon:
                Icon(Icons.location_on, color: MotoCareColors.primary),
            label: 'Garages',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history, color: MotoCareColors.primary),
            label: 'History',
          ),
        ],
      ),
    );
  }
}
