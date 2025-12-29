import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../utils/logger.dart';

/// 🎬 In-App YouTube Player Service
/// Handles YouTube video playback without leaving the app
class YouTubePlayerService {
  static final YouTubePlayerService _instance =
      YouTubePlayerService._internal();
  factory YouTubePlayerService() => _instance;
  YouTubePlayerService._internal();

  YoutubePlayerController? _controller;

  /// Create controller for video
  YoutubePlayerController createController(String videoId,
      {bool autoPlay = true}) {
    // Dispose previous controller
    _controller?.dispose();

    _controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: YoutubePlayerFlags(
        autoPlay: autoPlay,
        mute: false,
        enableCaption: true,
        controlsVisibleAtStart: true,
        hideControls: false,
        disableDragSeek: false,
        loop: false,
        forceHD: false,
        isLive: false,
      ),
    );

    Logger.info('🎬 YouTube player controller created for video: $videoId');
    return _controller!;
  }

  /// Dispose controller
  void dispose() {
    _controller?.dispose();
    _controller = null;
  }

  /// Extract video ID from URL
  static String? extractVideoId(String url) {
    return YoutubePlayer.convertUrlToId(url);
  }

  /// Get thumbnail URL
  static String getThumbnailUrl(String videoId, {String quality = 'medium'}) {
    // Qualities: default, medium, high, standard, maxres
    return 'https://img.youtube.com/vi/$videoId/$quality.jpg';
  }
}
