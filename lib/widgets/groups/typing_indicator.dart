import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Typing Indicator Widget - WhatsApp Parity Feature
///
/// Shows animated typing indicator when other users are typing.
/// Features:
/// - Real-time typing status from Firestore
/// - Animated bouncing dots
/// - Multiple users typing support
/// - Auto-timeout after 5 seconds
/// - Glassmorphic design
class TypingIndicator extends StatefulWidget {
  final String groupId;
  final String currentUserId;
  final bool showNames;

  const TypingIndicator({
    super.key,
    required this.groupId,
    required this.currentUserId,
    this.showNames = true,
  });

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with TickerProviderStateMixin {
  late AnimationController _dotController;
  late Animation<double> _dot1Animation;
  late Animation<double> _dot2Animation;
  late Animation<double> _dot3Animation;

  StreamSubscription<QuerySnapshot>? _typingSubscription;
  List<TypingUser> _typingUsers = [];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _listenToTypingUsers();
  }

  void _initAnimations() {
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    // Staggered animations for each dot
    _dot1Animation = Tween<double>(begin: 0, end: -8).animate(
      CurvedAnimation(
        parent: _dotController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeInOut),
      ),
    );

    _dot2Animation = Tween<double>(begin: 0, end: -8).animate(
      CurvedAnimation(
        parent: _dotController,
        curve: const Interval(0.2, 0.6, curve: Curves.easeInOut),
      ),
    );

    _dot3Animation = Tween<double>(begin: 0, end: -8).animate(
      CurvedAnimation(
        parent: _dotController,
        curve: const Interval(0.4, 0.8, curve: Curves.easeInOut),
      ),
    );
  }

  void _listenToTypingUsers() {
    _typingSubscription = FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId)
        .collection('typing')
        .where('isTyping', isEqualTo: true)
        .snapshots()
        .listen((snapshot) {
      final now = DateTime.now();
      final users = snapshot.docs
          .map((doc) => TypingUser.fromFirestore(doc))
          .where((user) =>
              user.userId != widget.currentUserId &&
              now.difference(user.timestamp).inSeconds < 5) // 5 second timeout
          .toList();

      if (mounted) {
        setState(() => _typingUsers = users);
      }
    });
  }

  @override
  void dispose() {
    _dotController.dispose();
    _typingSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_typingUsers.isEmpty) {
      return const SizedBox.shrink();
    }

    return AnimatedSlide(
      duration: const Duration(milliseconds: 200),
      offset: _typingUsers.isEmpty ? const Offset(0, 1) : Offset.zero,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: _typingUsers.isEmpty ? 0 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTypingDots(),
              const SizedBox(width: 8),
              Flexible(child: _buildTypingText()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypingDots() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: AnimatedBuilder(
        animation: _dotController,
        builder: (context, child) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDot(_dot1Animation.value),
              const SizedBox(width: 4),
              _buildDot(_dot2Animation.value),
              const SizedBox(width: 4),
              _buildDot(_dot3Animation.value),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDot(double offset) {
    return Transform.translate(
      offset: Offset(0, offset),
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.7),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildTypingText() {
    final String text;
    if (_typingUsers.length == 1) {
      text = widget.showNames
          ? '${_typingUsers.first.userName} is typing...'
          : 'typing...';
    } else if (_typingUsers.length == 2) {
      text = widget.showNames
          ? '${_typingUsers[0].userName} and ${_typingUsers[1].userName} are typing...'
          : '2 people typing...';
    } else {
      text = widget.showNames
          ? '${_typingUsers.first.userName} and ${_typingUsers.length - 1} others are typing...'
          : '${_typingUsers.length} people typing...';
    }

    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.7),
        fontSize: 13,
        fontStyle: FontStyle.italic,
      ),
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Typing user model
class TypingUser {
  final String odId;
  final String userId;
  final String userName;
  final DateTime timestamp;
  final bool isTyping;

  TypingUser({
    required this.odId,
    required this.userId,
    required this.userName,
    required this.timestamp,
    required this.isTyping,
  });

  factory TypingUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TypingUser(
      odId: doc.id,
      userId: data['userId'] as String? ?? '',
      userName: data['userName'] as String? ?? 'Unknown',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isTyping: data['isTyping'] as bool? ?? false,
    );
  }
}

/// Typing Service for managing typing status
class TypingService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static Timer? _typingTimer;

  /// Set user's typing status
  static Future<void> setTyping({
    required String groupId,
    required String userId,
    required String userName,
    bool isTyping = true,
  }) async {
    try {
      // Cancel existing timer
      _typingTimer?.cancel();

      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('typing')
          .doc(userId)
          .set({
        'userId': userId,
        'userName': userName,
        'isTyping': isTyping,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Auto-clear typing status after 5 seconds
      if (isTyping) {
        _typingTimer = Timer(const Duration(seconds: 5), () {
          clearTyping(groupId: groupId, userId: userId);
        });
      }
    } catch (e) {
      debugPrint('Error setting typing status: $e');
    }
  }

  /// Clear user's typing status
  static Future<void> clearTyping({
    required String groupId,
    required String userId,
  }) async {
    try {
      _typingTimer?.cancel();
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('typing')
          .doc(userId)
          .set({
        'isTyping': false,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error clearing typing status: $e');
    }
  }

  /// Dispose typing timer
  static void dispose() {
    _typingTimer?.cancel();
    _typingTimer = null;
  }
}

/// Inline typing indicator for message list
/// Shows a small bubble with typing animation
class InlineTypingBubble extends StatefulWidget {
  final List<TypingUser> typingUsers;

  const InlineTypingBubble({
    super.key,
    required this.typingUsers,
  });

  @override
  State<InlineTypingBubble> createState() => _InlineTypingBubbleState();
}

class _InlineTypingBubbleState extends State<InlineTypingBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.typingUsers.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Avatar placeholder
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                widget.typingUsers.first.userName.isNotEmpty
                    ? widget.typingUsers.first.userName[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Typing bubble
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    final delay = index * 0.2;
                    final value = ((_controller.value + delay) % 1.0);
                    final opacity = 0.3 + (0.7 * (1 - (value - 0.5).abs() * 2));

                    return Container(
                      margin: EdgeInsets.only(right: index < 2 ? 4 : 0),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: opacity),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
