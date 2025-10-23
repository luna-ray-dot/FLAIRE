import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/ai/premium_ai_chat_screen.dart';

class DraggableAIAssistant extends StatefulWidget {
  const DraggableAIAssistant({super.key});

  @override
  State<DraggableAIAssistant> createState() => _DraggableAIAssistantState();
}

class _DraggableAIAssistantState extends State<DraggableAIAssistant>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _particleController;

  Offset _position =
      const Offset(0.85, 0.85); // Default bottom-right (85% of screen)
  bool _isDragging = false;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadSavedPosition();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedPosition() async {
    final prefs = await SharedPreferences.getInstance();
    final x = prefs.getDouble('ai_button_x') ?? 0.85;
    final y = prefs.getDouble('ai_button_y') ?? 0.85;
    setState(() {
      _position = Offset(x, y);
    });
  }

  Future<void> _savePosition() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('ai_button_x', _position.dx);
    await prefs.setDouble('ai_button_y', _position.dy);
  }

  void _onPanStart(DragStartDetails details) {
    setState(() => _isDragging = true);
  }

  void _onPanUpdate(DragUpdateDetails details, Size screenSize) {
    setState(() {
      // Calculate new position as percentage of screen
      double newX = (_position.dx * screenSize.width + details.delta.dx) /
          screenSize.width;
      double newY = (_position.dy * screenSize.height + details.delta.dy) /
          screenSize.height;

      // Clamp position to screen bounds (with padding for button size)
      const padding = 0.1; // 10% padding
      newX = newX.clamp(padding, 1.0 - padding);
      newY = newY.clamp(padding, 1.0 - padding);

      _position = Offset(newX, newY);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() => _isDragging = false);
    _savePosition();
  }

  void _openChat() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const PremiumAIChatScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubicEmphasized;
          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final buttonSize = _isExpanded ? 180.0 : 70.0;

    return Positioned(
      left: _position.dx * screenSize.width - buttonSize / 2,
      top: _position.dy * screenSize.height - buttonSize / 2,
      child: GestureDetector(
        onPanStart: _onPanStart,
        onPanUpdate: (details) => _onPanUpdate(details, screenSize),
        onPanEnd: _onPanEnd,
        onTap: _isDragging ? null : _openChat,
        onLongPress: () {
          setState(() => _isExpanded = !_isExpanded);
        },
        child: MouseRegion(
          onEnter: (_) => setState(() => _isExpanded = true),
          onExit: (_) => setState(() => _isExpanded = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubicEmphasized,
            width: buttonSize,
            height: buttonSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Orbiting particles
                ..._buildOrbitingParticles(),

                // Main button
                Container(
                  width: _isExpanded ? 160 : 60,
                  height: _isExpanded ? 160 : 60,
                  decoration: BoxDecoration(
                    shape: _isExpanded ? BoxShape.rectangle : BoxShape.circle,
                    borderRadius:
                        _isExpanded ? BorderRadius.circular(30) : null,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF6366F1),
                        Color(0xFF8B5CF6),
                        Color(0xFFEC4899),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.6),
                        blurRadius: _isDragging ? 30 : 20,
                        spreadRadius: _isDragging ? 5 : 2,
                      ),
                    ],
                  ),
                  child: _isExpanded
                      ? const Center(
                          child: Text(
                            'FLAIRE AI',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.auto_awesome,
                          color: Colors.white,
                          size: 30,
                        ),
                )
                    .animate(onPlay: (controller) => controller.repeat())
                    .shimmer(
                        duration: 2000.ms,
                        color: Colors.white.withValues(alpha: 0.3))
                    .then()
                    .shake(duration: 3000.ms, hz: 0.5, rotation: 0.05),

                // Pulse effect
                if (!_isDragging)
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Container(
                        width: 60 + (_pulseController.value * 20),
                        height: 60 + (_pulseController.value * 20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(
                              alpha: 0.3 * (1 - _pulseController.value),
                            ),
                            width: 2,
                          ),
                        ),
                      );
                    },
                  ),

                // Drag indicator
                if (_isDragging)
                  Positioned(
                    bottom: -30,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Release to place',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildOrbitingParticles() {
    if (_isExpanded || _isDragging) return [];

    return List.generate(3, (index) {
      final angle = (index * 120.0) + (_particleController.value * 360);
      final radians = angle * (3.14159 / 180);
      final distance = 35.0;

      return Positioned(
        left: 35 + (distance * math.cos(radians)),
        top: 35 + (distance * math.sin(radians)),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.8),
                Colors.purple.withValues(alpha: 0.6),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withValues(alpha: 0.5),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
      );
    });
  }
}
