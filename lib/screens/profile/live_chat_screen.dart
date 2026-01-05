// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';

import '../../widgets/universal/gradient_scaffold.dart';
class LiveChatScreen extends StatefulWidget {
  const LiveChatScreen({super.key});

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  bool _isTyping = false;
  String? _currentUserId;
  String? _currentUserName;
  String? _supportAgentId;
  String? _supportAgentName;
  bool _isAgentOnline = false;
  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeChat() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      _currentUserId = authProvider.user!.id;
      _currentUserName = authProvider.user!.displayName;

      // Get or create support agent
      await _getSupportAgent();

      // Load chat history
      await _loadChatHistory();

      // Listen for new messages
      _listenForMessages();

      // Check agent online status
      _checkAgentStatus();
    } catch (e) {
      Logger.error('Error initializing chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error initializing chat: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _getSupportAgent() async {
    try {
      // Get the first available support agent
      final agentsQuery = await _firestore
          .collection('support_agents')
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (agentsQuery.docs.isNotEmpty) {
        final agentDoc = agentsQuery.docs.first;
        _supportAgentId = agentDoc.id;
        _supportAgentName = agentDoc.data()['name'] ?? 'Support Agent';
      } else {
        // Create a default support agent if none exists
        final agentRef = await _firestore.collection('support_agents').add({
          'name': 'Support Agent',
          'isActive': true,
          'isOnline': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
        _supportAgentId = agentRef.id;
        _supportAgentName = 'Support Agent';
      }
    } catch (e) {
      Logger.error('Error getting support agent: $e');
      _supportAgentName = 'Support Agent';
    }
  }

  Future<void> _loadChatHistory() async {
    try {
      final chatQuery = await _firestore
          .collection('support_chats')
          .where('userId', isEqualTo: _currentUserId)
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      _messages =
          chatQuery.docs.map((doc) => doc.data()).toList().reversed.toList();
    } catch (e) {
      Logger.error('Error loading chat history: $e');
    }
  }

  void _listenForMessages() {
    _firestore
        .collection('support_chats')
        .where('userId', isEqualTo: _currentUserId)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen((snapshot) {
      if (mounted) {
        setState(() {
          _messages =
              snapshot.docs.map((doc) => doc.data()).toList().reversed.toList();
        });
        _scrollToBottom();
      }
    });
  }

  void _checkAgentStatus() {
    if (_supportAgentId != null) {
      _firestore
          .collection('support_agents')
          .doc(_supportAgentId!)
          .snapshots()
          .listen((snapshot) {
        if (mounted && snapshot.exists) {
          setState(() {
            _isAgentOnline = snapshot.data()?['isOnline'] ?? false;
          });
        }
      });
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final messageText = _messageController.text.trim();
    _messageController.clear();

    try {
      await _firestore.collection('support_chats').add({
        'userId': _currentUserId,
        'userName': _currentUserName,
        'agentId': _supportAgentId,
        'agentName': _supportAgentName,
        'message': messageText,
        'sender': 'user',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      // Simulate agent response (in real app, this would be handled by support agents)
      _simulateAgentResponse(messageText);
    } catch (e) {
      Logger.error('Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sending message: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _simulateAgentResponse(String userMessage) async {
    // Simulate typing indicator
    setState(() => _isTyping = true);

    // Wait for a realistic response time
    await Future.delayed(const Duration(seconds: 2));

    final String response = _generateResponse(userMessage);

    try {
      await _firestore.collection('support_chats').add({
        'userId': _currentUserId,
        'userName': _currentUserName,
        'agentId': _supportAgentId,
        'agentName': _supportAgentName,
        'message': response,
        'sender': 'agent',
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': true,
      });
    } catch (e) {
      Logger.error('Error sending agent response: $e');
    } finally {
      if (mounted) {
        setState(() => _isTyping = false);
      }
    }
  }

  String _generateResponse(String userMessage) {
    final message = userMessage.toLowerCase();

    if (message.contains('hello') || message.contains('hi')) {
      return 'Hello! How can I help you today?';
    } else if (message.contains('problem') ||
        message.contains('issue') ||
        message.contains('bug')) {
      return 'I\'m sorry to hear you\'re experiencing an issue. Can you please provide more details about what\'s happening?';
    } else if (message.contains('study') || message.contains('flashcard')) {
      return 'I\'d be happy to help with study features! What specific aspect would you like to know about?';
    } else if (message.contains('battle') || message.contains('competition')) {
      return 'Battles are a great way to compete with friends! You can create or join battles from the Battles tab.';
    } else if (message.contains('group') || message.contains('chat')) {
      return 'Study groups allow you to collaborate with other students. You can create or join groups from the Groups tab.';
    } else if (message.contains('account') || message.contains('profile')) {
      return 'For account-related questions, you can update your profile from the Profile tab or contact us directly.';
    } else if (message.contains('thank') || message.contains('thanks')) {
      return 'You\'re welcome! Is there anything else I can help you with?';
    } else {
      return 'Thank you for your message. I\'m here to help! Could you please provide more details about what you need assistance with?';
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Live Support'),
            Text(
              _isAgentOnline ? 'Online' : 'Offline',
              style: TextStyle(
                fontSize: 12,
                color: _isAgentOnline ? Colors.green : Colors.grey,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showChatInfo,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Chat messages
                Expanded(
                  child: _messages.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                size: 64,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.3),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Start a conversation with our support team',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _messages.length + (_isTyping ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == _messages.length && _isTyping) {
                              return _buildTypingIndicator();
                            }
                            return _buildMessageBubble(_messages[index]);
                          },
                        ),
                ),

                // Message input
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context)
                            .colorScheme
                            .outline
                            .withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: const InputDecoration(
                            hintText: 'Type your message...',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          maxLines: null,
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send),
                        style: IconButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isUser = message['sender'] == 'user';
    final timestamp = message['timestamp'] as Timestamp?;
    final time = timestamp != null
        ? DateTime.fromMillisecondsSinceEpoch(timestamp.millisecondsSinceEpoch)
        : DateTime.now();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                _supportAgentName?[0].toUpperCase() ?? 'S',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20).copyWith(
                  bottomLeft: isUser
                      ? const Radius.circular(20)
                      : const Radius.circular(4),
                  bottomRight: isUser
                      ? const Radius.circular(4)
                      : const Radius.circular(20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message['message'] ?? '',
                    style: TextStyle(
                      color: isUser
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 10,
                      color: (isUser
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurfaceVariant)
                          .withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.secondary,
              child: Text(
                _currentUserName?[0].toUpperCase() ?? 'U',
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
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.3, end: 0, duration: 300.ms);
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: Text(
              _supportAgentName?[0].toUpperCase() ?? 'S',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20).copyWith(
                bottomLeft: const Radius.circular(4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Typing...',
                  style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideY(begin: 0.3, end: 0, duration: 300.ms);
  }

  void _showChatInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chat Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Agent: ${_supportAgentName ?? 'Support Agent'}'),
            Text('Status: ${_isAgentOnline ? 'Online' : 'Offline'}'),
            const SizedBox(height: 16),
            const Text(
              'Our support team is here to help you with any questions or issues you may have. We typically respond within a few minutes during business hours.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
