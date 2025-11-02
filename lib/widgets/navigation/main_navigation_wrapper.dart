import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../screens/dashboard/dashboard_screen.dart';

/// Main navigation wrapper widget
/// Directly shows dashboard with GlassmorphicBottomNav (5 buttons)
class MainNavigationWrapper extends StatefulWidget {
  const MainNavigationWrapper({super.key});

  @override
  State<MainNavigationWrapper> createState() => _MainNavigationWrapperState();
}

class _MainNavigationWrapperState extends State<MainNavigationWrapper> {
  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        // Show dashboard directly - it has its own GlassmorphicBottomNav
        return const DashboardScreen();
      },
    );
  }
}
