import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/gif_model.dart';
import '../utils/logger.dart';

/// Service for interacting with Giphy API
/// Provides GIF search, trending, and metadata retrieval
class GiphyService {
  /// Giphy API key from environment
  static String get apiKey {
    return const String.fromEnvironment('GIPHY_API_KEY').isNotEmpty
        ? const String.fromEnvironment('GIPHY_API_KEY')
        : dotenv.env['GIPHY_API_KEY'] ?? '';
  }

  /// Giphy API base URL
  static const String baseUrl = 'https://api.giphy.com/v1/gifs';

  /// Default limit for results
  static const int defaultLimit = 25;

  /// Search GIFs by query
  ///
  /// [query] - Search term (e.g., "funny cats")
  /// [limit] - Maximum number of results (default: 25)
  /// [offset] - Pagination offset (default: 0)
  /// [rating] - Content rating filter (g, pg, pg-13, r)
  ///
  /// Returns list of GifModel objects
  Future<List<GifModel>> searchGifs({
    required String query,
    int limit = defaultLimit,
    int offset = 0,
    String rating = 'pg-13',
  }) async {
    try {
      if (apiKey.isEmpty) {
        Logger.error('Giphy API key not configured');
        throw Exception('Giphy API key not configured');
      }

      if (query.trim().isEmpty) {
        Logger.warning('Empty search query');
        return [];
      }

      final uri = Uri.parse('$baseUrl/search').replace(
        queryParameters: {
          'api_key': apiKey,
          'q': query.trim(),
          'limit': limit.toString(),
          'offset': offset.toString(),
          'rating': rating,
          'lang': 'en',
        },
      );

      Logger.info('Searching GIFs: "$query" (limit: $limit, offset: $offset)');

      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Giphy search request timed out');
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final data = json['data'] as List<dynamic>? ?? [];

        final gifs = data
            .map((item) => GifModel.fromGiphyJson(item as Map<String, dynamic>))
            .toList();

        Logger.info('Found ${gifs.length} GIFs for "$query"');
        return gifs;
      } else if (response.statusCode == 401) {
        Logger.error('Invalid Giphy API key');
        throw Exception('Invalid Giphy API key');
      } else if (response.statusCode == 429) {
        Logger.error('Giphy API rate limit exceeded');
        throw Exception('Too many requests. Please try again later.');
      } else {
        Logger.error('Giphy search failed: ${response.statusCode}');
        throw Exception('Failed to search GIFs: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error searching GIFs: $e');
      rethrow;
    }
  }

  /// Get trending GIFs
  ///
  /// [limit] - Maximum number of results (default: 25)
  /// [offset] - Pagination offset (default: 0)
  /// [rating] - Content rating filter (g, pg, pg-13, r)
  ///
  /// Returns list of currently trending GifModel objects
  Future<List<GifModel>> getTrendingGifs({
    int limit = defaultLimit,
    int offset = 0,
    String rating = 'pg-13',
  }) async {
    try {
      if (apiKey.isEmpty) {
        Logger.error('Giphy API key not configured');
        throw Exception('Giphy API key not configured');
      }

      final uri = Uri.parse('$baseUrl/trending').replace(
        queryParameters: {
          'api_key': apiKey,
          'limit': limit.toString(),
          'offset': offset.toString(),
          'rating': rating,
        },
      );

      Logger.info('Fetching trending GIFs (limit: $limit, offset: $offset)');

      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Giphy trending request timed out');
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final data = json['data'] as List<dynamic>? ?? [];

        final gifs = data
            .map((item) => GifModel.fromGiphyJson(item as Map<String, dynamic>))
            .toList();

        Logger.info('Found ${gifs.length} trending GIFs');
        return gifs;
      } else if (response.statusCode == 401) {
        Logger.error('Invalid Giphy API key');
        throw Exception('Invalid Giphy API key');
      } else if (response.statusCode == 429) {
        Logger.error('Giphy API rate limit exceeded');
        throw Exception('Too many requests. Please try again later.');
      } else {
        Logger.error('Giphy trending failed: ${response.statusCode}');
        throw Exception('Failed to get trending GIFs: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error fetching trending GIFs: $e');
      rethrow;
    }
  }

  /// Get specific GIF by ID
  ///
  /// [id] - Giphy GIF ID
  ///
  /// Returns GifModel or null if not found
  Future<GifModel?> getGifById(String id) async {
    try {
      if (apiKey.isEmpty) {
        Logger.error('Giphy API key not configured');
        throw Exception('Giphy API key not configured');
      }

      if (id.trim().isEmpty) {
        Logger.warning('Empty GIF ID');
        return null;
      }

      final uri = Uri.parse('$baseUrl/$id').replace(
        queryParameters: {
          'api_key': apiKey,
        },
      );

      Logger.info('Fetching GIF by ID: $id');

      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Giphy get request timed out');
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final data = json['data'] as Map<String, dynamic>?;

        if (data != null) {
          final gif = GifModel.fromGiphyJson(data);
          Logger.info('Found GIF: ${gif.title}');
          return gif;
        }
        return null;
      } else if (response.statusCode == 404) {
        Logger.warning('GIF not found: $id');
        return null;
      } else if (response.statusCode == 401) {
        Logger.error('Invalid Giphy API key');
        throw Exception('Invalid Giphy API key');
      } else {
        Logger.error('Giphy get failed: ${response.statusCode}');
        throw Exception('Failed to get GIF: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error fetching GIF by ID: $e');
      rethrow;
    }
  }

  /// Get random GIF (optionally filtered by tag)
  ///
  /// [tag] - Optional tag to filter random GIF
  /// [rating] - Content rating filter (g, pg, pg-13, r)
  ///
  /// Returns random GifModel or null
  Future<GifModel?> getRandomGif({
    String? tag,
    String rating = 'pg-13',
  }) async {
    try {
      if (apiKey.isEmpty) {
        Logger.error('Giphy API key not configured');
        throw Exception('Giphy API key not configured');
      }

      final queryParams = {
        'api_key': apiKey,
        'rating': rating,
      };

      if (tag != null && tag.trim().isNotEmpty) {
        queryParams['tag'] = tag.trim();
      }

      final uri = Uri.parse('$baseUrl/random').replace(
        queryParameters: queryParams,
      );

      Logger.info('Fetching random GIF${tag != null ? ' (tag: $tag)' : ''}');

      final response = await http.get(uri).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Giphy random request timed out');
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final data = json['data'] as Map<String, dynamic>?;

        if (data != null) {
          final gif = GifModel.fromGiphyJson(data);
          Logger.info('Found random GIF: ${gif.title}');
          return gif;
        }
        return null;
      } else if (response.statusCode == 401) {
        Logger.error('Invalid Giphy API key');
        throw Exception('Invalid Giphy API key');
      } else {
        Logger.error('Giphy random failed: ${response.statusCode}');
        throw Exception('Failed to get random GIF: ${response.statusCode}');
      }
    } catch (e) {
      Logger.error('Error fetching random GIF: $e');
      rethrow;
    }
  }

  /// Check if Giphy API is configured and working
  ///
  /// Returns true if API key is valid and service is accessible
  Future<bool> isConfigured() async {
    try {
      if (apiKey.isEmpty) {
        return false;
      }

      // Test with a simple trending request (limit 1)
      final gifs = await getTrendingGifs(limit: 1);
      return gifs.isNotEmpty;
    } catch (e) {
      Logger.error('Giphy configuration check failed: $e');
      return false;
    }
  }

  /// Get suggested search terms
  List<String> getSuggestedSearches() {
    return [
      'funny',
      'happy',
      'excited',
      'laugh',
      'celebration',
      'dance',
      'surprised',
      'love',
      'thumbs up',
      'facepalm',
      'mind blown',
      'agree',
      'confused',
      'thinking',
      'cool',
    ];
  }
}
