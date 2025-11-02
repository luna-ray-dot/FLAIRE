import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'ai_tutor_chat_screen.dart';
import 'ai_tutor_history_screen.dart';
import 'ai_tutor_settings_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
import '../../widgets/journal/floating_journal_button.dart';

class AITutorMainScreen extends StatefulWidget {
  const AITutorMainScreen({super.key});

  @override
  State<AITutorMainScreen> createState() => _AITutorMainScreenState();
}

class _AITutorMainScreenState extends State<AITutorMainScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Stack(
      children: [
        PopScope(
          canPop: true,
          onPopInvokedWithResult: (bool didPop, dynamic result) async {
            if (didPop) {
              // Clean up when navigating back
              return;
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: AppTheme.gradientText(
                'AI Assistant',
                style: ResponsiveTypography.headline2(context),
              ),
              elevation: 0,
              iconTheme: IconThemeData(color: context.overlayIconColor),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  // Navigate back to dashboard
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/dashboard',
                    (route) => false,
                  );
                },
              ),
              bottom: TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(
                    icon: Icon(Icons.chat),
                    text: 'Chat',
                  ),
                  Tab(
                    icon: Icon(Icons.history),
                    text: 'History',
                  ),
                  Tab(
                    icon: Icon(Icons.settings),
                    text: 'Settings',
                  ),
                ],
              ),
            ),
            body: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              decoration: BoxDecoration(
                gradient: gradientProvider.currentGradient,
              ),
              child: TabBarView(
                controller: _tabController,
                children: const [
                  AITutorChatScreen(),
                  AITutorHistoryScreen(),
                  AITutorSettingsScreen(),
                ],
              ),
            ),
          ),
        ),
        // Floating Journal Button
        const FloatingJournalButton(),
      ],
    );
  }
}
