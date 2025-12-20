import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../services/social_service_firestore.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../navigation/app_router.dart';
import '../../widgets/social/online_status_widgets.dart';
import '../../utils/input_validator.dart';

/// Activity Feed Screen with infinite scroll pagination
class ActivityFeedScreen extends StatefulWidget {
  const ActivityFeedScreen({super.key});

  @override
  State<ActivityFeedScreen> createState() => _ActivityFeedScreenState();
}

class _ActivityFeedScreenState extends State<ActivityFeedScreen> {
  final SocialServiceFirestore _socialService = SocialServiceFirestore();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _posts = [];
  bool _isLoading = false;
  bool _hasMore = true;
  bool _isInitialLoad = true;

  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _loadInitialPosts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      // Load more when 80% scrolled
      _loadMorePosts();
    }
  }

  Future<void> _loadInitialPosts() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _isInitialLoad = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      final posts = await _socialService.getActivityFeed(
        authProvider.user!.id,
        limit: _pageSize,
      );

      if (mounted) {
        setState(() {
          _posts.clear();
          _posts.addAll(posts);
          _hasMore = posts.length >= _pageSize;
          _isLoading = false;
          _isInitialLoad = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isInitialLoad = false;
        });
        _showError('Failed to load activity feed: $e');
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoading || !_hasMore) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Note: To implement proper pagination, we need to get the last document
      // For now, we'll skip loading more (implementation needs Firestore doc reference)

      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasMore = false; // Disable for now
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Failed to load more posts: $e');
      }
    }
  }

  Future<void> _refresh() async {
    await _loadInitialPosts();
  }

  Future<void> _likePost(
      String postId, int currentLikes, List<String> likedBy) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    final userId = authProvider.user!.id;
    final hasLiked = likedBy.contains(userId);

    try {
      await _socialService.likePost(postId, userId);

      // Update UI optimistically
      setState(() {
        final postIndex = _posts.indexWhere((p) => p['id'] == postId);
        if (postIndex != -1) {
          final post = _posts[postIndex];
          final updatedLikedBy = List<String>.from(post['likedBy'] as List);

          if (hasLiked) {
            updatedLikedBy.remove(userId);
            post['likes'] = (post['likes'] as int) - 1;
          } else {
            updatedLikedBy.add(userId);
            post['likes'] = (post['likes'] as int) + 1;
          }

          post['likedBy'] = updatedLikedBy;
        }
      });
    } catch (e) {
      _showError('Failed to like post: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Activity Feed'),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Create Post',
            onPressed: _showCreatePostDialog,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _isInitialLoad
            ? const Center(child: CircularProgressIndicator())
            : _posts.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _posts.length + (_isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _posts.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final post = _posts[index];
                      return _buildPostCard(post);
                    },
                  ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.feed_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Activity Yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add friends or create your first post!',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreatePostDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Post'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.id ?? '';

    final postUserId = post['userId'] as String;
    final username = post['username'] as String;
    final avatarUrl = post['avatarUrl'] as String?;
    final content = post['content'] as String;
    final imageUrl = post['imageUrl'] as String?;
    final likes = post['likes'] as int;
    final likedBy = List<String>.from(post['likedBy'] as List);
    final hasLiked = likedBy.contains(currentUserId);
    final createdAt = DateTime.parse(post['createdAt'] as String);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                UserAvatarWithStatus(
                  userId: postUserId,
                  photoUrl: avatarUrl,
                  displayName: username,
                  radius: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        _formatTime(createdAt),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Content
            Text(
              content,
              style: const TextStyle(fontSize: 14),
            ),

            // Image
            if (imageUrl != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 200,
                    color: Colors.grey[300],
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) => const Icon(Icons.error),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Actions
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    hasLiked ? Icons.favorite : Icons.favorite_border,
                    color: hasLiked ? Colors.red : null,
                  ),
                  onPressed: () =>
                      _likePost(post['id'] as String, likes, likedBy),
                ),
                Text('$likes'),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    AppRouter.pushNamed(
                      context,
                      '/profile/$postUserId',
                    );
                  },
                  icon: const Icon(Icons.person_outline, size: 18),
                  label: const Text('View Profile'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${time.day}/${time.month}/${time.year}';
    }
  }

  void _showCreatePostDialog() {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Post'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          maxLength: 500,
          decoration: const InputDecoration(
            hintText: 'What\'s on your mind?',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) {
                _showError('Post cannot be empty');
                return;
              }

              final content = controller.text.trim();

              // ✅ Sanitize post content for XSS protection
              final sanitizedContent =
                  InputValidator.sanitizeText(content, maxLength: 500);

              // Validate sanitized content
              if (sanitizedContent.isEmpty) {
                _showError('Post contains invalid content');
                return;
              }

              // Check for XSS patterns
              if (InputValidator.containsXss(content)) {
                _showError('Post contains potentially dangerous content');
                return;
              }

              try {
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                if (authProvider.user == null) return;

                await _socialService.postUpdate(
                  userId: authProvider.user!.id,
                  content: sanitizedContent, // ✅ Using sanitized content
                );

                if (mounted) {
                  Navigator.pop(context);
                  _refresh();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Post created!'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              } catch (e) {
                _showError('Failed to create post: $e');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }
}
