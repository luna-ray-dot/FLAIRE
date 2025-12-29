import 'dart:convert';
import 'package:dio/dio.dart';
import '../config/ai_config.dart';
import '../utils/logger.dart';
import 'premium_ai_service.dart';

/// 🎬 YouTube Browse Service
/// Full YouTube-style search and browse experience in-app
class YouTubeBrowseService {
  static final YouTubeBrowseService _instance =
      YouTubeBrowseService._internal();
  factory YouTubeBrowseService() => _instance;

  late final Dio _dio;

  YouTubeBrowseService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: 'https://www.googleapis.com/youtube/v3',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));
  }

  // ==================== SEARCH ====================

  /// Search videos with filters
  Future<List<YouTubeVideo>> searchVideos(
    String query, {
    VideoCategory? category,
    VideoDuration? duration,
    VideoOrder? order,
    int maxResults = 20,
  }) async {
    try {
      Logger.info('🔍 Searching YouTube: $query (category: $category)');

      final params = {
        'part': 'snippet',
        'q': _buildSearchQuery(query, category),
        'type': 'video',
        'maxResults': maxResults.toString(),
        'order': order?.value ?? 'relevance',
        'key': AIConfig.youtubeAPIKey,
        'videoEmbeddable': 'true', // Only embeddable videos
        'videoSyndicated': 'true',
      };

      // Add duration filter
      if (duration != null) {
        params['videoDuration'] = duration.value;
      }

      // Add category filter
      if (category != null && category.id != null) {
        params['videoCategoryId'] = category.id!;
      }

      final response = await _dio.get('/search', queryParameters: params);

      if (response.statusCode == 200) {
        final items = response.data['items'] as List;
        final videos = items
            .map((item) => YouTubeVideo.fromJson(item))
            .where((video) => video.id.isNotEmpty)
            .toList();

        Logger.info('✅ Found ${videos.length} videos');
        return videos;
      }

      return [];
    } catch (e) {
      Logger.error('❌ YouTube search failed: $e');
      return [];
    }
  }

  /// Build search query with category keywords
  String _buildSearchQuery(String query, VideoCategory? category) {
    if (category == null || category == VideoCategory.all) {
      return '$query educational tutorial';
    }
    return '$query ${category.keywords} educational';
  }

  // ==================== TRENDING ====================

  /// Get trending educational videos
  Future<List<YouTubeVideo>> getTrendingVideos({
    VideoCategory? category,
    int maxResults = 20,
  }) async {
    try {
      Logger.info('🔥 Fetching trending videos (category: $category)');

      // Use popular educational channels and topics
      final query = category != null && category != VideoCategory.all
          ? '${category.keywords} tutorial'
          : 'educational tutorial';

      return await searchVideos(
        query,
        category: category,
        order: VideoOrder.viewCount,
        maxResults: maxResults,
      );
    } catch (e) {
      Logger.error('❌ Failed to fetch trending: $e');
      return [];
    }
  }

  // ==================== RELATED VIDEOS ====================

  /// Get related videos for a specific video
  Future<List<YouTubeVideo>> getRelatedVideos(
    String videoId, {
    int maxResults = 10,
  }) async {
    try {
      Logger.info('🔗 Fetching related videos for: $videoId');

      final params = {
        'part': 'snippet',
        'relatedToVideoId': videoId,
        'type': 'video',
        'maxResults': maxResults.toString(),
        'key': AIConfig.youtubeAPIKey,
      };

      final response = await _dio.get('/search', queryParameters: params);

      if (response.statusCode == 200) {
        final items = response.data['items'] as List;
        final videos = items
            .map((item) => YouTubeVideo.fromJson(item))
            .where((video) => video.id.isNotEmpty)
            .toList();

        Logger.info('✅ Found ${videos.length} related videos');
        return videos;
      }

      return [];
    } catch (e) {
      Logger.error('❌ Failed to fetch related videos: $e');
      return [];
    }
  }

  // ==================== SEARCH SUGGESTIONS ====================

  /// Get search suggestions as user types
  Future<List<String>> getSearchSuggestions(String query) async {
    try {
      if (query.length < 2) return [];

      Logger.info('💡 Fetching search suggestions for: $query');

      // Use YouTube's autocomplete API
      final response = await Dio().get(
        'https://suggestqueries.google.com/complete/search',
        queryParameters: {
          'client': 'youtube',
          'ds': 'yt',
          'q': query,
        },
      );

      if (response.statusCode == 200) {
        // Response format: ["query", [["suggestion1", ...], ...]]
        final data = response.data;
        if (data is String) {
          final parsed = jsonDecode(data);
          if (parsed is List && parsed.length > 1) {
            final suggestions = parsed[1] as List;
            return suggestions.map((s) => s[0] as String).take(5).toList();
          }
        }
      }

      return [];
    } catch (e) {
      Logger.error('❌ Failed to fetch suggestions: $e');
      return [];
    }
  }

  // ==================== POPULAR SEARCHES ====================

  /// Get popular educational search terms
  List<String> getPopularSearches() {
    return [
      'Physics explained',
      'Math tutorial',
      'Chemistry basics',
      'Programming for beginners',
      'History documentary',
      'Biology lesson',
      'Calculus tutorial',
      'Python programming',
      'World War 2',
      'Algebra explained',
    ];
  }

  // ==================== CATEGORIES ====================

  /// Get all video categories
  List<VideoCategory> getCategories() {
    return [
      VideoCategory.all,
      VideoCategory.science,
      VideoCategory.mathematics,
      VideoCategory.programming,
      VideoCategory.history,
      VideoCategory.language,
      VideoCategory.arts,
      VideoCategory.business,
      VideoCategory.health,
    ];
  }

  // ==================== VIDEO DETAILS ====================

  /// Get detailed video information
  Future<VideoDetails?> getVideoDetails(String videoId) async {
    try {
      Logger.info('📊 Fetching video details for: $videoId');

      final params = {
        'part': 'snippet,contentDetails,statistics',
        'id': videoId,
        'key': AIConfig.youtubeAPIKey,
      };

      final response = await _dio.get('/videos', queryParameters: params);

      if (response.statusCode == 200) {
        final items = response.data['items'] as List;
        if (items.isNotEmpty) {
          return VideoDetails.fromJson(items[0]);
        }
      }

      return null;
    } catch (e) {
      Logger.error('❌ Failed to fetch video details: $e');
      return null;
    }
  }
}

// ==================== DATA MODELS ====================

/// Video category enum
class VideoCategory {
  final String name;
  final String emoji;
  final String keywords;
  final String? id; // YouTube category ID

  const VideoCategory._({
    required this.name,
    required this.emoji,
    required this.keywords,
    this.id,
  });

  static const all = VideoCategory._(
    name: 'All',
    emoji: '📚',
    keywords: '',
  );

  static const science = VideoCategory._(
    name: 'Science',
    emoji: '🔬',
    keywords: 'science physics chemistry biology',
    id: '28', // Science & Technology category
  );

  static const mathematics = VideoCategory._(
    name: 'Math',
    emoji: '📐',
    keywords: 'mathematics math algebra calculus geometry',
    id: '27', // Education category
  );

  static const programming = VideoCategory._(
    name: 'Code',
    emoji: '💻',
    keywords: 'programming coding software development',
    id: '28',
  );

  static const history = VideoCategory._(
    name: 'History',
    emoji: '🏛️',
    keywords: 'history historical documentary',
    id: '27',
  );

  static const language = VideoCategory._(
    name: 'Language',
    emoji: '🗣️',
    keywords: 'language learning english spanish',
    id: '27',
  );

  static const arts = VideoCategory._(
    name: 'Arts',
    emoji: '🎨',
    keywords: 'art music drawing painting design',
    id: '10', // Music category
  );

  static const business = VideoCategory._(
    name: 'Business',
    emoji: '💼',
    keywords: 'business economics finance marketing',
    id: '27',
  );

  static const health = VideoCategory._(
    name: 'Health',
    emoji: '💪',
    keywords: 'health fitness wellness nutrition',
    id: '26', // Howto & Style category
  );
}

/// Video duration filter
enum VideoDuration {
  any('any'),
  short('short'), // < 4 minutes
  medium('medium'), // 4-20 minutes
  long('long'); // > 20 minutes

  final String value;
  const VideoDuration(this.value);
}

/// Video ordering
enum VideoOrder {
  relevance('relevance'),
  date('date'),
  viewCount('viewCount'),
  rating('rating');

  final String value;
  const VideoOrder(this.value);
}

/// Detailed video information
class VideoDetails {
  final String id;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String channelTitle;
  final String channelId;
  final DateTime publishedAt;
  final String duration;
  final int viewCount;
  final int likeCount;
  final int commentCount;

  VideoDetails({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.channelTitle,
    required this.channelId,
    required this.publishedAt,
    required this.duration,
    required this.viewCount,
    required this.likeCount,
    required this.commentCount,
  });

  factory VideoDetails.fromJson(Map<String, dynamic> json) {
    return VideoDetails(
      id: json['id'] as String,
      title: json['snippet']['title'] as String,
      description: json['snippet']['description'] as String,
      thumbnailUrl: json['snippet']['thumbnails']['high']['url'] as String,
      channelTitle: json['snippet']['channelTitle'] as String,
      channelId: json['snippet']['channelId'] as String,
      publishedAt: DateTime.parse(json['snippet']['publishedAt'] as String),
      duration: json['contentDetails']['duration'] as String,
      viewCount:
          int.tryParse(json['statistics']['viewCount'] as String? ?? '0') ?? 0,
      likeCount:
          int.tryParse(json['statistics']['likeCount'] as String? ?? '0') ?? 0,
      commentCount:
          int.tryParse(json['statistics']['commentCount'] as String? ?? '0') ??
              0,
    );
  }

  /// Format duration from ISO 8601 (PT1H2M10S) to readable format (1:02:10)
  String get formattedDuration {
    final regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
    final match = regex.firstMatch(duration);

    if (match == null) return '0:00';

    final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '0') ?? 0;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Format view count (1234567 → 1.2M)
  String get formattedViewCount {
    if (viewCount >= 1000000) {
      return '${(viewCount / 1000000).toStringAsFixed(1)}M';
    } else if (viewCount >= 1000) {
      return '${(viewCount / 1000).toStringAsFixed(1)}K';
    }
    return viewCount.toString();
  }
}
