import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';
import '../../utils/input_validator.dart';
import '../../navigation/app_router.dart';

/// Direct Message Screen
/// One-on-one chat between two users
///
/// 🚀 Integrated with User Profile Screen
class DirectMessageScreen extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final String? otherUserPhoto;

  const DirectMessageScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserPhoto,
  });

  @override
  State<DirectMessageScreen> createState() => _DirectMessageScreenState();
}

class _DirectMessageScreenState extends State<DirectMessageScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _conversationId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeConversation();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeConversation() async {
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) return;

    try {
      // Create conversation ID (sorted user IDs for consistency)
      final userIds = [currentUser.id, widget.otherUserId]..sort();
      _conversationId = '${userIds[0]}_${userIds[1]}';

      // Check if conversation exists, create if not
      final convDoc = await FirebaseFirestore.instance
          .collection('conversations')
          .doc(_conversationId)
          .get();

      if (!convDoc.exists) {
        await FirebaseFirestore.instance
            .collection('conversations')
            .doc(_conversationId)
            .set({
          'participants': [currentUser.id, widget.otherUserId],
          'participantNames': {
            currentUser.id: currentUser.displayName,
            widget.otherUserId: widget.otherUserName,
          },
          'createdAt': FieldValue.serverTimestamp(),
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastMessage': null,
        });
      }
    } catch (e) {
      Logger.error('Error initializing conversation: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _conversationId == null) return;

    final currentUser = context.read<AuthProvider>().user;
    if (currentUser == null) return;

    try {
      // ✅ Sanitize message content for XSS protection
      final sanitizedMessage =
          InputValidator.sanitizeMessage(text, maxLength: 2000);

      // Validate sanitized message isn't empty
      if (sanitizedMessage.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message contains invalid content')),
        );
        return;
      }

      // Check for XSS patterns
      if (InputValidator.containsXss(text)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Message contains potentially dangerous content')),
        );
        return;
      }

      _messageController.clear();

      // Add message with sanitized content
      await FirebaseFirestore.instance
          .collection('conversations')
          .doc(_conversationId)
          .collection('messages')
          .add({
        'senderId': currentUser.id,
        'senderName': currentUser.displayName,
        'content': sanitizedMessage, // ✅ Using sanitized message
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // Update conversation
      await FirebaseFirestore.instance
          .collection('conversations')
          .doc(_conversationId)
          .update({
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastMessage': sanitizedMessage, // ✅ Using sanitized message
      });

      // Scroll to bottom
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      Logger.error('Error sending message: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to send message')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();
    final currentUser = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            GestureDetector(
              onTap: () {
                Navigator.pushNamed(
                  context,
                  AppRouter.userProfileRoute,
                  arguments: {'userId': widget.otherUserId},
                );
              },
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.blue,
                backgroundImage: widget.otherUserPhoto != null
                    ? NetworkImage(widget.otherUserPhoto!)
                    : null,
                child: widget.otherUserPhoto == null
                    ? Text(
                        widget.otherUserName.substring(0, 1).toUpperCase(),
                        style: const TextStyle(color: Colors.white),
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () {
                Navigator.pushNamed(
                  context,
                  AppRouter.userProfileRoute,
                  arguments: {'userId': widget.otherUserId},
                );
              },
              child: Text(
                widget.otherUserName,
                style: ResponsiveTypography.title2(context),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: _buildMessagesList(currentUser),
                  ),
                  _buildMessageInput(),
                ],
              ),
      ),
    );
  }

  Widget _buildMessagesList(User? currentUser) {
    if (_conversationId == null || currentUser == null) {
      return const Center(child: Text('Unable to load messages'));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('conversations')
          .doc(_conversationId)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final messages = snapshot.data!.docs;

        if (messages.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.chat_bubble_outline,
                    size: 64, color: Colors.white54),
                const SizedBox(height: 16),
                Text(
                  'Start a conversation!',
                  style: ResponsiveTypography.title2(context).copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final message = messages[index].data() as Map<String, dynamic>;
            final isMe = message['senderId'] == currentUser.id;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment:
                    isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                children: [
                  if (!isMe) ...[
                    GestureDetector(
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRouter.userProfileRoute,
                          arguments: {'userId': widget.otherUserId},
                        );
                      },
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.blue,
                        backgroundImage: widget.otherUserPhoto != null
                            ? NetworkImage(widget.otherUserPhoto!)
                            : null,
                        child: widget.otherUserPhoto == null
                            ? Text(
                                widget.otherUserName
                                    .substring(0, 1)
                                    .toUpperCase(),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isMe
                            ? Colors.blue.withValues(alpha: 0.3)
                            : Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        message['content'] ?? '',
                        style: ResponsiveTypography.body1(context).copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  if (isMe) const SizedBox(width: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle:
                    TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _sendMessage,
            icon: const Icon(Icons.send, color: Colors.white),
            style: IconButton.styleFrom(
              backgroundColor: Colors.blue.withValues(alpha: 0.3),
              padding: const EdgeInsets.all(12),
            ),
          ),
        ],
      ),
    );
  }
}
