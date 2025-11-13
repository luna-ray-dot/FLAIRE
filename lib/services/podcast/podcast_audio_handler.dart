import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Background audio handler for podcast playback
/// Enables playback even when app is in background, with media controls
class PodcastAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _audioPlayer = AudioPlayer();

  PodcastAudioHandler() {
    // Listen to player state and update playback state
    _audioPlayer.playerStateStream.listen((state) {
      _updatePlaybackState(state);
    });

    // Listen to position and update
    _audioPlayer.positionStream.listen((position) {
      playbackState.add(playbackState.value.copyWith(
        updatePosition: position,
      ));
    });

    // Listen to duration
    _audioPlayer.durationStream.listen((duration) {
      if (duration != null) {
        _updateMediaItem(duration);
      }
    });

    // Handle playback completion
    _audioPlayer.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        stop();
      }
    });
  }

  /// Load and prepare audio for playback
  Future<void> loadAudio(String url, String title, String description) async {
    try {
      // Set media item for notification
      mediaItem.add(MediaItem(
        id: url,
        title: title,
        artist: 'AI Generated Podcast',
        album: 'FLAIRE Podcasts',
        duration: Duration.zero,
        artUri: null, // You can add artwork URI here
      ));

      // Load audio
      await _audioPlayer.setUrl(url);

      // Update state to ready
      playbackState.add(playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          MediaControl.rewind,
          MediaControl.play,
          MediaControl.fastForward,
          MediaControl.skipToNext,
        ],
        processingState: AudioProcessingState.ready,
      ));
    } catch (e) {
      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
      ));
    }
  }

  @override
  Future<void> play() async {
    await _audioPlayer.play();
  }

  @override
  Future<void> pause() async {
    await _audioPlayer.pause();
  }

  @override
  Future<void> stop() async {
    await _audioPlayer.stop();
    await _audioPlayer.seek(Duration.zero);
    playbackState.add(playbackState.value.copyWith(
      playing: false,
      processingState: AudioProcessingState.idle,
    ));
  }

  @override
  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _audioPlayer.setSpeed(speed);
  }

  @override
  Future<void> rewind() async {
    final currentPosition = _audioPlayer.position;
    final newPosition = currentPosition - const Duration(seconds: 10);
    await _audioPlayer.seek(
      newPosition.isNegative ? Duration.zero : newPosition,
    );
  }

  @override
  Future<void> fastForward() async {
    final currentPosition = _audioPlayer.position;
    final duration = _audioPlayer.duration ?? Duration.zero;
    final newPosition = currentPosition + const Duration(seconds: 10);
    await _audioPlayer.seek(
      newPosition > duration ? duration : newPosition,
    );
  }

  void _updatePlaybackState(PlayerState state) {
    final playing = state.playing;
    final processingState = const {
      ProcessingState.idle: AudioProcessingState.idle,
      ProcessingState.loading: AudioProcessingState.loading,
      ProcessingState.buffering: AudioProcessingState.buffering,
      ProcessingState.ready: AudioProcessingState.ready,
      ProcessingState.completed: AudioProcessingState.completed,
    }[state.processingState]!;

    playbackState.add(playbackState.value.copyWith(
      playing: playing,
      controls: playing
          ? [
              MediaControl.skipToPrevious,
              MediaControl.rewind,
              MediaControl.pause,
              MediaControl.fastForward,
              MediaControl.skipToNext,
            ]
          : [
              MediaControl.skipToPrevious,
              MediaControl.rewind,
              MediaControl.play,
              MediaControl.fastForward,
              MediaControl.skipToNext,
            ],
      processingState: processingState,
    ));
  }

  void _updateMediaItem(Duration duration) {
    final currentMediaItem = mediaItem.value;
    if (currentMediaItem != null) {
      mediaItem.add(currentMediaItem.copyWith(duration: duration));
    }
  }

  @override
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'setSpeed') {
      final speed = extras?['speed'] as double? ?? 1.0;
      await setSpeed(speed);
    }
  }
}
