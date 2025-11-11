import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../screens/upload/upload_screen.dart';
import '../screens/study/add_subject_screen.dart';
import '../screens/groups/create_group_screen.dart';
import '../screens/battle/create_battle_wizard_screen.dart'; // ⭐ P1.1: Updated to new wizard
import '../screens/ai_tutor/practice_session_screen.dart';
import '../screens/ai_tutor/ai_tutor_main_screen.dart'; // Updated to use main screen
import '../models/enhanced_battle.dart';
// Removed quick flashcard creator bottom sheet in favor of timed session quick action

/// Alignment options for the Quick Actions FAB
enum QuickFabAlignment { bottomRight, centerDocked }

class QuickActionsFAB extends StatefulWidget {
  const QuickActionsFAB(
      {super.key, this.alignment = QuickFabAlignment.bottomRight});

  final QuickFabAlignment alignment;

  @override
  State<QuickActionsFAB> createState() => _QuickActionsFABState();
}

class _QuickActionsFABState extends State<QuickActionsFAB>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _animationController;
  late Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleExpansion() {
    setState(() {
      _isExpanded = !_isExpanded;
    });

    if (_isExpanded) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }

  void _navigateToScreen(Widget screen) {
    _toggleExpansion();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  // Reserved: quick flashcard creator bottom sheet could be reintroduced later

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Backdrop
        if (_isExpanded)
          Positioned.fill(
            child: GestureDetector(
              onTap: _toggleExpansion,
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
              ),
            ),
          ),

        // Quick action buttons (position depends on alignment)
        if (widget.alignment == QuickFabAlignment.bottomRight)
          Positioned(
            bottom: 80,
            right: 16,
            child: _buildActionsColumn(),
          )
        else
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 92),
              child: _buildActionsColumn(),
            ),
          ),

        // Main FAB (position depends on alignment)
        if (widget.alignment == QuickFabAlignment.bottomRight)
          Positioned(
            bottom: 16,
            right: 16,
            child: _buildFab(context),
          )
        else
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildFab(context),
            ),
          ),
      ],
    );
  }

  Widget _buildFab(BuildContext context) {
    return FloatingActionButton(
      onPressed: _toggleExpansion,
      backgroundColor: Theme.of(context).colorScheme.primary,
      child: AnimatedRotation(
        turns: _isExpanded ? 0.125 : 0.0,
        duration: const Duration(milliseconds: 300),
        child: Icon(
          _isExpanded ? Icons.close : Icons.add,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildActionsColumn() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // AI Chat Assistant
        _buildQuickActionButton(
          icon: Icons.smart_toy,
          label: 'AI Assistant',
          color: Colors.deepPurple,
          onTap: () => _navigateToScreen(
              const AITutorMainScreen()), // Updated to main screen
          delay: 0,
        ),

        const SizedBox(height: 12),

        // Upload notes
        _buildQuickActionButton(
          icon: Icons.upload,
          label: 'Upload Notes',
          color: Colors.blue,
          onTap: () => _navigateToScreen(const UploadScreen()),
          delay: 100,
        ),

        const SizedBox(height: 12),

        // Create Subject
        _buildQuickActionButton(
          icon: Icons.library_add,
          label: 'Create Subject',
          color: Colors.green,
          onTap: () => _navigateToScreen(const AddSubjectScreen()),
          delay: 200,
        ),

        const SizedBox(height: 12),

        // Create Group
        _buildQuickActionButton(
          icon: Icons.group_add,
          label: 'Create Group',
          color: Colors.orange,
          onTap: () => _navigateToScreen(const CreateGroupScreen()),
          delay: 300,
        ),

        const SizedBox(height: 12),

        // Start Battle
        _buildQuickActionButton(
          icon: Icons.sports_esports,
          label: 'Start Battle',
          color: Colors.purple,
          onTap: () => _navigateToScreen(
              const CreateBattleWizardScreen()), // ⭐ P1.1: New wizard
          delay: 400,
        ),

        const SizedBox(height: 12),

        // Start Timed Study Session
        _buildQuickActionButton(
          icon: Icons.timer,
          label: 'Timed Study',
          color: Colors.teal,
          onTap: () => _navigateToScreen(
            const PracticeSessionScreen(
              arguments: {
                'questionCount': 10,
                'timeLimit': 600, // 10 minutes
                'difficulty': BattleDifficulty.medium,
              },
            ),
          ),
          delay: 500,
        ),
      ],
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required int delay,
  }) {
    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _expandAnimation.value,
          child: Opacity(
            opacity: _expandAnimation.value,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    )
        .animate(delay: Duration(milliseconds: delay))
        .fadeIn(duration: 200.ms)
        .slideX(begin: 0.5, end: 0, duration: 200.ms);
  }
}
