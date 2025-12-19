import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

/// Direct Messages List Screen
/// Displays all direct message conversations for the current user
class DirectMessagesListScreen extends StatefulWidget {
  const DirectMessagesListScreen({super.key});

  @override
  State<DirectMessagesListScreen> createState() =>
      _DirectMessagesListScreenState();
}

class _DirectMessagesListScreenState extends State<DirectMessagesListScreen> {
  final _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  String _formatTimestamp(DateTime? timestamp) {
    if (timestamp == null) return '';

    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d').format(timestamp);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUserId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Messages')),
        body: const Center(child: Text('Please log in to view messages')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Direct Messages'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: Implement message search
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Message search coming soon')),
              );
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('conversations')
              .where('participants', arrayContains: _currentUserId)
              .orderBy('lastMessageTime', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.message_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No messages yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Start a conversation with your study buddies!',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final data = doc.data() as Map<String, dynamic>;

                final participants =
                    List<String>.from(data['participants'] ?? []);
                final otherUserId = participants.firstWhere(
                  (id) => id != _currentUserId,
                  orElse: () => '',
                );

                if (otherUserId.isEmpty) return const SizedBox.shrink();

                return FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('users')
                      .doc(otherUserId)
                      .get(),
                  builder: (context, userSnapshot) {
                    if (!userSnapshot.hasData) {
                      return const ListTile(
                        title: Text('Loading...'),
                      );
                    }

                    final userData =
                        userSnapshot.data!.data() as Map<String, dynamic>? ??
                            {};
                    final otherUserName =
                        userData['displayName'] ?? 'Unknown User';
                    final otherUserPhoto = userData['photoURL'] as String?;
                    final lastMessage = data['lastMessage'] ?? '';
                    final lastMessageTime =
                        (data['lastMessageTime'] as Timestamp?)?.toDate();
                    final unreadCount =
                        data['unreadCount_$_currentUserId'] ?? 0;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: otherUserPhoto != null
                            ? NetworkImage(otherUserPhoto)
                            : null,
                        child: otherUserPhoto == null
                            ? Text(otherUserName[0].toUpperCase())
                            : null,
                      ),
                      title: Text(
                        otherUserName,
                        style: TextStyle(
                          fontWeight: unreadCount > 0
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: unreadCount > 0
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (lastMessageTime != null)
                            Text(
                              _formatTimestamp(lastMessageTime),
                              style: TextStyle(
                                fontSize: 12,
                                color: unreadCount > 0
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.grey,
                              ),
                            ),
                          if (unreadCount > 0) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$unreadCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          '/directMessageChat',
                          arguments: {
                            'userId': otherUserId,
                            'userName': otherUserName,
                            'userPhoto': otherUserPhoto,
                          },
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Implement user search/friend list to start new conversation
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('New conversation feature coming soon')),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
