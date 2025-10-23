import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_theme.dart';

/// Dashboard header with greeting and user info
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthProvider, UserProvider>(
      builder: (context, authProvider, userProvider, child) {
        final user = authProvider.user;
        final studentProfile = userProvider.user;

        // Get greeting based on time of day
        final hour = DateTime.now().hour;
        String greeting;
        if (hour < 12) {
          greeting = 'Good Morning';
        } else if (hour < 17) {
          greeting = 'Good Afternoon';
        } else {
          greeting = 'Good Evening';
        }

        return Container(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          decoration: AppTheme.cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              AppTheme.gradientText(
                greeting,
                style: AppTheme.headline4.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: AppTheme.spacingS),

              // User Name
              AppTheme.gradientText(
                user?.displayName ?? 'Student',
                style: AppTheme.headline2.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: AppTheme.spacingM),

              // Learning Style Badge
              if (studentProfile != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingM,
                    vertical: AppTheme.spacingS,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusL),
                    border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getLearningStyleIcon(
                            studentProfile.preferences['learningStyle'] ??
                                'visual'),
                        size: 16,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: AppTheme.spacingS),
                      Text(
                        '${_capitalizeFirst(studentProfile.preferences['learningStyle'] ?? 'visual')} Learner',
                        style: AppTheme.labelMedium.copyWith(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppTheme.spacingM),

              // Motivational Quote
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(height: AppTheme.spacingS),
                    Text(
                      _getMotivationalQuote(),
                      style: AppTheme.bodyMedium.copyWith(
                        color: Colors.white,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _getLearningStyleIcon(String learningStyle) {
    switch (learningStyle.toLowerCase()) {
      case 'visual':
        return Icons.visibility;
      case 'auditory':
        return Icons.hearing;
      case 'kinesthetic':
        return Icons.touch_app;
      case 'reading':
        return Icons.menu_book;
      default:
        return Icons.school;
    }
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String _getMotivationalQuote() {
    final quotes = [
      'The expert in anything was once a beginner.',
      'Success is the sum of small efforts repeated day in and day out.',
      'The only way to do great work is to love what you do.',
      'Learning never exhausts the mind.',
      'Education is the passport to the future.',
      'The future belongs to those who learn more skills.',
      'Invest in yourself. Your career is the engine of your wealth.',
      'The capacity to learn is a gift; the ability to learn is a skill.',
    ];

    final index = DateTime.now().day % quotes.length;
    return quotes[index];
  }
}
