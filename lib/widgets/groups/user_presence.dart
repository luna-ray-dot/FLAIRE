import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// User Presence Service - WhatsApp Parity Feature
///
/// Tracks and displays user online/offline status with last seen time.
/// Features:
/// - Real-time presence tracking
/// - Last seen timestamp
/// - Battery-efficient polling
/// - Offline detection on app lifecycle
class UserPresenceService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static Timer? _heartbeatTimer;
  static String? _currentUserId;

  /// Initialize presence tracking for current user
  static Future<void> initialize({
    required String userId,
  }) async {
    _currentUserId = userId;
    await _setOnline();
    _startHeartbeat();
  }

  /// Start heartbeat to maintain online status
  static void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _setOnline(),
    );
  }

  /// Set user as online
  static Future<void> _setOnline() async {
    if (_currentUserId == null) return;

    try {
      await _firestore.collection('users').doc(_currentUserId).update({
        'presence': {
          'isOnline': true,
          'lastSeen': FieldValue.serverTimestamp(),
        },
      });
    } catch (e) {
      debugPrint('Error setting online status: $e');
    }
  }

  /// Set user as offline
  static Future<void> setOffline() async {
    if (_currentUserId == null) return;

    _heartbeatTimer?.cancel();

    try {
      await _firestore.collection('users').doc(_currentUserId).update({
        'presence': {
          'isOnline': false,
          'lastSeen': FieldValue.serverTimestamp(),
        },
      });
    } catch (e) {
      debugPrint('Error setting offline status: $e');
    }
  }

  /// Get user presence stream
  static Stream<UserPresence> getUserPresence(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((doc) {
      if (!doc.exists) {
        return UserPresence.offline();
      }
      final data = doc.data()!;
      final presence = data['presence'] as Map<String, dynamic>?;

      if (presence == null) {
        return UserPresence.offline();
      }

      return UserPresence(
        isOnline: presence['isOnline'] as bool? ?? false,
        lastSeen: (presence['lastSeen'] as Timestamp?)?.toDate(),
      );
    });
  }

  /// Dispose service
  static void dispose() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _currentUserId = null;
  }
}

/// User presence model
class UserPresence {
  final bool isOnline;
  final DateTime? lastSeen;

  UserPresence({
    required this.isOnline,
    this.lastSeen,
  });

  factory UserPresence.offline() {
    return UserPresence(isOnline: false);
  }

  /// Format last seen for display
  String get lastSeenText {
    if (isOnline) return 'online';
    if (lastSeen == null) return 'offline';

    final now = DateTime.now();
    final diff = now.difference(lastSeen!);

    if (diff.inMinutes < 1) {
      return 'last seen just now';
    } else if (diff.inMinutes < 60) {
      return 'last seen ${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return 'last seen ${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return 'last seen yesterday';
    } else if (diff.inDays < 7) {
      return 'last seen ${diff.inDays} days ago';
    } else {
      return 'last seen on ${lastSeen!.month}/${lastSeen!.day}';
    }
  }
}

/// Online Status Indicator Widget
///
/// Shows a small green dot for online users
class OnlineStatusIndicator extends StatelessWidget {
  final String userId;
  final double size;
  final bool showOffline;

  const OnlineStatusIndicator({
    super.key,
    required this.userId,
    this.size = 12,
    this.showOffline = false,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserPresence>(
      stream: UserPresenceService.getUserPresence(userId),
      builder: (context, snapshot) {
        final isOnline = snapshot.data?.isOnline ?? false;

        if (!isOnline && !showOffline) {
          return const SizedBox.shrink();
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isOnline ? const Color(0xFF25D366) : Colors.grey,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: size * 0.15,
            ),
            boxShadow: isOnline
                ? [
                    BoxShadow(
                      color: const Color(0xFF25D366).withValues(alpha: 0.5),
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
        );
      },
    );
  }
}

/// Last Seen Text Widget
///
/// Displays formatted last seen time
class LastSeenText extends StatelessWidget {
  final String userId;
  final TextStyle? style;
  final String? onlineText;

  const LastSeenText({
    super.key,
    required this.userId,
    this.style,
    this.onlineText,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserPresence>(
      stream: UserPresenceService.getUserPresence(userId),
      builder: (context, snapshot) {
        final presence = snapshot.data ?? UserPresence.offline();

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            presence.isOnline
                ? (onlineText ?? 'online')
                : presence.lastSeenText,
            key: ValueKey(presence.lastSeenText),
            style: style ??
                TextStyle(
                  fontSize: 12,
                  color: presence.isOnline
                      ? const Color(0xFF25D366)
                      : Colors.white.withValues(alpha: 0.6),
                ),
          ),
        );
      },
    );
  }
}

/// User Presence Badge
///
/// Combines avatar with online status indicator
class UserPresenceBadge extends StatelessWidget {
  final String userId;
  final Widget avatar;
  final double indicatorSize;
  final Alignment indicatorPosition;

  const UserPresenceBadge({
    super.key,
    required this.userId,
    required this.avatar,
    this.indicatorSize = 14,
    this.indicatorPosition = Alignment.bottomRight,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        avatar,
        Positioned(
          right: indicatorPosition == Alignment.bottomRight ||
                  indicatorPosition == Alignment.topRight
              ? 0
              : null,
          left: indicatorPosition == Alignment.bottomLeft ||
                  indicatorPosition == Alignment.topLeft
              ? 0
              : null,
          bottom: indicatorPosition == Alignment.bottomRight ||
                  indicatorPosition == Alignment.bottomLeft
              ? 0
              : null,
          top: indicatorPosition == Alignment.topRight ||
                  indicatorPosition == Alignment.topLeft
              ? 0
              : null,
          child: OnlineStatusIndicator(
            userId: userId,
            size: indicatorSize,
          ),
        ),
      ],
    );
  }
}

/// Chat Header with Presence
///
/// Shows user/group name with online status or typing indicator
class ChatHeaderPresence extends StatelessWidget {
  final String userId;
  final String userName;
  final bool isGroup;
  final int? memberCount;
  final List<String>? typingUserNames;

  const ChatHeaderPresence({
    super.key,
    required this.userId,
    required this.userName,
    this.isGroup = false,
    this.memberCount,
    this.typingUserNames,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          userName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        _buildSubtitle(),
      ],
    );
  }

  Widget _buildSubtitle() {
    // Show typing indicator if someone is typing
    if (typingUserNames != null && typingUserNames!.isNotEmpty) {
      final text = typingUserNames!.length == 1
          ? '${typingUserNames!.first} is typing...'
          : '${typingUserNames!.length} people typing...';

      return Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: Colors.greenAccent.withValues(alpha: 0.9),
          fontStyle: FontStyle.italic,
        ),
      );
    }

    // For groups, show member count
    if (isGroup) {
      return Text(
        '$memberCount members',
        style: TextStyle(
          fontSize: 12,
          color: Colors.white.withValues(alpha: 0.6),
        ),
      );
    }

    // For 1:1 chats, show online status
    return LastSeenText(
      userId: userId,
      style: TextStyle(
        fontSize: 12,
        color: Colors.white.withValues(alpha: 0.6),
      ),
    );
  }
}

/// Group Online Members Counter
///
/// Shows how many group members are currently online
class GroupOnlineCounter extends StatelessWidget {
  final List<String> memberIds;
  final TextStyle? style;

  const GroupOnlineCounter({
    super.key,
    required this.memberIds,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<UserPresence>>(
      stream: _combinePresenceStreams(),
      builder: (context, snapshot) {
        final presences = snapshot.data ?? [];
        final onlineCount = presences.where((p) => p.isOnline).length;

        return Text(
          '$onlineCount/${memberIds.length} online',
          style: style ??
              TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.6),
              ),
        );
      },
    );
  }

  Stream<List<UserPresence>> _combinePresenceStreams() {
    if (memberIds.isEmpty) {
      return Stream.value([]);
    }

    return Stream.periodic(const Duration(seconds: 5)).asyncMap((_) async {
      final futures = memberIds.map((id) async {
        // Get last emitted value from each stream
        return await UserPresenceService.getUserPresence(id).first;
      });
      return Future.wait(futures);
    });
  }
}
