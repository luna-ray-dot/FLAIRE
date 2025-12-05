import 'dart:ui';
import 'package:flutter/material.dart';
import 'battle_lobby_screen.dart';
import 'battle_discovery_screen.dart';
import 'practice/practice_home_screen.dart';
import '../tournament/tournament_home_screen.dart';
import '../spectator/spectator_home_screen.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';

class BattleMainScreen extends StatefulWidget {
  const BattleMainScreen({super.key});

  @override
  State<BattleMainScreen> createState() => _BattleMainScreenState();
}

class _BattleMainScreenState extends State<BattleMainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const BattleLobbyScreen(),
    const BattleDiscoveryScreen(),
    const PracticeHomeScreen(),
    const TournamentHomeScreen(),
    const SpectatorHomeScreen(),
  ];

  final List<BottomNavigationBarItem> _navItems = [
    const BottomNavigationBarItem(
      icon: Icon(Icons.sports_esports),
      label: 'Battles',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.search),
      label: 'Discovery',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.quiz),
      label: 'Practice',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.emoji_events),
      label: 'Tournaments',
    ),
    const BottomNavigationBarItem(
      icon: Icon(Icons.visibility),
      label: 'Spectate',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 🎨 Onboarding-style gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          body: IndexedStack(
            index: _selectedIndex,
            children: _screens,
          ),
          bottomNavigationBar: ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                ),
                child: BottomNavigationBar(
                  type: BottomNavigationBarType.fixed,
                  currentIndex: _selectedIndex,
                  onTap: (index) {
                    setState(() {
                      _selectedIndex = index;
                    });
                  },
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  selectedItemColor: Theme.of(context).colorScheme.primary,
                  unselectedItemColor: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                  items: _navItems,
                ),
              ),
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.battleMainRoute,
          ),
        ),
      ],
    );
  }
}
