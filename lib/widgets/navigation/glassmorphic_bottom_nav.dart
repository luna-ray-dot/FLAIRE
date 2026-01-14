import 'dart:ui';
import 'package:flutter/material.dart';
import '../../navigation/app_router.dart';
import '../../l10n/app_localizations.dart';

/// Glassmorphic bottom navigation bar with 5 beautifully styled buttons
/// Appears on every screen for quick access to main features
class GlassmorphicBottomNav extends StatelessWidget {
  final String currentRoute;

  const GlassmorphicBottomNav({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.2),
                  Colors.white.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildNavButton(
                  context,
                  icon: Icons.home_rounded,
                  label: l10n?.dashboard ?? 'Home',
                  route: AppRouter.dashboardRoute,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  ),
                ),
                _buildNavButton(
                  context,
                  icon: Icons.book_rounded,
                  label: l10n?.study ?? 'Study',
                  route: AppRouter.studyRoute,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFf093fb), Color(0xFFF5576c)],
                  ),
                ),
                _buildNavButton(
                  context,
                  icon: Icons.mic_rounded,
                  label: 'Podcast',
                  route: AppRouter.podcastGeneratorRoute,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE91E63), Color(0xFF9C27B0)],
                  ),
                  isCenter: true,
                ),
                _buildNavButton(
                  context,
                  icon: Icons.psychology_rounded,
                  label: l10n?.aiTutor ?? 'AI Tutor',
                  route: AppRouter.aiTutorMainRoute,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4facfe), Color(0xFF00f2fe)],
                  ),
                ),
                _buildNavButton(
                  context,
                  icon: Icons.quiz_rounded,
                  label: l10n?.exams ?? 'Exams',
                  route: AppRouter.examsRoute,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF43e97b), Color(0xFF38f9d7)],
                  ),
                ),
                _buildNavButton(
                  context,
                  icon: Icons.auto_stories_rounded,
                  label: l10n?.review ?? 'Review',
                  route: AppRouter.reviewRoute,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFfa709a), Color(0xFFfee140)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
    required Gradient gradient,
    bool isCenter = false,
  }) {
    final isActive = currentRoute == route;

    return GestureDetector(
      onTap: () {
        if (!isActive) {
          Navigator.of(context).pushReplacementNamed(route);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: isCenter ? 60 : 50,
        height: isCenter ? 60 : 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: isActive ? gradient : null,
          color: isActive ? null : Colors.white.withValues(alpha: 0.1),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: gradient.colors.first.withValues(alpha: 0.4),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ]
              : [],
          border: Border.all(
            color: isActive
                ? Colors.white.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.2),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.6),
              size: isCenter ? 28 : 22,
            ),
            if (!isCenter) const SizedBox(height: 2),
            if (!isCenter)
              Text(
                label,
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  color:
                      isActive ? Colors.white : Colors.white.withValues(alpha: 0.6),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}

/// Wrapper widget to add glassmorphic bottom nav to any screen
class ScreenWithBottomNav extends StatelessWidget {
  final Widget child;
  final String currentRoute;

  const ScreenWithBottomNav({
    super.key,
    required this.child,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(currentRoute: currentRoute),
        ),
      ],
    );
  }
}
