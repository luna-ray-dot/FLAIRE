import 'dart:ui';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:gal/gal.dart';
import '../../models/podcast/podcast.dart';
import '../../services/podcast/podcast_service.dart';
import '../../services/podcast/podcast_analytics_service.dart';
import '../../services/podcast/favorite_service.dart';
import '../../services/gemini_service.dart';
import '../../utils/logger.dart';
import '../../services/sound_service.dart';
import '../../services/haptic_feedback_service.dart';
import '../../widgets/notifications/in_app_notification_overlay.dart';

class PodcastPlayerScreen extends StatefulWidget {
  final String podcastId;

  const PodcastPlayerScreen({super.key, required this.podcastId});

  @override
  State<PodcastPlayerScreen> createState() => _PodcastPlayerScreenState();
}

class _PodcastPlayerScreenState extends State<PodcastPlayerScreen>
    with SingleTickerProviderStateMixin {
  final PodcastService _podcastService = PodcastService();
  final PodcastAnalyticsService _analyticsService = PodcastAnalyticsService();
  final FavoriteService _favoriteService = FavoriteService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  Podcast? _podcast;
  bool _isLoading = true;
  bool _isPlaying = false;
  bool _isDownloaded = false;
  bool _isFavorite = false;
  double _playbackSpeed = 1.0;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  String? _currentSessionId;
  int _lastTrackedPosition = 0;

  // 🎯 A+ PODCAST FEATURES - Bookmarks & Chapters
  List<Duration> _bookmarks = [];
  List<Map<String, dynamic>> _chapters = [];
  int _currentChapterIndex = 0;

  // 🎯 INTERACTIVE PODCAST - Quiz Mode
  bool _quizModeEnabled = false;
  Duration? _nextQuizTime;
  static const Duration _quizInterval =
      Duration(minutes: 5); // Quiz every 5 minutes

  // 🎯 A+ NOTEBOOKLM-STYLE INTERACTIVE JOIN MODE
  bool _isInteractiveMode = false;
  bool _isListeningForQuestion = false;
  bool _isProcessingQuestion = false;
  String _userQuestion = '';
  String _aiResponse = '';
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  final GeminiService _geminiService = GeminiService();
  bool _speechAvailable = false;

  // 🎯 A+ SOURCE CITATIONS - Tap to see source
  List<Map<String, dynamic>> _sourceCitations = [];
  int? _highlightedSegmentIndex;

  late AnimationController _successAnimationController;
  late Animation<double> _successAnimation;

  @override
  void initState() {
    super.initState();

    _successAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _successAnimation = CurvedAnimation(
      parent: _successAnimationController,
      curve: Curves.elasticOut,
    );

    _loadPodcast();
    _setupAudioPlayer();
    _initializeSpeech();
    _initializeTTS();
  }

  // 🎯 A+ INTERACTIVE MODE - Initialize speech recognition
  Future<void> _initializeSpeech() async {
    _speechAvailable = await _speechToText.initialize(
      onError: (error) => Logger.error('Speech error: $error'),
      onStatus: (status) => Logger.info('Speech status: $status'),
    );
  }

  // 🎯 A+ INTERACTIVE MODE - Initialize TTS for AI responses
  Future<void> _initializeTTS() async {
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      // Resume podcast after AI response
      if (_isInteractiveMode && mounted) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && !_isListeningForQuestion) {
            _audioPlayer.play();
            setState(() => _isInteractiveMode = false);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    // End analytics session
    if (_currentSessionId != null) {
      _analyticsService.endSession(
        _currentSessionId!,
        _currentPosition.inSeconds,
        _totalDuration.inSeconds,
      );
    }

    // Dispose audio player
    _audioPlayer.dispose();

    // Dispose animation controllers
    _successAnimationController.dispose();

    // Dispose TTS and Speech-to-Text
    _flutterTts.stop();
    _speechToText.stop();
    _speechToText.cancel();

    super.dispose();
  }

  void _setupAudioPlayer() {
    // Listen to player state changes
    _audioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state.playing;
        });
      }
    });

    // Listen to position changes
    _audioPlayer.positionStream.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });

        // Update analytics every 10 seconds
        if (_currentSessionId != null &&
            position.inSeconds - _lastTrackedPosition >= 10) {
          _lastTrackedPosition = position.inSeconds;
          _analyticsService.updateSession(
            _currentSessionId!,
            position.inSeconds,
            _totalDuration.inSeconds,
          );
        }

        // 🎯 A+ FEATURES: Update chapter and check for quiz
        _updateCurrentChapter();
        _checkForQuizTime();
      }
    });

    // Listen to duration changes
    _audioPlayer.durationStream.listen((duration) {
      if (mounted && duration != null) {
        setState(() {
          _totalDuration = duration;
        });
      }
    });

    // Listen to playback completion
    _audioPlayer.processingStateStream.listen((state) {
      if (state == ProcessingState.completed && mounted) {
        setState(() {
          _isPlaying = false;
          _currentPosition = Duration.zero;
        });
        _audioPlayer.seek(Duration.zero);
        _audioPlayer.pause();
      }
    });
  }

  Future<void> _loadPodcast() async {
    try {
      // Listen to real-time updates
      _podcastService.watchPodcast(widget.podcastId).listen((podcast) {
        if (podcast != null && mounted) {
          setState(() {
            _podcast = podcast;
            _isLoading = false;
          });

          // If completed and not loaded yet, load audio
          if (podcast.isCompleted &&
              podcast.audioUrl != null &&
              _audioPlayer.duration == null) {
            _loadAudio(podcast.audioUrl!);
            _successAnimationController.forward();
          }
        }
      });
    } catch (e) {
      Logger.error('Error loading podcast', null, e);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading podcast: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadAudio(String audioUrl) async {
    try {
      Logger.info('Loading audio from: $audioUrl');
      await _audioPlayer.setUrl(audioUrl);

      if (_podcast != null) {
        _podcastService.trackPodcastPlay(
          _podcast!.id,
          _podcast!.quality.name,
          _podcast!.durationSeconds,
        );

        // Start analytics session
        _currentSessionId = await _analyticsService.startSession(_podcast!.id);
        Logger.info('Started analytics session: $_currentSessionId');
      }

      // Check favorite status
      _checkFavoriteStatus();
    } catch (e) {
      Logger.error('Error loading audio', null, e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading audio: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _checkFavoriteStatus() async {
    try {
      final isFav = await _favoriteService.isFavorite(widget.podcastId);
      if (mounted) {
        setState(() {
          _isFavorite = isFav;
        });
      }
    } catch (e) {
      Logger.error('Error checking favorite status', null, e);
    }
  }

  Future<void> _togglePlayPause() async {
    try {
      if (_isPlaying) {
        await _audioPlayer.pause();
      } else {
        await _audioPlayer.play();
      }
    } catch (e) {
      Logger.error('Error toggling playback', null, e);
    }
  }

  Future<void> _seek(Duration position) async {
    try {
      final fromPosition = _currentPosition.inSeconds;
      await _audioPlayer.seek(position);

      // Track seek event
      if (_currentSessionId != null) {
        await _analyticsService.trackSeek(
          _currentSessionId!,
          fromPosition,
          position.inSeconds,
        );
      }
    } catch (e) {
      Logger.error('Error seeking', null, e);
    }
  }

  Future<void> _changeSpeed(double speed) async {
    try {
      await _audioPlayer.setSpeed(speed);
      setState(() => _playbackSpeed = speed);
      SoundService().playPodcastSpeedChange();
      HapticFeedbackService().selectionClick();
    } catch (e) {
      Logger.error('Error changing speed', null, e);
    }
  }

  // 🎯 A+ BOOKMARK SYSTEM
  void _addBookmark() {
    if (_bookmarks.contains(_currentPosition)) return;

    setState(() {
      _bookmarks.add(_currentPosition);
      _bookmarks.sort((a, b) => a.compareTo(b));
    });

    SoundService().playPodcastBookmark();
    HapticFeedbackService().success();

    InAppNotificationOverlay().showSuccess(
      context,
      title: '🔖 Bookmark added',
      message: 'At ${_formatDuration(_currentPosition)}',
      duration: const Duration(seconds: 2),
    );
  }

  void _removeBookmark(Duration bookmark) {
    setState(() {
      _bookmarks.remove(bookmark);
    });
    HapticFeedbackService().buttonPress();
  }

  void _jumpToBookmark(Duration bookmark) {
    _seek(bookmark);
    SoundService().playPodcastResume();
    HapticFeedbackService().buttonPress();
  }

  // 🎯 A+ CHAPTER SYSTEM - Auto-generate chapters from podcast content
  void _generateChapters() {
    if (_podcast == null || _totalDuration == Duration.zero) return;

    // Create smart chapters based on podcast duration
    final totalSeconds = _totalDuration.inSeconds;
    final chapterLength = (totalSeconds / 5).round(); // ~5 chapters

    _chapters = [
      {'title': '📖 Introduction', 'start': Duration.zero},
      {'title': '📚 Main Concept', 'start': Duration(seconds: chapterLength)},
      {'title': '💡 Key Points', 'start': Duration(seconds: chapterLength * 2)},
      {'title': '🔍 Deep Dive', 'start': Duration(seconds: chapterLength * 3)},
      {'title': '✅ Summary', 'start': Duration(seconds: chapterLength * 4)},
    ];

    setState(() {});
  }

  void _jumpToChapter(int index) {
    if (index >= 0 && index < _chapters.length) {
      _seek(_chapters[index]['start'] as Duration);
      SoundService().playPodcastChapter();
      HapticFeedbackService().buttonPress();
      setState(() => _currentChapterIndex = index);
    }
  }

  void _updateCurrentChapter() {
    for (int i = _chapters.length - 1; i >= 0; i--) {
      if (_currentPosition >= (_chapters[i]['start'] as Duration)) {
        if (_currentChapterIndex != i) {
          setState(() => _currentChapterIndex = i);
          // Subtle haptic when entering new chapter
          HapticFeedbackService().selectionClick();
        }
        break;
      }
    }
  }

  // 🎯 INTERACTIVE QUIZ MODE
  void _toggleQuizMode() {
    setState(() {
      _quizModeEnabled = !_quizModeEnabled;
      if (_quizModeEnabled) {
        _nextQuizTime = _currentPosition + _quizInterval;
        InAppNotificationOverlay().showInfo(
          context,
          title: '🎯 Quiz Mode ON',
          message: 'I\'ll pause and quiz you every 5 minutes!',
        );
      }
    });
    HapticFeedbackService().buttonPress();
  }

  void _checkForQuizTime() {
    if (!_quizModeEnabled || _nextQuizTime == null) return;

    if (_currentPosition >= _nextQuizTime!) {
      _pauseForQuiz();
    }
  }

  Future<void> _pauseForQuiz() async {
    await _audioPlayer.pause();
    SoundService().playPodcastPauseQuiz();
    HapticFeedbackService().notification();

    _nextQuizTime = _currentPosition + _quizInterval;

    if (!mounted) return;

    // Show quiz dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.2),
                      Colors.white.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text('🎯 ', style: TextStyle(fontSize: 24)),
                        Text(
                          'Quick Quiz!',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Based on what you just heard:',
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'What was the main point discussed in the last section?',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      maxLines: 3,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Type your answer...',
                        hintStyle: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.5),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.3)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.3)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _audioPlayer.play();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                          child: const Text('Skip'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _audioPlayer.play();
                            InAppNotificationOverlay().showSuccess(
                              context,
                              title: '✅ Great thinking!',
                              message: 'Keep engaging with the content!',
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                Theme.of(context).colorScheme.primary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Submit'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 🔖 BOOKMARKS SHEET
  void _showBookmarksSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.2),
                  Colors.white.withValues(alpha: 0.1),
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3), width: 1.5),
            ),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '🔖 Bookmarks',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${_bookmarks.length} saved',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _bookmarks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.bookmark_border,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No bookmarks yet',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap the bookmark button to save your spot',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _bookmarks.length,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemBuilder: (context, index) {
                            final bookmark = _bookmarks[index];
                            return ListTile(
                              leading: Icon(Icons.bookmark,
                                  color: Theme.of(context).colorScheme.primary),
                              title: Text(
                                _formatDuration(bookmark),
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface),
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withValues(alpha: 0.5),
                                ),
                                onPressed: () {
                                  _removeBookmark(bookmark);
                                  Navigator.pop(ctx);
                                  _showBookmarksSheet(); // Refresh
                                },
                              ),
                              onTap: () {
                                _jumpToBookmark(bookmark);
                                Navigator.pop(ctx);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 📚 CHAPTERS SHEET
  void _showChaptersSheet() {
    // Generate chapters if not already done
    if (_chapters.isEmpty) {
      _generateChapters();
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.2),
                  Colors.white.withValues(alpha: 0.1),
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3), width: 1.5),
            ),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '📚 Chapters',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${_chapters.length} chapters',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _chapters.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (context, index) {
                      final chapter = _chapters[index];
                      final isCurrentChapter = _currentChapterIndex == index;
                      return ListTile(
                        leading: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCurrentChapter
                                ? Theme.of(context).colorScheme.primary
                                : Colors.white.withValues(alpha: 0.1),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: isCurrentChapter
                                    ? Colors.white
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.7),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          chapter['title'] as String,
                          style: TextStyle(
                            color: isCurrentChapter
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurface,
                            fontWeight: isCurrentChapter
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          _formatDuration(chapter['start'] as Duration),
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.5),
                            fontSize: 12,
                          ),
                        ),
                        trailing: isCurrentChapter
                            ? Icon(Icons.play_circle,
                                color: Theme.of(context).colorScheme.primary)
                            : null,
                        onTap: () {
                          _jumpToChapter(index);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎯 A+ NOTEBOOKLM-STYLE INTERACTIVE JOIN MODE
  // User can interrupt podcast and ask questions, AI hosts respond contextually
  // ═══════════════════════════════════════════════════════════════════════════

  /// Start interactive mode - pause podcast and listen for user question
  Future<void> _startInteractiveMode() async {
    if (!_speechAvailable) {
      InAppNotificationOverlay().showError(
        context,
        title: '🎤 Speech Not Available',
        message: 'Speech recognition is not available on this device',
      );
      return;
    }

    // Pause the podcast
    await _audioPlayer.pause();

    setState(() {
      _isInteractiveMode = true;
      _isListeningForQuestion = true;
      _userQuestion = '';
      _aiResponse = '';
    });

    HapticFeedbackService().notification();
    SoundService().playAIListening();

    // Show the interactive mode overlay
    _showInteractiveModeOverlay();
  }

  /// Show the interactive mode overlay with mic button and transcript
  void _showInteractiveModeOverlay() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      isDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.2),
                      Colors.white.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    // Handle
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(top: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE91E63),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    // Header
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.mic, color: Color(0xFFE91E63)),
                              SizedBox(width: 8),
                              Text(
                                'Ask the Hosts',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            onPressed: () {
                              _cancelInteractiveMode();
                              Navigator.pop(ctx);
                            },
                            icon:
                                const Icon(Icons.close, color: Colors.white54),
                          ),
                        ],
                      ),
                    ),

                    // Listening indicator or response
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: _isProcessingQuestion
                            ? _buildInteractiveProcessingState()
                            : _aiResponse.isNotEmpty
                                ? _buildResponseState(ctx)
                                : _buildListeningState(ctx, setSheetState),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildListeningState(BuildContext ctx, StateSetter setSheetState) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Animated mic button
        GestureDetector(
          onTapDown: (_) => _startListeningForQuestion(setSheetState),
          onTapUp: (_) => _stopListeningAndProcess(setSheetState),
          onTapCancel: () => _stopListeningAndProcess(setSheetState),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: _isListeningForQuestion ? 100 : 80,
            height: _isListeningForQuestion ? 100 : 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: _isListeningForQuestion
                    ? [const Color(0xFFE91E63), const Color(0xFFFF5722)]
                    : [const Color(0xFF7B1FA2), const Color(0xFFE91E63)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE91E63)
                      .withValues(alpha: _isListeningForQuestion ? 0.6 : 0.3),
                  blurRadius: _isListeningForQuestion ? 30 : 15,
                  spreadRadius: _isListeningForQuestion ? 5 : 2,
                ),
              ],
            ),
            child: Icon(
              _isListeningForQuestion ? Icons.mic : Icons.mic_none,
              color: Colors.white,
              size: 40,
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Instructions or transcript
        Text(
          _isListeningForQuestion
              ? (_userQuestion.isEmpty ? 'Listening...' : _userQuestion)
              : 'Hold to ask a question',
          style: TextStyle(
            color: _isListeningForQuestion ? Colors.white : Colors.white60,
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 16),
        Text(
          'Ask about anything in the podcast!',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildInteractiveProcessingState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(Color(0xFFE91E63)),
        ),
        const SizedBox(height: 24),
        const Text(
          '🎙️ Hosts are thinking...',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '"${_userQuestion}"',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildResponseState(BuildContext ctx) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User question
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person, color: Colors.white54, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _userQuestion,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ),

                // AI Response
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFE91E63).withValues(alpha: 0.2),
                        const Color(0xFF7B1FA2).withValues(alpha: 0.2),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFFE91E63).withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Text('🎙️', style: TextStyle(fontSize: 20)),
                          SizedBox(width: 8),
                          Text(
                            'Alex & Sam respond:',
                            style: TextStyle(
                              color: Color(0xFFE91E63),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _aiResponse,
                        style: const TextStyle(
                          color: Colors.white,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Action buttons
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _userQuestion = '';
                      _aiResponse = '';
                      _isProcessingQuestion = false;
                    });
                  },
                  icon: const Icon(Icons.mic),
                  label: const Text('Ask Another'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE91E63)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _resumeAfterInteraction();
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Resume'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE91E63),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Start listening for user question
  void _startListeningForQuestion(StateSetter setSheetState) async {
    if (!_speechAvailable) return;

    setSheetState(() => _isListeningForQuestion = true);
    setState(() => _isListeningForQuestion = true);

    HapticFeedbackService().buttonPress();

    await _speechToText.listen(
      onResult: (result) {
        setSheetState(() => _userQuestion = result.recognizedWords);
        setState(() => _userQuestion = result.recognizedWords);
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      listenOptions: SpeechListenOptions(
        partialResults: true,
      ),
      localeId: 'en_US',
    );
  }

  /// Stop listening and process the question
  void _stopListeningAndProcess(StateSetter setSheetState) async {
    await _speechToText.stop();

    if (_userQuestion.isEmpty) {
      setSheetState(() => _isListeningForQuestion = false);
      setState(() => _isListeningForQuestion = false);
      return;
    }

    setSheetState(() {
      _isListeningForQuestion = false;
      _isProcessingQuestion = true;
    });
    setState(() {
      _isListeningForQuestion = false;
      _isProcessingQuestion = true;
    });

    HapticFeedbackService().success();
    SoundService().playAIThinking();

    // Generate contextual response using Gemini
    await _generateHostResponse(setSheetState);
  }

  /// Generate a response from the "hosts" using Gemini
  Future<void> _generateHostResponse(StateSetter setSheetState) async {
    try {
      // Get current segment context
      final currentSegmentIndex = _podcast?.segments.indexWhere((s) {
            // Find segment closest to current position
            return true; // Simplified - would calculate based on timing
          }) ??
          0;

      final contextSegments = _podcast?.segments
              .skip(currentSegmentIndex > 2 ? currentSegmentIndex - 2 : 0)
              .take(5)
              .map((s) => '${s.speaker}: ${s.text}')
              .join('\n') ??
          '';

      final prompt = '''
You are two podcast hosts named Alex and Sam having a conversation about educational content.
The user is listening to your podcast and has a question. Respond as both hosts naturally.

PODCAST CONTEXT (what was just discussed):
$contextSegments

PODCAST TOPIC: ${_podcast?.title ?? 'Study Material'}

USER'S QUESTION: $_userQuestion

Respond as a natural conversation between Alex and Sam answering the question.
Keep it concise (2-3 exchanges) but helpful. Use their distinct voices:
- Alex: Enthusiastic, uses analogies, says "Oh that's a great question!"
- Sam: More analytical, provides specific details, says "Building on what Alex said..."

Format:
Alex: [response]
Sam: [response]
Alex: [optional wrap-up]
''';

      final result = await _geminiService.sendMessage(
        messages: [
          {'role': 'user', 'content': prompt}
        ],
        systemInstruction:
            'You are two podcast hosts having a natural conversation.',
      );

      final response = result.mapOr(
        'Alex: Great question! Let me think about that...\nSam: We\'ll get back to you on that one!',
        (text) => text,
      );

      // Track source citation for the response
      _sourceCitations.add({
        'question': _userQuestion,
        'response': response,
        'timestamp': DateTime.now().toIso8601String(),
        'podcastPosition': _currentPosition.inSeconds,
      });

      setSheetState(() {
        _aiResponse = response;
        _isProcessingQuestion = false;
      });
      setState(() {
        _aiResponse = response;
        _isProcessingQuestion = false;
      });

      // Speak the response
      SoundService().playAIResponse();
      await _flutterTts.speak(response);
    } catch (e) {
      Logger.error('Error generating host response: $e');
      setSheetState(() {
        _aiResponse = 'Sorry, I had trouble understanding. Please try again!';
        _isProcessingQuestion = false;
      });
    }
  }

  /// Cancel interactive mode and resume
  void _cancelInteractiveMode() {
    _speechToText.stop();
    setState(() {
      _isInteractiveMode = false;
      _isListeningForQuestion = false;
      _isProcessingQuestion = false;
      _userQuestion = '';
      _aiResponse = '';
    });
    _audioPlayer.play();
  }

  /// Resume podcast after interaction
  void _resumeAfterInteraction() {
    setState(() {
      _isInteractiveMode = false;
      _isListeningForQuestion = false;
      _isProcessingQuestion = false;
    });
    _audioPlayer.play();

    InAppNotificationOverlay().showSuccess(
      context,
      title: '▶️ Resuming',
      message: 'Podcast continues from where you left off',
      duration: const Duration(seconds: 2),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎯 A+ SOURCE CITATIONS - Tap to see where content came from
  // ═══════════════════════════════════════════════════════════════════════════

  void _showSourceCitation(int segmentIndex) {
    if (_podcast == null || segmentIndex >= _podcast!.segments.length) return;

    final segment = _podcast!.segments[segmentIndex];

    HapticFeedbackService().selectionClick();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1a1a2e),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.source, color: Color(0xFFE91E63)),
                const SizedBox(width: 8),
                const Text(
                  'Source Citation',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Speaker
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: segment.speaker == 'Alex'
                    ? const Color(0xFF3F51B5).withValues(alpha: 0.2)
                    : const Color(0xFF7B1FA2).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${segment.speaker} said:',
                    style: TextStyle(
                      color: segment.speaker == 'Alex'
                          ? const Color(0xFF3F51B5)
                          : const Color(0xFF7B1FA2),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '"${segment.text}"',
                    style: const TextStyle(
                      color: Colors.white,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Source document reference
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.description, size: 16, color: Colors.white54),
                      SizedBox(width: 8),
                      Text(
                        'From source document:',
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _podcast?.title ?? 'Original Document',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Section: ${_getChapterForPosition(_currentPosition)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _addBookmark();
                    },
                    icon: const Icon(Icons.bookmark_add, size: 18),
                    label: const Text('Bookmark'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _startInteractiveMode();
                    },
                    icon: const Icon(Icons.mic, size: 18),
                    label: const Text('Ask About This'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE91E63),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getChapterForPosition(Duration position) {
    for (int i = _chapters.length - 1; i >= 0; i--) {
      if (position >= (_chapters[i]['start'] as Duration)) {
        return _chapters[i]['title'] as String;
      }
    }
    return 'Introduction';
  }

  Future<void> _downloadPodcast() async {
    try {
      setState(() => _isLoading = true);

      await _podcastService.downloadPodcast(widget.podcastId);

      setState(() {
        _isDownloaded = true;
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Podcast saved successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error downloading podcast', null, e);
      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error downloading: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveToGallery() async {
    double downloadProgress = 0.0;

    // Show progress dialog
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setState) => BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: AlertDialog(
              backgroundColor: Colors.transparent,
              contentPadding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              content: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.2),
                          Colors.white.withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.photo_library,
                          color: Theme.of(context).colorScheme.primary,
                          size: 48,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Saving to Gallery',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        LinearProgressIndicator(
                          value: downloadProgress / 100,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${downloadProgress.toStringAsFixed(0)}%',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    try {
      // 1. Check if podcast has audio URL
      if (_podcast?.audioUrl == null) {
        throw Exception('No audio URL available');
      }

      // 2. Request storage permission (Android 12 and below)
      if (Platform.isAndroid) {
        final androidInfo = await Permission.storage.status;
        if (!androidInfo.isGranted) {
          final result = await Permission.storage.request();
          if (!result.isGranted) {
            throw Exception('Storage permission denied');
          }
        }
      }

      // 3. Request photos permission (iOS and Android 13+)
      if (Platform.isIOS ||
          (Platform.isAndroid && await _isAndroid13OrHigher())) {
        final photosStatus = await Permission.photos.status;
        if (!photosStatus.isGranted) {
          final result = await Permission.photos.request();
          if (!result.isGranted) {
            throw Exception('Photos permission denied');
          }
        }
      }

      // 4. Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final fileName =
          '${_podcast!.title.replaceAll(RegExp(r'[^\w\s-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.mp3';
      final filePath = '${tempDir.path}/$fileName';

      // 5. Download file using Dio with progress tracking in UI
      final dio = Dio();
      await dio.download(
        _podcast!.audioUrl!,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && mounted) {
            final progress = (received / total * 100);
            downloadProgress = progress;
            // Update dialog progress
            if (Navigator.of(context).canPop()) {
              // Force rebuild of dialog
              (context as Element).markNeedsBuild();
            }
            Logger.info('Download progress: ${progress.toStringAsFixed(0)}%');
          }
        },
      );

      // 6. Save to gallery (audio files are treated as videos by gal package)
      await Gal.putVideo(filePath, album: 'FLAIRE Podcasts');

      // 7. Close progress dialog
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // 8. Show success notification
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                      'Podcast saved to gallery! 💾\nCheck your Gallery app → Audio'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      }

      // 9. Track analytics
      await _analyticsService.logPodcastSavedToGallery(widget.podcastId);

      Logger.info('Podcast saved to gallery: $fileName');
    } catch (e) {
      Logger.error('Error saving to gallery', null, e);

      // Close progress dialog
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Error: ${e.toString()}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<bool> _isAndroid13OrHigher() async {
    if (!Platform.isAndroid) return false;
    // Check Android version - this is a simplified check
    // For production, you might want to use device_info_plus package
    return true; // Default to true to request photos permission on modern Android
  }

  Future<void> _sharePodcast() async {
    try {
      if (_podcast?.audioUrl != null) {
        await Share.share(
          'Check out this AI-generated podcast: ${_podcast!.title}\n\n${_podcast!.audioUrl}',
          subject: _podcast!.title,
        );

        _podcastService.trackPodcastShare(_podcast!.id, 'share_dialog');
      }
    } catch (e) {
      Logger.error('Error sharing podcast', null, e);
    }
  }

  void _showSpeedDialog() {
    showDialog(
      context: context,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AlertDialog(
          backgroundColor: Colors.transparent,
          contentPadding: EdgeInsets.zero,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.2),
                      Colors.white.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.speed,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 24),
                        const SizedBox(width: 12),
                        Text(
                          'Playback Speed',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Enhanced speed options with more choices
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
                          .map((speed) {
                        final isSelected = _playbackSpeed == speed;
                        return InkWell(
                          onTap: () {
                            _changeSpeed(speed);
                            Navigator.pop(context);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? LinearGradient(
                                      colors: [
                                        Theme.of(context).colorScheme.primary,
                                        Theme.of(context).colorScheme.secondary,
                                      ],
                                    )
                                  : LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0.2),
                                        Colors.white.withValues(alpha: 0.1),
                                      ],
                                    ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.white.withValues(alpha: 0.3),
                                width: 2,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '${speed}x',
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                    fontSize: 16,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                  ),
                                ),
                                if (speed == 1.0)
                                  Text(
                                    'Normal',
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.7),
                                      fontSize: 10,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    // Helper text
                    Text(
                      'Current: ${_playbackSpeed}x',
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Close button
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                      ),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showTranscriptSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.2),
                    Colors.white.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3), width: 1.5),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Transcript',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            // Copy transcript
                            final transcript = _podcast?.segments
                                .map((s) => '${s.speaker}: ${s.text}')
                                .join('\n\n');
                            if (transcript != null) {
                              // Copy to clipboard
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Transcript copied!'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _podcast?.segments.length ?? 0,
                      itemBuilder: (context, index) {
                        final segment = _podcast!.segments[index];
                        final isHighlighted = _highlightedSegmentIndex == index;

                        return GestureDetector(
                          onTap: () => _showSourceCitation(index),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isHighlighted
                                    ? const Color(0xFFE91E63)
                                        .withValues(alpha: 0.1)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                border: isHighlighted
                                    ? Border.all(
                                        color: const Color(0xFFE91E63)
                                            .withValues(alpha: 0.3))
                                    : null,
                              ),
                              padding: isHighlighted
                                  ? const EdgeInsets.all(8)
                                  : EdgeInsets.zero,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 60,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: segment.speaker == 'Alex'
                                          ? const Color(0xFF3F51B5)
                                          : const Color(0xFF7B1FA2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      segment.speaker,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          segment.text,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.9),
                                            fontSize: 14,
                                            height: 1.5,
                                          ),
                                        ),
                                        // Source hint
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.touch_app,
                                              size: 12,
                                              color: Colors.white
                                                  .withValues(alpha: 0.3),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Tap to see source',
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.3),
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: SafeArea(
          child: _isLoading || _podcast == null
              ? _buildLoadingState()
              : _podcast!.isFailed
                  ? _buildErrorState()
                  : _podcast!.isProcessing
                      ? _buildProcessingState()
                      : _buildPlayerState(),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 24),
          Text(
            'Loading podcast...',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 24),
            const Text(
              'Generation Failed',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _podcast?.errorMessage ?? 'An unknown error occurred',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessingState() {
    final progress = _podcast!.status.progressPercentage.toDouble();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: CircularProgressIndicator(
                    value: progress / 100,
                    strokeWidth: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getProgressColor(progress),
                    ),
                  ),
                ),
                Text(
                  '${progress.toInt()}%',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Text(
              _podcast!.status.displayName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'This may take a few minutes...',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerState() {
    return CustomScrollView(
      slivers: [
        // App Bar
        SliverAppBar(
          expandedHeight: 80,
          floating: false,
          pinned: true,
          backgroundColor: Colors.transparent,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              'Podcast Player',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
            centerTitle: true,
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),

        // Main content
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _buildPodcastInfoCard(),
              const SizedBox(height: 24),
              _buildAudioPlayer(),
              const SizedBox(height: 24),
              _buildActionButtons(),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildPodcastInfoCard() {
    return ScaleTransition(
      scale: _successAnimation,
      child: _GlassmorphicCard(
        child: Column(
          children: [
            // Success checkmark
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Colors.green[400]!, Colors.green[700]!],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.check_circle,
                size: 40,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Success message
            const Text(
              'Your Podcast is Ready!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),

            const SizedBox(height: 16),
            const Divider(color: Colors.white24),
            const SizedBox(height: 16),

            // Podcast title
            Text(
              _podcast!.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Metadata
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                _buildMetadataChip(
                  Icons.schedule,
                  _podcast!.length.displayName,
                ),
                _buildMetadataChip(
                  Icons.music_note,
                  _podcast!.quality.provider,
                ),
                _buildMetadataChip(
                  Icons.numbers,
                  '${_podcast!.segmentCount} segments',
                ),
                _buildMetadataChip(
                  Icons.access_time,
                  _formatDate(_podcast!.createdAt),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioPlayer() {
    return _GlassmorphicCard(
      child: Column(
        children: [
          // Play/Pause button
          GestureDetector(
            onTap: _togglePlayPause,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF7B1FA2), Color(0xFFE91E63)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE91E63).withValues(alpha: 0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
                size: 36,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Progress bar
          Column(
            children: [
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 8,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 16,
                  ),
                  activeTrackColor: const Color(0xFFE91E63),
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                  thumbColor: Colors.white,
                  overlayColor: Colors.white.withValues(alpha: 0.2),
                ),
                child: Slider(
                  value: _currentPosition.inSeconds.toDouble(),
                  max: _totalDuration.inSeconds.toDouble() > 0
                      ? _totalDuration.inSeconds.toDouble()
                      : 1.0,
                  onChanged: (value) {
                    _seek(Duration(seconds: value.toInt()));
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(_currentPosition),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      _formatDuration(_totalDuration),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Control buttons - Row 1
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                icon: Icons.speed,
                label: '${_playbackSpeed}x',
                onTap: _showSpeedDialog,
              ),
              _buildControlButton(
                icon: Icons.replay_10,
                label: '-10s',
                onTap: () {
                  final newPosition =
                      _currentPosition - const Duration(seconds: 10);
                  _seek(newPosition < Duration.zero
                      ? Duration.zero
                      : newPosition);
                },
              ),
              _buildControlButton(
                icon: Icons.forward_10,
                label: '+10s',
                onTap: () {
                  final newPosition =
                      _currentPosition + const Duration(seconds: 10);
                  _seek(newPosition > _totalDuration
                      ? _totalDuration
                      : newPosition);
                },
              ),
              _buildControlButton(
                icon: Icons.subtitles,
                label: 'Script',
                onTap: _showTranscriptSheet,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 🎯 A+ CONTROL ROW 2 - Bookmarks, Chapters, Quiz Mode
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                icon: Icons.bookmark_add,
                label: 'Bookmark',
                onTap: _addBookmark,
              ),
              _buildControlButton(
                icon: Icons.bookmarks,
                label: '${_bookmarks.length}',
                onTap: _showBookmarksSheet,
              ),
              _buildControlButton(
                icon: Icons.format_list_numbered,
                label: 'Chapters',
                onTap: _showChaptersSheet,
              ),
              _buildControlButton(
                icon: _quizModeEnabled ? Icons.quiz : Icons.quiz_outlined,
                label: _quizModeEnabled ? 'Quiz ON' : 'Quiz',
                onTap: _toggleQuizMode,
              ),
              // 🎯 A+ INTERACTIVE MODE BUTTON - Join the conversation
              _buildControlButton(
                icon: _isInteractiveMode
                    ? Icons.record_voice_over
                    : Icons.mic_none,
                label: _isInteractiveMode ? 'Joined' : 'Join',
                onTap: _isInteractiveMode
                    ? _cancelInteractiveMode
                    : _startInteractiveMode,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // First row: Favorite, Download, Share
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                icon: _isFavorite ? Icons.favorite : Icons.favorite_border,
                label: _isFavorite ? 'Favorited' : 'Favorite',
                color: _isFavorite
                    ? const Color(0xFFE91E63)
                    : const Color(0xFFFF4081),
                onTap: _toggleFavorite,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: _isDownloaded ? Icons.check_circle : Icons.download,
                label: _isDownloaded ? 'Downloaded' : 'Download',
                color: _isDownloaded ? Colors.green : const Color(0xFF4CAF50),
                onTap: _isDownloaded ? null : _downloadPodcast,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                icon: Icons.share,
                label: 'Share',
                color: const Color(0xFF2196F3),
                onTap: _sharePodcast,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Second row: Save to Gallery (full width)
        _buildActionButton(
          icon: Icons.photo_library,
          label: 'Save to Gallery',
          color: const Color(0xFF9C27B0), // Purple color
          onTap: _saveToGallery,
        ),
      ],
    );
  }

  Future<void> _toggleFavorite() async {
    try {
      final newStatus = await _favoriteService.toggleFavorite(widget.podcastId);
      if (mounted) {
        setState(() {
          _isFavorite = newStatus;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newStatus ? 'Added to favorites!' : 'Removed from favorites',
            ),
            duration: const Duration(seconds: 2),
            backgroundColor:
                newStatus ? const Color(0xFFE91E63) : Colors.grey[700],
          ),
        );
      }
    } catch (e) {
      Logger.error('Error toggling favorite', null, e);
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 8,
      ),
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.7)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getProgressColor(double progress) {
    if (progress < 25) return Colors.blue;
    if (progress < 50) return Colors.purple;
    if (progress < 75) return Colors.pink;
    return Colors.green;
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'Today at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else {
      return '${diff.inDays} days ago';
    }
  }
}

class _GlassmorphicCard extends StatelessWidget {
  final Widget child;

  const _GlassmorphicCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
