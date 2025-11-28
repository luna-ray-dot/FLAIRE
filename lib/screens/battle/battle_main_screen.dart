import 'package:flutter/material.dart';
import 'battle_lobby_screen.dart';
import 'battle_discovery_screen.dart';
import 'practice/practice_home_screen.dart';
import '../tournament/tournament_home_screen.dart';
import '../spectator/spectator_home_screen.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../utils/theme_helper.dart';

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
        Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: _screens,
          ),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _selectedIndex,
            onTap: (index) {
              setState(() {
                _selectedIndex = index;
              });
            },
            selectedItemColor: Colors.deepPurple,
            unselectedItemColor: context.textSecondary,
            items: _navItems,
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
