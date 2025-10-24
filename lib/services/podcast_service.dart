import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/podcast_model.dart';

/// Audio Learning Service
/// Manages podcast recommendations and audio learning features
class AudioLearningService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();

  List<PodcastRecommendation> _podcasts = [];
  List<PodcastRecommendation> _favoritePodcasts = [];
  bool _isLoading = false;
  String? _error;

  // Audio playback state
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  String? _currentPodcastId;

  // TTS state
  bool _isSpeaking = false;
  List<PodcastRecommendation> get podcasts => _podcasts;
  List<PodcastRecommendation> get favoritePodcasts => _favoritePodcasts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isPlaying => _isPlaying;
  bool get isSpeaking => _isSpeaking;
  Duration get currentPosition => _currentPosition;
  Duration get totalDuration => _totalDuration;
  String? get currentPodcastId => _currentPodcastId;

  /// Initialize the service
  Future<void> initialize() async {
    // Initialize audio player listeners
    _audioPlayer.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      notifyListeners();
    });

    _audioPlayer.onPositionChanged.listen((position) {
      _currentPosition = position;
      notifyListeners();
    });

    _audioPlayer.onDurationChanged.listen((duration) {
      _totalDuration = duration;
      notifyListeners();
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      _isPlaying = false;
      _currentPosition = Duration.zero;
      notifyListeners();
    });

    // Initialize TTS settings
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.5); // Normal speed
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setStartHandler(() {
      _isSpeaking = true;
      notifyListeners();
    });

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      notifyListeners();
    });

    _flutterTts.setErrorHandler((msg) {
      _isSpeaking = false;
      if (kDebugMode) {
        print('TTS Error: $msg');
      }
      notifyListeners();
    });

    if (kDebugMode) {
      print('AudioLearningService initialized');
    }
  }

  /// Get podcast recommendations (alias for fetchPodcasts)
  Future<List<PodcastRecommendation>> getPodcastRecommendations({
    String? subject,
    String? difficulty,
  }) async {
    await fetchPodcasts(subject: subject, difficulty: difficulty);
    return _podcasts;
  }

  /// Fetch podcast recommendations
  Future<void> fetchPodcasts({String? subject, String? difficulty}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      Query query = _firestore.collection('podcast_recommendations');

      if (subject != null && subject.isNotEmpty) {
        query = query.where('subjects', arrayContains: subject);
      }

      if (difficulty != null && difficulty.isNotEmpty) {
        query = query.where('difficulty', isEqualTo: difficulty);
      }

      final snapshot = await query.limit(20).get();

      _podcasts = snapshot.docs
          .map((doc) => PodcastRecommendation.fromMap({
                ...doc.data() as Map<String, dynamic>,
                'id': doc.id,
              }))
          .toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to fetch podcasts: $e';
      _isLoading = false;
      notifyListeners();
      if (kDebugMode) {
        print('Error fetching podcasts: $e');
      }
    }
  }

  /// Fetch favorite podcasts for a user
  Future<void> fetchFavoritePodcasts(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorite_podcasts')
          .limit(20)
          .get();

      _favoritePodcasts = snapshot.docs
          .map((doc) => PodcastRecommendation.fromMap({
                ...doc.data(),
                'id': doc.id,
              }))
          .toList();

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching favorite podcasts: $e');
      }
    }
  }

  /// Add podcast to favorites (detailed version)
  Future<void> addPodcastToFavorites({
    required String podcastId,
    required String title,
    String? url,
    String? subject,
  }) async {
    try {
      // Create a minimal podcast object for favorites
      final podcastData = {
        'id': podcastId,
        'title': title,
        'url': url,
        'subject': subject,
        'addedAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('favorite_podcasts')
          .doc(podcastId)
          .set(podcastData);

      if (kDebugMode) {
        print('Added podcast to favorites: $title');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error adding to favorites: $e');
      }
      rethrow;
    }
  }

  /// Add podcast to favorites
  Future<void> addToFavorites(
      String userId, PodcastRecommendation podcast) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorite_podcasts')
          .doc(podcast.id)
          .set(podcast.toMap());

      // Update local state
      if (!_favoritePodcasts.any((p) => p.id == podcast.id)) {
        _favoritePodcasts.add(podcast.copyWith(isFavorite: true));
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error adding to favorites: $e');
      }
      rethrow;
    }
  }

  /// Remove podcast from favorites
  Future<void> removeFromFavorites(String userId, String podcastId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('favorite_podcasts')
          .doc(podcastId)
          .delete();

      // Update local state
      _favoritePodcasts.removeWhere((p) => p.id == podcastId);
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error removing from favorites: $e');
      }
      rethrow;
    }
  }

  /// Check if podcast is favorited
  bool isFavorite(String podcastId) {
    return _favoritePodcasts.any((p) => p.id == podcastId);
  }

  /// Play podcast with full audio playback functionality
  Future<void> playPodcast(PodcastRecommendation podcast) async {
    try {
      if (podcast.audioUrl == null || podcast.audioUrl!.isEmpty) {
        throw Exception('No audio URL available for this podcast');
      }

      // Stop current playback if any
      await _audioPlayer.stop();

      // Play the podcast
      await _audioPlayer.play(UrlSource(podcast.audioUrl!));
      _currentPodcastId = podcast.id;
      _isPlaying = true;
      notifyListeners();

      if (kDebugMode) {
        print('Playing podcast: ${podcast.title}');
        print('Audio URL: ${podcast.audioUrl}');
      }
    } catch (e) {
      _error = 'Failed to play podcast: $e';
      _isPlaying = false;
      notifyListeners();
      if (kDebugMode) {
        print('Error playing podcast: $e');
      }
      rethrow;
    }
  }

  /// Pause current podcast
  Future<void> pausePodcast() async {
    try {
      await _audioPlayer.pause();
      _isPlaying = false;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error pausing podcast: $e');
      }
    }
  }

  /// Resume current podcast
  Future<void> resumePodcast() async {
    try {
      await _audioPlayer.resume();
      _isPlaying = true;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error resuming podcast: $e');
      }
    }
  }

  /// Stop current podcast
  Future<void> stopPodcast() async {
    try {
      await _audioPlayer.stop();
      _isPlaying = false;
      _currentPosition = Duration.zero;
      _currentPodcastId = null;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping podcast: $e');
      }
    }
  }

  /// Seek to position in current podcast
  Future<void> seekTo(Duration position) async {
    try {
      await _audioPlayer.seek(position);
      _currentPosition = position;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error seeking: $e');
      }
    }
  }

  /// Set playback speed
  Future<void> setPlaybackSpeed(double speed) async {
    try {
      await _audioPlayer.setPlaybackRate(speed);
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error setting playback speed: $e');
      }
    }
  }

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    try {
      await _audioPlayer.setVolume(volume);
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error setting volume: $e');
      }
    }
  }

  /// Track podcast listening progress
  Future<void> trackProgress(
    String userId,
    String podcastId,
    Duration progress,
  ) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('podcast_progress')
          .doc(podcastId)
          .set({
        'podcastId': podcastId,
        'progress': progress.inSeconds,
        'lastPlayed': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) {
        print('Error tracking progress: $e');
      }
    }
  }

  /// Get podcast listening progress
  Future<Duration?> getProgress(String userId, String podcastId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('podcast_progress')
          .doc(podcastId)
          .get();

      if (doc.exists) {
        final data = doc.data();
        if (data != null && data['progress'] != null) {
          return Duration(seconds: data['progress']);
        }
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting progress: $e');
      }
      return null;
    }
  }

  /// Search podcasts
  List<PodcastRecommendation> searchPodcasts(String query) {
    if (query.isEmpty) return _podcasts;

    final lowerQuery = query.toLowerCase();
    return _podcasts.where((podcast) {
      return podcast.title.toLowerCase().contains(lowerQuery) ||
          (podcast.author?.toLowerCase().contains(lowerQuery) ?? false) ||
          podcast.description.toLowerCase().contains(lowerQuery) ||
          podcast.subjects.any((s) => s.toLowerCase().contains(lowerQuery));
    }).toList();
  }

  /// Filter podcasts by subject
  List<PodcastRecommendation> filterBySubject(String subject) {
    if (subject.isEmpty) return _podcasts;
    return _podcasts
        .where((p) =>
            p.subjects.any((s) => s.toLowerCase() == subject.toLowerCase()))
        .toList();
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Refresh podcasts
  Future<void> refresh({String? subject, String? difficulty}) async {
    await fetchPodcasts(subject: subject, difficulty: difficulty);
  }

  /// Speak text using text-to-speech with full TTS functionality
  Future<void> speakText({required String text}) async {
    try {
      if (text.isEmpty) {
        throw Exception('No text provided for TTS');
      }

      // Stop any current speech
      await _flutterTts.stop();

      // Speak the text
      _isSpeaking = true;
      notifyListeners();

      await _flutterTts.speak(text);

      if (kDebugMode) {
        print('Speaking: $text');
      }
    } catch (e) {
      _isSpeaking = false;
      notifyListeners();
      if (kDebugMode) {
        print('Error speaking text: $e');
      }
      rethrow;
    }
  }

  /// Stop text-to-speech
  Future<void> stopSpeaking() async {
    try {
      await _flutterTts.stop();
      _isSpeaking = false;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping TTS: $e');
      }
    }
  }

  /// Set TTS language
  Future<void> setTtsLanguage(String language) async {
    try {
      await _flutterTts.setLanguage(language);
      if (kDebugMode) {
        print('TTS language set to: $language');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error setting TTS language: $e');
      }
    }
  }

  /// Set TTS speech rate (0.0 - 1.0)
  Future<void> setTtsSpeechRate(double rate) async {
    try {
      await _flutterTts.setSpeechRate(rate);
      if (kDebugMode) {
        print('TTS speech rate set to: $rate');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error setting TTS speech rate: $e');
      }
    }
  }

  /// Set TTS pitch (0.5 - 2.0)
  Future<void> setTtsPitch(double pitch) async {
    try {
      await _flutterTts.setPitch(pitch);
      if (kDebugMode) {
        print('TTS pitch set to: $pitch');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error setting TTS pitch: $e');
      }
    }
  }

  /// Set TTS volume (0.0 - 1.0)
  Future<void> setTtsVolume(double volume) async {
    try {
      await _flutterTts.setVolume(volume);
      if (kDebugMode) {
        print('TTS volume set to: $volume');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error setting TTS volume: $e');
      }
    }
  }

  /// Get available TTS languages
  Future<List<dynamic>> getTtsLanguages() async {
    try {
      return await _flutterTts.getLanguages;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting TTS languages: $e');
      }
      return [];
    }
  }

  /// Dispose resources
  @override
  void dispose() {
    _audioPlayer.dispose();
    _flutterTts.stop();
    super.dispose();
  }
}
