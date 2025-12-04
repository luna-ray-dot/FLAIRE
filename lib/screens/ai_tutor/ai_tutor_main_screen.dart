import 'package:flutter/material.dart';
import 'dart:ui';
import 'unified_ai_chat_screen.dart'; // 🎯 Updated to use unified screen
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/journal/floating_journal_button.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';

class AITutorMainScreen extends StatefulWidget {
  const AITutorMainScreen({super.key});

  @override
  State<AITutorMainScreen> createState() => _AITutorMainScreenState();
}

class _AITutorMainScreenState extends State<AITutorMainScreen> {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Stack(
      children: [
        PopScope(
          canPop: true,
          onPopInvokedWithResult: (bool didPop, dynamic result) async {
            if (didPop) {
              return;
            }
          },
          child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              flexibleSpace: ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colorScheme.primary.withValues(alpha: 0.15),
                          colorScheme.secondary.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primary.withValues(alpha: 0.2),
                          colorScheme.secondary.withValues(alpha: 0.2),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Icon(
                      Icons.psychology_rounded,
                      color: colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'AI Tutor',
                    style: ResponsiveTypography.headline2(context).copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              iconTheme: IconThemeData(color: context.overlayIconColor),
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Icon(Icons.arrow_back, size: 20),
                ),
                onPressed: () {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    '/dashboard',
                    (route) => false,
                  );
                },
              ),
            ),
            body: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colorScheme.primary.withValues(alpha: 0.08),
                    colorScheme.secondary.withValues(alpha: 0.08),
                    colorScheme.tertiary.withValues(alpha: 0.08),
                  ],
                ),
              ),
              child: const SafeArea(
                child: UnifiedAIChatScreen(),
              ),
            ),
            bottomNavigationBar: const GlassmorphicBottomNav(
              currentRoute: AppRouter.aiTutorMainRoute,
            ),
          ),
        ),
        // Floating Journal Button
        const FloatingJournalButton(),
      ],
    );
  }
}
