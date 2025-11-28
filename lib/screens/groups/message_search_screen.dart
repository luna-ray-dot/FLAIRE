import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/groups/group_message.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/group_chat_service.dart';
import '../../navigation/app_router.dart';

/// Message Search Screen - WhatsApp Parity Feature
/// Allows users to search through group chat messages with full-text search
/// and jump to specific messages in the chat history.
class MessageSearchScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final Function(String messageId)? onMessageSelected;

  const MessageSearchScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    this.onMessageSelected,
  });

  @override
  State<MessageSearchScreen> createState() => _MessageSearchScreenState();
}

class _MessageSearchScreenState extends State<MessageSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final GroupChatService _chatService = GroupChatService();
  final FocusNode _focusNode = FocusNode();

  List<GroupMessage> _searchResults = [];
  bool _isSearching = false;
  String _lastQuery = '';
  int _totalResults = 0;
  int _currentResultIndex = 0;

  @override
  void initState() {
    super.initState();
    // Auto-focus search field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _totalResults = 0;
        _currentResultIndex = 0;
      });
      return;
    }

    if (query == _lastQuery) return;
    _lastQuery = query;

    setState(() {
      _isSearching = true;
    });

    try {
      final results = await _chatService.searchMessages(
        groupId: widget.groupId,
        query: query,
        limit: 100,
      );

      setState(() {
        _searchResults = results;
        _totalResults = results.length;
        _currentResultIndex = _totalResults > 0 ? 1 : 0;
        _isSearching = false;
      });
    } catch (e) {
      setState(() {
        _isSearching = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToPreviousResult() {
    if (_currentResultIndex > 1) {
      setState(() {
        _currentResultIndex--;
      });
    }
  }

  void _navigateToNextResult() {
    if (_currentResultIndex < _totalResults) {
      setState(() {
        _currentResultIndex++;
      });
    }
  }

  void _jumpToMessage(GroupMessage message) {
    if (widget.onMessageSelected != null) {
      widget.onMessageSelected!(message.id);
    }
    Navigator.pop(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.currentGradient.colors.first.withValues(alpha: 0.3),
                    theme.currentGradient.colors.last.withValues(alpha: 0.2),
                  ],
                ),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search Messages',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              widget.groupName,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.currentGradient.colors,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Search Input
              _buildSearchInput(theme),

              // Results count and navigation
              if (_searchResults.isNotEmpty) _buildResultsNavigation(theme),

              // Search Results
              Expanded(
                child: _buildSearchResults(theme),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchInput(GradientThemeProvider theme) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    focusNode: _focusNode,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search messages...',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                      border: InputBorder.none,
                    ),
                    onChanged: (value) {
                      // Debounce search
                      Future.delayed(const Duration(milliseconds: 300), () {
                        if (_searchController.text == value) {
                          _performSearch(value);
                        }
                      });
                    },
                    onSubmitted: _performSearch,
                  ),
                ),
                if (_isSearching)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else if (_searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear, color: Colors.white),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchResults = [];
                        _totalResults = 0;
                        _lastQuery = '';
                      });
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultsNavigation(GradientThemeProvider theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_upward,
              color: _currentResultIndex > 1
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.3),
            ),
            onPressed:
                _currentResultIndex > 1 ? _navigateToPreviousResult : null,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$_currentResultIndex of $_totalResults',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.arrow_downward,
              color: _currentResultIndex < _totalResults
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.3),
            ),
            onPressed: _currentResultIndex < _totalResults
                ? _navigateToNextResult
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(GradientThemeProvider theme) {
    if (_searchController.text.isEmpty) {
      return _buildEmptyState(
        icon: Icons.search,
        title: 'Search Messages',
        subtitle: 'Type a keyword to search through chat history',
      );
    }

    if (_isSearching) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_searchResults.isEmpty) {
      return _buildEmptyState(
        icon: Icons.search_off,
        title: 'No Results',
        subtitle: 'No messages found matching "${_searchController.text}"',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final message = _searchResults[index];
        final isSelected = index == _currentResultIndex - 1;

        return _buildSearchResultItem(message, isSelected, theme);
      },
    );
  }

  Widget _buildSearchResultItem(
      GroupMessage message, bool isSelected, GradientThemeProvider theme) {
    final query = _searchController.text.toLowerCase();
    final content = message.content;

    return GestureDetector(
      onTap: () => _jumpToMessage(message),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.currentGradient.colors.first.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.4)
                      : Colors.white.withValues(alpha: 0.1),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sender name and timestamp
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            AppRouter.userProfileRoute,
                            arguments: {'userId': message.senderId},
                          );
                        },
                        child: Text(
                          message.senderName.isNotEmpty
                              ? message.senderName
                              : 'Unknown',
                          style: TextStyle(
                            color: theme.currentGradient.colors.first,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        _formatTimestamp(message.timestamp),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Message content with highlighted query
                  RichText(
                    text: _buildHighlightedText(content, query),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  // Jump to message indicator
                  Row(
                    children: [
                      Icon(
                        Icons.keyboard_arrow_right,
                        size: 16,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                      Text(
                        'Tap to jump to message',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  TextSpan _buildHighlightedText(String content, String query) {
    if (query.isEmpty) {
      return TextSpan(
        text: content,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      );
    }

    final List<TextSpan> spans = [];
    final String lowerContent = content.toLowerCase();
    final String lowerQuery = query.toLowerCase();
    int start = 0;

    while (true) {
      final int index = lowerContent.indexOf(lowerQuery, start);
      if (index == -1) {
        spans.add(TextSpan(
          text: content.substring(start),
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ));
        break;
      }

      // Add text before match
      if (index > start) {
        spans.add(TextSpan(
          text: content.substring(start, index),
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ));
      }

      // Add highlighted match
      spans.add(TextSpan(
        text: content.substring(index, index + query.length),
        style: const TextStyle(
          color: Colors.yellow,
          fontSize: 14,
          fontWeight: FontWeight.bold,
          backgroundColor: Colors.yellow,
        ),
      ));

      start = index + query.length;
    }

    return TextSpan(children: spans);
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays == 0) {
      return DateFormat('HH:mm').format(timestamp);
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return DateFormat('EEEE').format(timestamp);
    } else {
      return DateFormat('dd/MM/yy').format(timestamp);
    }
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
