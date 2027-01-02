import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../../theme/cycle_theme.dart';
import '../calendar/calendar_screen.dart';
import '../couple/couple_space_screen.dart';
import '../settings/settings_screen.dart';
import 'home_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = CycleColors.adaptivePrimary(context);
    final unreadCount = ref.watch(unreadCoupleInteractionsCountProvider);

    final Widget coupleIcon = unreadCount > 0
        ? Badge.count(
            count: unreadCount,
            child: const Icon(Icons.favorite_border_rounded),
          )
        : const Icon(Icons.favorite_border_rounded);

    final Widget coupleSelectedIcon = unreadCount > 0
        ? Badge.count(
            count: unreadCount,
            child: Icon(Icons.favorite_rounded, color: primary),
          )
        : Icon(Icons.favorite_rounded, color: primary);

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          TickerMode(
            enabled: _index == 0,
            child: HomeScreen(
              isVisible: _index == 0,
              onOpenCoupleSpace: () => setState(() => _index = 2),
            ),
          ),
          TickerMode(
            enabled: _index == 1,
            child: const CalendarScreen(),
          ),
          TickerMode(
            enabled: _index == 2,
            child: CoupleSpaceScreen(isVisible: _index == 2),
          ),
          TickerMode(
            enabled: _index == 3,
            child: const SettingsScreen(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: isDark ? CycleColors.surfaceDark : CycleColors.surfaceLight,
        indicatorColor: primary.withValues(alpha: isDark ? 0.2 : 0.14),
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa, color: primary),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month, color: primary),
            label: 'Kalender',
          ),
          NavigationDestination(
            icon: coupleIcon,
            selectedIcon: coupleSelectedIcon,
            label: 'Pasangan',
            tooltip: 'Ruang Pasangan',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: primary),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
