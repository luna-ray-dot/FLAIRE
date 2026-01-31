import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../models/audio_learning.dart';
import '../utils/logger.dart';

/// Audio learning service for podcast integration, audio flashcards, and text-to-speech
class AudioLearningService extends ChangeNotifier {
  factory AudioLearningService() => _instance;
  AudioLearningService._internal();
  static final AudioLearningService _instance =
      AudioLearningService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _isPaused = false;
  String? _currentAudioUrl;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;

  // TTS state management
  String? _currentText;
  double _currentRate = 0.5;
  String _currentLanguage = 'en-US';
  double _currentVolume = 1.0;
  double _currentPitch = 1.0;
  Function(String, int, int)? _currentOnWordBoundary;
  VoidCallback? _currentOnComplete;
  int _currentWordIndex = 0;
  List<String> _currentWords = [];
  List<int> _wordStarts = [];
  List<int> _wordEnds = [];
  Timer? _highlightTimer;
  Timer? _wordSimulationTimer; // Main timer for word simulation coordination
  int _textStartOffset =
      0; // Offset when speaking substring (for speed changes)

  /// Update TTS speed in real-time (restarts from current word)
  /// ARCHITECTURE: Based on Microsoft Azure, Apple, and Web Speech API patterns
  /// Speed changes MUST: 1) Stop speech, 2) Update rate, 3) Restart from position
  Future<void> updateSpeed(double newRate) async {
    if (!_isPlaying || _currentText == null) {
      _currentRate = newRate;
      return;
    }

    Logger.info(
        '🔄 SPEED CHANGE: ${_currentRate}x → ${newRate}x at word $_currentWordIndex/${_currentWords.length}');

    final currentIndex = _currentWordIndex;

    // 1. STOP current speech completely
    await _flutterTts.stop();
    _wordSimulationTimer?.cancel();

    // 2. UPDATE rate configuration
    _currentRate = newRate;
    await _flutterTts.setSpeechRate(newRate);

    // 3. RESTART from current word position
    if (currentIndex < _wordStarts.length) {
      final resumePosition = _wordStarts[currentIndex];
      final remainingText = _currentText!.substring(resumePosition);

      Logger.info('🎬 Restarting from word $currentIndex: "$remainingText"');

      _isPlaying = true;
      _isPaused = false;

      // Speak remaining text - progress handler will fire for each word
      await _flutterTts.speak(remainingText);

      // Adjust word indices for progress handler (since we're speaking substring)
      _textStartOffset = resumePosition;

      Logger.info(
          '✅ Speed changed to ${newRate}x, speaking from position $resumePosition');
    }

    notifyListeners();
  }

  /// Initialize audio learning service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize text-to-speech
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      // Set up TTS completion handler
      _flutterTts.setCompletionHandler(() {
        _isPlaying = false;
        notifyListeners();
      });

      // Initialize audio player
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);

      _isInitialized = true;
      notifyListeners();
      Logger.info('Audio learning service initialized successfully');
    } catch (e) {
      Logger.error('Error initializing audio learning service: $e');
      rethrow;
    }
  }

  /// Convert text to speech with optional progress callback
  /// ARCHITECTURE: Uses native progress handler (WordBoundary events) as primary
  /// Falls back to simulation only if native handler is unavailable
  Future<void> speakText({
    required String text,
    String language = 'en-US',
    double rate = 0.5,
    double volume = 1.0,
    double pitch = 1.0,
    Function(String word, int start, int end)? onWordBoundary,
    VoidCallback? onComplete,
    int? startFromPosition,
  }) async {
    try {
      if (!_isInitialized) {
        await initialize();
      }

      // Store current TTS parameters
      _currentText = text;
      _currentRate = rate;
      _currentLanguage = language;
      _currentVolume = volume;
      _currentPitch = pitch;
      _currentOnWordBoundary = onWordBoundary;
      _currentOnComplete = onComplete;
      _textStartOffset = startFromPosition ?? 0;

      await _flutterTts.setLanguage(language);
      await _flutterTts.setSpeechRate(rate);
      await _flutterTts.setVolume(volume);
      await _flutterTts.setPitch(pitch);

      // Parse text into words if we need word boundary tracking
      if (onWordBoundary != null) {
        _parseTextIntoWords(text);

        // If starting from a specific position, find the word index
        if (startFromPosition != null) {
          _currentWordIndex = _findWordIndexAtPosition(startFromPosition);
        } else {
          _currentWordIndex = 0;
        }

        // PRIMARY: Try native progress handler (WordBoundary events)
        // This is the CORRECT way - real-time events from TTS engine
        bool progressHandlerWorks = false;
        try {
          _flutterTts.setProgressHandler(
              (String word, int start, int end, String speakingText) {
            // Adjust indices if we're speaking a substring (after speed change)
            final adjustedStart = start + _textStartOffset;
            final adjustedEnd = end + _textStartOffset;

            Logger.info(
                '🎤 NATIVE PROGRESS: "$word" at $adjustedStart-$adjustedEnd (offset: $_textStartOffset)');

            _currentWordIndex = _findWordIndexAtPosition(adjustedStart);
            onWordBoundary(word, adjustedStart, adjustedEnd);
          });
          progressHandlerWorks = true;
          Logger.info(
              '✅ Using NATIVE progress handler (real WordBoundary events)');
        } catch (e) {
          Logger.info(
              '⚠️ Native progress handler unavailable, using simulation fallback');
        }

        // FALLBACK: Use simulation only if native handler doesn't work
        if (!progressHandlerWorks) {
          _simulateWordHighlighting(text, rate, onWordBoundary,
              startFromIndex: _currentWordIndex);
        }
      }

      // Set up completion handler
      _flutterTts.setCompletionHandler(() {
        _isPlaying = false;
        _isPaused = false;
        _textStartOffset = 0; // Reset offset
        notifyListeners();
        onComplete?.call();
      });

      _isPlaying = true;
      _isPaused = false;
      notifyListeners();

      // If starting from a position, speak from that point
      final textToSpeak = startFromPosition != null
          ? _getTextFromPosition(startFromPosition)
          : text;

      await _flutterTts.speak(textToSpeak);
    } catch (e) {
      Logger.error('Error speaking text: $e');
      _isPlaying = false;
      _isPaused = false;
      notifyListeners();
    }
  }

  /// Parse text into words and track positions
  void _parseTextIntoWords(String text) {
    _currentWords.clear();
    _wordStarts.clear();
    _wordEnds.clear();

    final words = text.split(RegExp(r'(\s+)'));
    int currentPosition = 0;

    for (final word in words) {
      if (word.trim().isNotEmpty) {
        _currentWords.add(word);
        _wordStarts.add(currentPosition);
        _wordEnds.add(currentPosition + word.length);
      }
      currentPosition += word.length;
    }
  }

  /// Find word index at a given character position
  int _findWordIndexAtPosition(int position) {
    for (int i = 0; i < _wordStarts.length; i++) {
      if (position >= _wordStarts[i] && position < _wordEnds[i]) {
        return i;
      }
    }
    return 0;
  }

  /// Get text starting from a specific character position
  String _getTextFromPosition(int position) {
    if (_currentText == null || position >= _currentText!.length) {
      return _currentText ?? '';
    }
    return _currentText!.substring(position);
  }

  /// Toggle pause/resume
  Future<void> togglePause() async {
    if (_isPaused) {
      await resume();
    } else {
      await pause();
    }
  }

  /// Pause TTS
  Future<void> pause() async {
    if (!_isPlaying || _isPaused) return;

    try {
      await _flutterTts.pause();
      _isPaused = true;
      _highlightTimer?.cancel();
      notifyListeners();
      Logger.info('TTS paused at word $_currentWordIndex');
    } catch (e) {
      Logger.error('Error pausing TTS: $e');
    }
  }

  /// Resume TTS from where it was paused
  Future<void> resume() async {
    if (!_isPaused || _currentText == null) return;

    try {
      _isPaused = false;
      notifyListeners();

      // Resume from current word index
      if (_currentWordIndex < _wordStarts.length) {
        final resumePosition = _wordStarts[_currentWordIndex];
        await speakText(
          text: _currentText!,
          language: _currentLanguage,
          rate: _currentRate,
          volume: _currentVolume,
          pitch: _currentPitch,
          onWordBoundary: _currentOnWordBoundary,
          onComplete: _currentOnComplete,
          startFromPosition: resumePosition,
        );
      }

      Logger.info('TTS resumed from word $_currentWordIndex');
    } catch (e) {
      Logger.error('Error resuming TTS: $e');
    }
  }

  /// Restart TTS from the beginning
  Future<void> restart() async {
    if (_currentText == null) return;

    try {
      await stopSpeech();
      _currentWordIndex = 0;

      await speakText(
        text: _currentText!,
        language: _currentLanguage,
        rate: _currentRate,
        volume: _currentVolume,
        pitch: _currentPitch,
        onWordBoundary: _currentOnWordBoundary,
        onComplete: _currentOnComplete,
      );

      Logger.info('TTS restarted from beginning');
    } catch (e) {
      Logger.error('Error restarting TTS: $e');
    }
  }

  /// Start TTS from a specific character position
  Future<void> startFromPosition(int position) async {
    if (_currentText == null) return;

    try {
      await stopSpeech();

      await speakText(
        text: _currentText!,
        language: _currentLanguage,
        rate: _currentRate,
        volume: _currentVolume,
        pitch: _currentPitch,
        onWordBoundary: _currentOnWordBoundary,
        onComplete: _currentOnComplete,
        startFromPosition: position,
      );

      Logger.info('TTS started from position $position');
    } catch (e) {
      Logger.error('Error starting from position: $e');
    }
  }

  /// Check if TTS is currently playing
  bool get isPlaying => _isPlaying && !_isPaused;

  /// Check if TTS is paused
  bool get isPaused => _isPaused;

  /// Simulate word-by-word highlighting when progress handler is not available
  void _simulateWordHighlighting(
    String text,
    double rate,
    Function(String word, int start, int end) onWordBoundary, {
    int startFromIndex = 0,
  }) {
    Logger.info(
        '🎬 Starting word simulation: ${text.length} chars at ${rate}x from word $startFromIndex');

    // Cancel any existing simulation
    _wordSimulationTimer?.cancel();

    // Split by whitespace but preserve word boundaries properly
    final RegExp wordPattern = RegExp(r'\S+');
    final matches = wordPattern.allMatches(text);
    final words = <String>[];
    final starts = <int>[];
    final ends = <int>[];

    for (final match in matches) {
      words.add(match.group(0)!);
      starts.add(match.start);
      ends.add(match.end);
    }

    // Store words for state management
    _currentWords = words;
    _wordStarts = starts;
    _wordEnds = ends;

    // Calculate delay between words based on speech rate
    // Average: 150 words/min at rate 1.0, adjusted for word length
    final baseWordsPerMinute = 150 * rate;
    final baseDelayMs = (60000 / baseWordsPerMinute);

    Logger.info(
        '⏱️ Base delay: ${baseDelayMs.toStringAsFixed(0)}ms/word at ${rate}x');

    // Use iterative timer instead of multiple Future.delayed for cancellability
    int currentIndex = startFromIndex;

    void scheduleNextWord() {
      if (currentIndex >= words.length) {
        Logger.info('✅ Completed all words');
        return;
      }

      if (!_isPlaying || _isPaused) {
        Logger.info('⏸️ Stopped at word $currentIndex');
        return;
      }

      final word = words[currentIndex];
      final start = starts[currentIndex];
      final end = ends[currentIndex];

      // Calculate delay for this word
      final wordMultiplier = 1.0 + (word.length * 0.05);
      final wordDelay = (baseDelayMs * wordMultiplier).round();

      _wordSimulationTimer = Timer(Duration(milliseconds: wordDelay), () {
        if (_isPlaying && !_isPaused) {
          _currentWordIndex = currentIndex;
          Logger.info(
              '🎯 Word $currentIndex: "$word" at $start-$end (${rate}x)');
          onWordBoundary(word, start, end);

          currentIndex++;
          scheduleNextWord();
        }
      });
    }

    // Trigger first word immediately if starting from beginning
    if (startFromIndex == 0) {
      if (words.isNotEmpty) {
        _currentWordIndex = 0;
        onWordBoundary(words[0], starts[0], ends[0]);
        currentIndex = 1;
      }
    }

    scheduleNextWord();
    Logger.info('📝 Scheduled ${words.length - startFromIndex} words');
  }

  /// Stop speech
  Future<void> stopSpeech() async {
    try {
      _highlightTimer?.cancel();
      _wordSimulationTimer?.cancel();
      await _flutterTts.stop();
      _isPlaying = false;
      _isPaused = false;
      _currentWordIndex = 0;
      notifyListeners();
    } catch (e) {
      Logger.error('Error stopping speech: $e');
    }
  }

  /// Create audio flashcard
  Future<AudioFlashcard> createAudioFlashcard({
    required String question,
    required String answer,
    required String subject,
    String? questionAudioUrl,
    String? answerAudioUrl,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Generate audio if URLs not provided
      questionAudioUrl ??= await _generateAudioFromText(question);
      answerAudioUrl ??= await _generateAudioFromText(answer);

      final audioFlashcard = AudioFlashcard(
        id: 'audio_flashcard_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        question: question,
        answer: answer,
        subject: subject,
        questionAudioUrl: questionAudioUrl,
        answerAudioUrl: answerAudioUrl,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Save to Firestore
      await _firestore
          .collection('audio_flashcards')
          .doc(audioFlashcard.id)
          .set(audioFlashcard.toMap());

      return audioFlashcard;
    } catch (e) {
      Logger.error('Error creating audio flashcard: $e');
      rethrow;
    }
  }

  /// Play audio flashcard
  Future<void> playAudioFlashcard({
    required AudioFlashcard flashcard,
    required bool playQuestion,
    VoidCallback? onComplete,
  }) async {
    try {
      final audioUrl =
          playQuestion ? flashcard.questionAudioUrl : flashcard.answerAudioUrl;
      if (audioUrl == null) {
        // Fallback to TTS
        final text = playQuestion ? flashcard.question : flashcard.answer;
        await speakText(text: text);
        onComplete?.call();
        return;
      }

      await _playAudioFromUrl(audioUrl, onComplete: onComplete);
    } catch (e) {
      Logger.error('Error playing audio flashcard: $e');
      // Fallback to TTS
      final text = playQuestion ? flashcard.question : flashcard.answer;
      await speakText(text: text);
      onComplete?.call();
    }
  }

  /// Create audio note
  Future<AudioNote> createAudioNote({
    required String title,
    required String content,
    required String subject,
    String? audioUrl,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Generate audio if URL not provided
      audioUrl ??= await _generateAudioFromText(content);

      final audioNote = AudioNote(
        id: 'audio_note_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        title: title,
        content: content,
        subject: subject,
        audioUrl: audioUrl,
        duration: 0, // Will be calculated when audio is generated
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Save to Firestore
      await _firestore
          .collection('audio_notes')
          .doc(audioNote.id)
          .set(audioNote.toMap());

      return audioNote;
    } catch (e) {
      Logger.error('Error creating audio note: $e');
      rethrow;
    }
  }

  /// Play audio note
  Future<void> playAudioNote({
    required AudioNote note,
    VoidCallback? onComplete,
  }) async {
    try {
      if (note.audioUrl != null) {
        await _playAudioFromUrl(note.audioUrl!, onComplete: onComplete);
      } else {
        // Fallback to TTS
        await speakText(text: note.content);
        onComplete?.call();
      }
    } catch (e) {
      Logger.error('Error playing audio note: $e');
      // Fallback to TTS
      await speakText(text: note.content);
      onComplete?.call();
    }
  }

  /// Get podcast recommendations
  Future<List<PodcastRecommendation>> getPodcastRecommendations({
    required String subject,
    int limit = 10,
  }) async {
    try {
      // Get recommendations from Firestore
      final snapshot = await _firestore
          .collection('podcast_recommendations')
          .where('subjects', arrayContains: subject)
          .limit(limit)
          .get();

      final recommendations = snapshot.docs
          .map((doc) => PodcastRecommendation.fromFirestore(doc))
          .toList();

      // If no recommendations found, generate some default ones
      if (recommendations.isEmpty) {
        return _getDefaultPodcastRecommendations(subject);
      }

      return recommendations;
    } catch (e) {
      Logger.error('Error getting podcast recommendations: $e');
      return _getDefaultPodcastRecommendations(subject);
    }
  }

  /// Add podcast to favorites
  Future<void> addPodcastToFavorites({
    required String podcastId,
    required String title,
    required String url,
    required String subject,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final favorite = PodcastFavorite(
        id: 'favorite_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        podcastId: podcastId,
        title: title,
        url: url,
        subject: subject,
        addedAt: DateTime.now(),
      );

      await _firestore
          .collection('podcast_favorites')
          .doc(favorite.id)
          .set(favorite.toMap());
    } catch (e) {
      Logger.error('Error adding podcast to favorites: $e');
      rethrow;
    }
  }

  /// Get user's podcast favorites
  Future<List<PodcastFavorite>> getPodcastFavorites() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        return [];
      }

      final snapshot = await _firestore
          .collection('podcast_favorites')
          .where('userId', isEqualTo: userId)
          .orderBy('addedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => PodcastFavorite.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting podcast favorites: $e');
      return [];
    }
  }

  /// Create audio study session
  Future<AudioStudySession> createAudioStudySession({
    required String subject,
    required List<String> contentIds,
    required String sessionType, // 'flashcards', 'notes', 'podcast'
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final session = AudioStudySession(
        id: 'audio_session_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        subject: subject,
        contentIds: contentIds,
        sessionType: sessionType,
        currentIndex: 0,
        isActive: true,
        startTime: DateTime.now(),
        endTime: null,
        totalDuration: 0,
        completedItems: 0,
      );

      await _firestore
          .collection('audio_study_sessions')
          .doc(session.id)
          .set(session.toMap());

      return session;
    } catch (e) {
      Logger.error('Error creating audio study session: $e');
      rethrow;
    }
  }

  /// Play audio study session
  Future<void> playAudioStudySession({
    required AudioStudySession session,
    required Function(int) onProgress,
    required VoidCallback onComplete,
  }) async {
    try {
      for (int i = session.currentIndex; i < session.contentIds.length; i++) {
        final contentId = session.contentIds[i];

        // Update session progress
        await _updateSessionProgress(session.id, i);
        onProgress(i);

        // Play content based on session type
        switch (session.sessionType) {
          case 'flashcards':
            await _playAudioFlashcardById(contentId);
            break;
          case 'notes':
            await _playAudioNoteById(contentId);
            break;
          case 'podcast':
            await _playPodcastById(contentId);
            break;
        }

        // Wait for content to finish playing
        await Future.delayed(const Duration(seconds: 2));
      }

      // Complete session
      await _completeAudioStudySession(session.id);
      onComplete();
    } catch (e) {
      Logger.error('Error playing audio study session: $e');
      rethrow;
    }
  }

  /// Get audio learning analytics
  Future<AudioLearningAnalytics> getAudioLearningAnalytics() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        return AudioLearningAnalytics.empty();
      }

      // Get audio flashcards count
      final flashcardsSnapshot = await _firestore
          .collection('audio_flashcards')
          .where('userId', isEqualTo: userId)
          .get();

      // Get audio notes count
      final notesSnapshot = await _firestore
          .collection('audio_notes')
          .where('userId', isEqualTo: userId)
          .get();

      // Get audio study sessions
      final sessionsSnapshot = await _firestore
          .collection('audio_study_sessions')
          .where('userId', isEqualTo: userId)
          .get();

      // Get podcast favorites count
      final favoritesSnapshot = await _firestore
          .collection('podcast_favorites')
          .where('userId', isEqualTo: userId)
          .get();

      return AudioLearningAnalytics(
        totalAudioFlashcards: flashcardsSnapshot.docs.length,
        totalAudioNotes: notesSnapshot.docs.length,
        totalAudioSessions: sessionsSnapshot.docs.length,
        totalPodcastFavorites: favoritesSnapshot.docs.length,
        totalListeningTime: _calculateTotalListeningTime(sessionsSnapshot.docs),
        averageSessionDuration:
            _calculateAverageSessionDuration(sessionsSnapshot.docs),
        mostListenedSubject: _getMostListenedSubject(sessionsSnapshot.docs),
        lastActivity: _getLastActivity(sessionsSnapshot.docs),
      );
    } catch (e) {
      Logger.error('Error getting audio learning analytics: $e');
      return AudioLearningAnalytics.empty();
    }
  }

  // Private helper methods
  Future<String> _generateAudioFromText(String text) async {
    try {
      // Use the built-in TTS to generate audio
      // Return a special marker URL that indicates TTS should be used
      // The actual TTS will be handled by the speakText method
      return 'tts://internal/${Uri.encodeComponent(text)}';
    } catch (e) {
      Logger.error('Error generating audio from text: $e');
      return '';
    }
  }

  Future<void> _playAudioFromUrl(String url, {VoidCallback? onComplete}) async {
    try {
      _isPlaying = true;
      _currentAudioUrl = url;

      // Check if this is a TTS URL
      if (url.startsWith('tts://internal/')) {
        // Extract text from URL
        final encodedText = url.substring('tts://internal/'.length);
        final text = Uri.decodeComponent(encodedText);

        // Use TTS to speak the text
        await speakText(text: text);

        // Call completion callback when done
        _flutterTts.setCompletionHandler(() {
          _isPlaying = false;
          _currentAudioUrl = null;
          onComplete?.call();
        });
      } else {
        // Play from regular URL
        await _audioPlayer.play(UrlSource(url));

        // Listen for completion
        _audioPlayer.onPlayerComplete.listen((event) {
          _isPlaying = false;
          _currentAudioUrl = null;
          onComplete?.call();
        });
      }
    } catch (e) {
      Logger.error('Error playing audio from URL: $e');
      _isPlaying = false;
      _currentAudioUrl = null;
      onComplete?.call();
    }
  }

  Future<void> _playAudioFlashcardById(String id) async {
    try {
      final doc = await _firestore.collection('audio_flashcards').doc(id).get();
      if (doc.exists) {
        final flashcard = AudioFlashcard.fromFirestore(doc);
        await playAudioFlashcard(flashcard: flashcard, playQuestion: true);
      }
    } catch (e) {
      Logger.error('Error playing audio flashcard by ID: $e');
    }
  }

  Future<void> _playAudioNoteById(String id) async {
    try {
      final doc = await _firestore.collection('audio_notes').doc(id).get();
      if (doc.exists) {
        final note = AudioNote.fromFirestore(doc);
        await playAudioNote(note: note);
      }
    } catch (e) {
      Logger.error('Error playing audio note by ID: $e');
    }
  }

  Future<void> _playPodcastById(String id) async {
    try {
      final doc =
          await _firestore.collection('podcast_favorites').doc(id).get();
      if (doc.exists) {
        final favorite = PodcastFavorite.fromFirestore(doc);
        await _playAudioFromUrl(favorite.url);
      }
    } catch (e) {
      Logger.error('Error playing podcast by ID: $e');
    }
  }

  Future<void> _updateSessionProgress(
      String sessionId, int currentIndex) async {
    try {
      await _firestore
          .collection('audio_study_sessions')
          .doc(sessionId)
          .update({
        'currentIndex': currentIndex,
        'completedItems': currentIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error updating session progress: $e');
    }
  }

  Future<void> _completeAudioStudySession(String sessionId) async {
    try {
      await _firestore
          .collection('audio_study_sessions')
          .doc(sessionId)
          .update({
        'isActive': false,
        'endTime': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error completing audio study session: $e');
    }
  }

  List<PodcastRecommendation> _getDefaultPodcastRecommendations(
      String subject) {
    // Return empty list - podcasts should come from Firestore only
    // UI should handle empty state appropriately
    return [];
  }

  int _calculateTotalListeningTime(List<QueryDocumentSnapshot> sessions) {
    int totalTime = 0;
    for (final doc in sessions) {
      final data = doc.data() as Map<String, dynamic>;
      final int duration = (data['totalDuration'] as num?)?.toInt() ?? 0;
      totalTime += duration;
    }
    return totalTime;
  }

  double _calculateAverageSessionDuration(
      List<QueryDocumentSnapshot> sessions) {
    if (sessions.isEmpty) return 0.0;

    int totalTime = 0;
    for (final doc in sessions) {
      final data = doc.data() as Map<String, dynamic>;
      final int duration = (data['totalDuration'] as num?)?.toInt() ?? 0;
      totalTime += duration;
    }

    return totalTime / sessions.length;
  }

  String _getMostListenedSubject(List<QueryDocumentSnapshot> sessions) {
    final subjectCounts = <String, int>{};

    for (final doc in sessions) {
      final data = doc.data() as Map<String, dynamic>;
      final subject = data['subject'] ?? 'Unknown';
      subjectCounts[subject] = (subjectCounts[subject] ?? 0) + 1;
    }

    if (subjectCounts.isEmpty) return 'None';

    return subjectCounts.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  DateTime _getLastActivity(List<QueryDocumentSnapshot> sessions) {
    if (sessions.isEmpty) return DateTime.now();

    DateTime lastActivity = DateTime.fromMillisecondsSinceEpoch(0);

    for (final doc in sessions) {
      final data = doc.data() as Map<String, dynamic>;
      final updatedAt = (data['updatedAt'] as Timestamp).toDate();
      if (updatedAt.isAfter(lastActivity)) {
        lastActivity = updatedAt;
      }
    }

    return lastActivity;
  }

  /// Get current audio URL
  String? get currentAudioUrl => _currentAudioUrl;

  /// Dispose resources
  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _audioPlayer.dispose();
    _flutterTts.stop();
    super.dispose();
  }
}
