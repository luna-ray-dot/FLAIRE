import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
import '../../providers/ai_tutor_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/chat_conversation.dart';
import '../../utils/logger.dart';
import '../../utils/theme_helper.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';

class AITutorHistoryScreen extends StatefulWidget {
  const AITutorHistoryScreen({super.key});

  @override
  State<AITutorHistoryScreen> createState() => _AITutorHistoryScreenState();
}

class _AITutorHistoryScreenState extends State<AITutorHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all';
  final List<String> _filterOptions = [
    'all',
    'recent',
    'favorites',
    'archived'
  ];
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) {
        setState(() {
          _searchQuery = _searchController.text;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _isInitialized = true;
      // Load history after build is complete
      Future.microtask(() {
        if (mounted) {
          context.read<AITutorProvider>().loadChatHistory();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Chat History',
          style: ResponsiveTypography.headline2(context),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _exportAllChats,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search chats...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                          },
                        )
                      : null,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
            ),

            // Filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filterOptions.length,
                  itemBuilder: (context, index) {
                    final filter = _filterOptions[index];
                    final isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(filter.capitalize()),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedFilter = selected ? filter : 'all';
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Chat history list
            Expanded(
              child: Consumer<AITutorProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final allConversations = provider.conversations;
                  final conversations = _filterConversations(allConversations);

                  if (conversations.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _searchQuery.isNotEmpty
                                ? Icons.search_off
                                : Icons.chat_bubble_outline,
                            size: 64,
                            color: context.textSecondary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No chats found'
                                : 'No chat history',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'Try a different search term'
                                : 'Start a conversation to see your chat history',
                            style: TextStyle(
                              fontSize: 14,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: conversations.length,
                    itemBuilder: (context, index) {
                      final conversation = conversations[index];
                      return _buildConversationCard(conversation);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversationCard(ChatConversation conversation) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Icon(
            Icons.chat,
            color: context.onPrimaryColor,
          ),
        ),
        title: Text(
          conversation.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (conversation.lastMessage.isNotEmpty) ...[
              Text(
                conversation.lastMessage,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 4),
            ],
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 12,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.5),
                ),
                const SizedBox(width: 4),
                Text(
                  _formatDate(conversation.lastMessageTime),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.message,
                  size: 12,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.5),
                ),
                const SizedBox(width: 4),
                Text(
                  '${conversation.messageCount} messages',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'open',
              child: Text('Open'),
            ),
            const PopupMenuItem(
              value: 'rename',
              child: Text('Rename'),
            ),
            const PopupMenuItem(
              value: 'export',
              child: Text('Export'),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete'),
            ),
          ],
          onSelected: (value) {
            switch (value) {
              case 'open':
                _openConversation(conversation);
                break;
              case 'rename':
                _renameConversation(conversation);
                break;
              case 'export':
                _exportConversation(conversation);
                break;
              case 'delete':
                _deleteConversation(conversation);
                break;
            }
          },
        ),
        onTap: () => _openConversation(conversation),
      ),
    );
  }

  void _openConversation(ChatConversation conversation) {
    // Navigate to chat screen with this conversation
    // This would be handled by the parent widget or navigation
  }

  void _renameConversation(ChatConversation conversation) {
    showDialog(
      context: context,
      builder: (context) {
        final controller = TextEditingController(text: conversation.title);
        return AlertDialog(
          title: const Text('Rename Chat'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Enter new title',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                context.read<AITutorProvider>().renameConversation(
                      conversation.id,
                      controller.text.trim(),
                    );
                Navigator.pop(context);
              },
              child: const Text('Rename'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportConversation(ChatConversation conversation) async {
    try {
      // Prepare export data
      final exportData = {
        'conversationId': conversation.id,
        'title': conversation.title,
        'createdAt': conversation.createdAt.toIso8601String(),
        'updatedAt': conversation.updatedAt.toIso8601String(),
        'messageCount': conversation.messages.length,
        'messages': conversation.messages
            .map((message) => {
                  'id': message.id,
                  'content': message.content,
                  'type': message.type.toString(),
                  'timestamp': message.timestamp.toIso8601String(),
                  'isFromUser': message.isFromUser,
                })
            .toList(),
      };

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${directory.path}/Downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = 'chat_export_${conversation.id}_$timestamp.json';
      final file = File('${downloadsDir.path}/$filename');

      await file.writeAsString(jsonEncode(exportData));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chat exported to: $filename'),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () {
                // Could open file manager
              },
            ),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error exporting conversation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting conversation: ${e.toString()}'),
          ),
        );
      }
    }
  }

  void _deleteConversation(ChatConversation conversation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Chat'),
        content: const Text(
            'Are you sure you want to delete this chat? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context
                  .read<AITutorProvider>()
                  .deleteConversation(conversation.id);
              Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()} weeks ago';
    } else {
      return '${(difference.inDays / 30).floor()} months ago';
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Conversations'),
        content: SegmentedButton<String>(
          segments: [
            for (final filter in _filterOptions)
              ButtonSegment(value: filter, label: Text(filter.capitalize())),
          ],
          selected: {_selectedFilter},
          onSelectionChanged: (selection) {
            setState(() {
              _selectedFilter = selection.first;
            });
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportAllChats() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Get all conversations from Firestore
      final conversationsQuery = await FirebaseFirestore.instance
          .collection('ai_tutor_conversations')
          .where('userId', isEqualTo: authProvider.user!.id)
          .orderBy('updatedAt', descending: true)
          .get();

      if (conversationsQuery.docs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No conversations to export'),
            ),
          );
        }
        return;
      }

      // Prepare export data
      final exportData = {
        'exportDate': DateTime.now().toIso8601String(),
        'userId': authProvider.user!.id,
        'totalConversations': conversationsQuery.docs.length,
        'conversations': conversationsQuery.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'title': data['title'] ?? 'Untitled Conversation',
            'createdAt': data['createdAt']?.toDate().toIso8601String(),
            'updatedAt': data['updatedAt']?.toDate().toIso8601String(),
            'messageCount': (data['messages'] as List?)?.length ?? 0,
            'messages': data['messages'] ?? [],
          };
        }).toList(),
      };

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final downloadsDir = Directory('${directory.path}/Downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = 'ai_tutor_history_export_$timestamp.json';
      final file = File('${downloadsDir.path}/$filename');

      await file.writeAsString(jsonEncode(exportData));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chat history exported to: $filename'),
            action: SnackBarAction(
              label: 'Open',
              onPressed: () {
                // Could open file manager
              },
            ),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error exporting chat history: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting chat history: ${e.toString()}'),
          ),
        );
      }
    }
  }

  List<ChatConversation> _filterConversations(
      List<ChatConversation> conversations) {
    List<ChatConversation> filtered = conversations;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((conversation) {
        return conversation.title
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()) ||
            conversation.messages.any((message) => message.content
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()));
      }).toList();
    }

    // Apply category filter
    switch (_selectedFilter) {
      case 'recent':
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        filtered = filtered
            .where((conversation) => conversation.updatedAt.isAfter(weekAgo))
            .toList();
        break;
      case 'favorites':
        // This would require adding a favorite field to the model
        filtered = filtered.where((conversation) => false).toList();
        break;
      case 'archived':
        // This would require adding an archived field to the model
        filtered = filtered.where((conversation) => false).toList();
        break;
      case 'all':
      default:
        // No additional filtering
        break;
    }

    return filtered;
  }
}

extension StringExtension on String {
  String capitalize() {
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
