import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../services/youtube_browse_service.dart';
import '../../services/premium_ai_service.dart';
import '../../services/youtube_player_service.dart';
import '../../widgets/youtube_video_card.dart';

/// YouTube-like browse and search experience
class YouTubeBrowseScreen extends StatefulWidget {
  const YouTubeBrowseScreen({super.key});

  @override
  State<YouTubeBrowseScreen> createState() => _YouTubeBrowseScreenState();
}

class _YouTubeBrowseScreenState extends State<YouTubeBrowseScreen> {
  final _browseService = YouTubeBrowseService();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  List<YouTubeVideo> _videos = [];
  List<String> _searchSuggestions = [];
  VideoCategory _selectedCategory = VideoCategory.all;
  VideoDuration _selectedDuration = VideoDuration.any;
  VideoOrder _selectedOrder = VideoOrder.relevance;
  bool _isLoading = false;
  bool _showSuggestions = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTrendingVideos();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _showSuggestions = false;
        _searchSuggestions = [];
      });
      return;
    }

    // Show suggestions as user types
    _loadSearchSuggestions(query);
  }

  Future<void> _loadSearchSuggestions(String query) async {
    try {
      final suggestions = await _browseService.getSearchSuggestions(query);
      setState(() {
        _searchSuggestions = suggestions;
        _showSuggestions = true;
      });
    } catch (e) {
      // Silently fail for suggestions
      debugPrint('Failed to load suggestions: $e');
    }
  }

  Future<void> _loadTrendingVideos() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final videos = await _browseService.getTrendingVideos(
        category:
            _selectedCategory == VideoCategory.all ? null : _selectedCategory,
        maxResults: 20,
      );
      setState(() {
        _videos = videos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load videos: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _searchVideos(String query) async {
    if (query.trim().isEmpty) {
      _loadTrendingVideos();
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _showSuggestions = false;
    });

    try {
      final videos = await _browseService.searchVideos(
        query,
        category:
            _selectedCategory == VideoCategory.all ? null : _selectedCategory,
        duration: _selectedDuration,
        order: _selectedOrder,
        maxResults: 20,
      );
      setState(() {
        _videos = videos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Search failed: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _openVideoPlayer(YouTubeVideo video) {
    final videoId = YouTubePlayerService.extractVideoId(video.youtubeUrl);
    if (videoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid video URL')),
      );
      return;
    }

    _showYouTubePlayerDialog(
      videoId,
      title: video.title,
      channelTitle: video.channelTitle,
      thumbnailUrl: video.thumbnailUrl,
    );
  }

  void _showYouTubePlayerDialog(
    String videoId, {
    String? title,
    String? channelTitle,
    String? thumbnailUrl,
  }) {
    // Create controller
    final controller = YouTubePlayerService().createController(videoId);

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF1a1a2e).withValues(alpha: 0.95),
                const Color(0xFF16213e).withValues(alpha: 0.95),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Close button
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title ?? 'YouTube Video',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
              ),
              // YouTube Player with full controls
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: YoutubePlayerBuilder(
                    player: YoutubePlayer(
                      controller: controller,
                      showVideoProgressIndicator: true,
                      progressIndicatorColor: const Color(0xFF6366F1),
                      progressColors: const ProgressBarColors(
                        playedColor: Color(0xFF6366F1),
                        handleColor: Color(0xFF8B5CF6),
                        bufferedColor: Colors.white30,
                        backgroundColor: Colors.white10,
                      ),
                      topActions: [
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title ?? 'YouTube Video',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      bottomActions: [
                        const SizedBox(width: 14),
                        CurrentPosition(),
                        const SizedBox(width: 8),
                        ProgressBar(
                          isExpanded: true,
                          colors: const ProgressBarColors(
                            playedColor: Color(0xFF6366F1),
                            handleColor: Color(0xFF8B5CF6),
                            bufferedColor: Colors.white30,
                            backgroundColor: Colors.white10,
                          ),
                        ),
                        RemainingDuration(),
                        const SizedBox(width: 8),
                        PlaybackSpeedButton(),
                        FullScreenButton(),
                      ],
                    ),
                    builder: (context, player) => player,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Video info
              if (channelTitle != null || title != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (title != null)
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (channelTitle != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            channelTitle,
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              // Action buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.of(dialogContext).pop();
                          // Open in external YouTube
                          final url =
                              'https://www.youtube.com/watch?v=$videoId';
                          debugPrint('Opening YouTube URL: $url');
                        },
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open in YouTube'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6366F1),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Close'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    ).then((_) => YouTubePlayerService().dispose());
  }

  @override
  Widget build(BuildContext context) {
    final categories = _browseService.getCategories();

    return Scaffold(
      backgroundColor: const Color(0xFF0f0f23),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1a1a2e),
        elevation: 0,
        title: const Text(
          'Browse Videos',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            color: const Color(0xFF1a1a2e),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search educational videos...',
                    hintStyle: TextStyle(color: Colors.grey[500]),
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              _loadTrendingVideos();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF2a2a3e),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: _searchVideos,
                ),
                // Search suggestions
                if (_showSuggestions && _searchSuggestions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2a2a3e),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _searchSuggestions.length,
                      itemBuilder: (context, index) {
                        final suggestion = _searchSuggestions[index];
                        return ListTile(
                          leading: const Icon(
                            Icons.search,
                            color: Colors.grey,
                            size: 20,
                          ),
                          title: Text(
                            suggestion,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                          onTap: () {
                            _searchController.text = suggestion;
                            _searchVideos(suggestion);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          // Category chips
          Container(
            height: 50,
            color: const Color(0xFF1a1a2e),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${category.emoji} ${category.name}'),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                      if (_searchController.text.isNotEmpty) {
                        _searchVideos(_searchController.text);
                      } else {
                        _loadTrendingVideos();
                      }
                    },
                    backgroundColor: const Color(0xFF2a2a3e),
                    selectedColor: const Color(0xFF6366F1),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey[400],
                      fontSize: 13,
                    ),
                  ),
                );
              },
            ),
          ),
          // Video grid
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF6366F1),
                    ),
                  )
                : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.grey),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                if (_searchController.text.isNotEmpty) {
                                  _searchVideos(_searchController.text);
                                } else {
                                  _loadTrendingVideos();
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6366F1),
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _videos.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.video_library_outlined,
                                  size: 64,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchController.text.isEmpty
                                      ? 'No trending videos'
                                      : 'No videos found',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : GridView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 0.7,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: _videos.length,
                            itemBuilder: (context, index) {
                              final video = _videos[index];
                              return YouTubeVideoCard(
                                video: video,
                                onTap: () => _openVideoPlayer(video),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
