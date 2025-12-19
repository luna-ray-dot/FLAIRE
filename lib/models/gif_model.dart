/// GIF model representing a Giphy GIF
/// Contains all metadata needed for display and sharing
class GifModel {
  /// Unique Giphy ID
  final String id;

  /// GIF title/caption
  final String title;

  /// Preview URL (low-res, smaller file size)
  final String previewUrl;

  /// Original URL (high-res, full quality)
  final String originalUrl;

  /// Still image URL (static preview)
  final String stillUrl;

  /// Width in pixels
  final int width;

  /// Height in pixels
  final int height;

  /// File size in bytes
  final int size;

  /// Giphy username who uploaded
  final String? username;

  /// Rating (g, pg, pg-13, r)
  final String? rating;

  /// Trending rank (if applicable)
  final int? trendingRank;

  GifModel({
    required this.id,
    required this.title,
    required this.previewUrl,
    required this.originalUrl,
    required this.stillUrl,
    required this.width,
    required this.height,
    required this.size,
    this.username,
    this.rating,
    this.trendingRank,
  });

  /// Create GifModel from Giphy API JSON response
  factory GifModel.fromGiphyJson(Map<String, dynamic> json) {
    final images = json['images'] as Map<String, dynamic>? ?? {};

    // Get different image formats
    final original = images['original'] as Map<String, dynamic>? ?? {};
    final preview = images['preview_gif'] as Map<String, dynamic>? ?? {};
    final still = images['original_still'] as Map<String, dynamic>? ?? {};
    final fixed = images['fixed_height'] as Map<String, dynamic>? ?? {};

    // Parse dimensions and size
    final width = int.tryParse(original['width']?.toString() ?? '0') ??
        int.tryParse(fixed['width']?.toString() ?? '0') ??
        300;
    final height = int.tryParse(original['height']?.toString() ?? '0') ??
        int.tryParse(fixed['height']?.toString() ?? '0') ??
        300;
    final size = int.tryParse(original['size']?.toString() ?? '0') ?? 0;

    // Get user info
    final user = json['user'] as Map<String, dynamic>?;
    final username = user?['username'] as String?;

    return GifModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'GIF',
      previewUrl: preview['url'] as String? ??
          fixed['url'] as String? ??
          original['url'] as String? ??
          '',
      originalUrl: original['url'] as String? ?? '',
      stillUrl: still['url'] as String? ?? original['url'] as String? ?? '',
      width: width,
      height: height,
      size: size,
      username: username,
      rating: json['rating'] as String?,
      trendingRank: json['trending_datetime'] != null ? 0 : null,
    );
  }

  /// Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'previewUrl': previewUrl,
      'originalUrl': originalUrl,
      'stillUrl': stillUrl,
      'width': width,
      'height': height,
      'size': size,
      if (username != null) 'username': username,
      if (rating != null) 'rating': rating,
      if (trendingRank != null) 'trendingRank': trendingRank,
    };
  }

  /// Create from stored JSON
  factory GifModel.fromJson(Map<String, dynamic> json) {
    return GifModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'GIF',
      previewUrl: json['previewUrl'] as String? ?? '',
      originalUrl: json['originalUrl'] as String? ?? '',
      stillUrl: json['stillUrl'] as String? ?? '',
      width: json['width'] as int? ?? 300,
      height: json['height'] as int? ?? 300,
      size: json['size'] as int? ?? 0,
      username: json['username'] as String?,
      rating: json['rating'] as String?,
      trendingRank: json['trendingRank'] as int?,
    );
  }

  /// Format file size for display
  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    }
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Get aspect ratio for layout
  double get aspectRatio => width > 0 ? width / height : 1.0;

  /// Check if GIF is safe for work
  bool get isSafe => rating == 'g' || rating == 'pg';

  @override
  String toString() {
    return 'GifModel(id: $id, title: $title, size: $formattedSize, '
        'dimensions: ${width}x$height)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GifModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
