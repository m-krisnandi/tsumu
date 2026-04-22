import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_provider.dart';
import 'core/services/notification_service.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/favorites/favorites_screen.dart';
import 'presentation/screens/statistics/statistics_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService().rescheduleIfEnabled();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: const TsumuApp(),
    ),
  );
}

class TsumuApp extends StatelessWidget {
  const TsumuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;
    return MaterialApp(
      title: 'Tsumu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  final _favKey = GlobalKey<FavoritesScreenState>();
  final _statsKey = GlobalKey<StatisticsScreenState>();

  late final List<Widget> _screens = [
    const HomeScreen(),
    FavoritesScreen(key: _favKey),
    StatisticsScreen(key: _statsKey, onNavigateToTab: _onTabSelected),
  ];

  void _onTabSelected(int index) {
    setState(() => _currentIndex = index);
    if (index == 1) _favKey.currentState?.refresh();
    if (index == 2) _statsKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_outline_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Favorites',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Statistics',
            ),
          ],
        ),
      ),
    );
  }
}
