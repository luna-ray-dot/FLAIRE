import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../navigation/app_router.dart';
import '../../services/haptic_feedback_service.dart';
import '../../services/podcast/podcast_generation_service.dart';
import '../../services/podcast/podcast_notification_service.dart';
import '../../models/podcast/podcast_enhanced.dart';

/// Real-time podcast generation progress screen with beautiful flashcard design
class PodcastGenerationProgressScreen extends StatefulWidget {
  final String podcastId;

  const PodcastGenerationProgressScreen({
    super.key,
    required this.podcastId,
  });

  @override
  State<PodcastGenerationProgressScreen> createState() =>
      _PodcastGenerationProgressScreenState();
}

class _PodcastGenerationProgressScreenState
    extends State<PodcastGenerationProgressScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;
  late PodcastGenerationService _generationService;
  bool _isRetrying = false;

  // Keep a local, UI-visible history of each stage update we receive.
  // This makes the screen feel "alive" and matches console logs.
  final List<_ProgressEvent> _events = <_ProgressEvent>[];
  String? _lastStageDescription;

  bool _seededFirestoreDoc = false;

  @override
  void initState() {
    super.initState();
    _generationService = PodcastGenerationService(PodcastNotificationService());

    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    // If generation was started in a fire-and-forget way, the progress screen
    // might render before the backend writes the first Firestore update.
    // Seed a lightweight document so the StreamBuilder immediately resolves.
    _ensurePodcastProgressDocExists();
  }

  Future<void> _ensurePodcastProgressDocExists() async {
    if (_seededFirestoreDoc) return;
    _seededFirestoreDoc = true;

    try {
      await FirebaseFirestore.instance
          .collection('podcasts')
          .doc(widget.podcastId)
          .set({
        'status': 'processing',
        'progress': 0,
        'stageDescription': '🚀 Starting podcast generation…',
        'updatedAt': FieldValue.serverTimestamp(),
        'podcastId': widget.podcastId,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('❌ Failed to seed progress doc: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _goBackToPodcastLibrary() {
    // The progress screen is often reached via a pushReplacement flow.
    // A simple `Navigator.pop()` can leave the user on an empty route
    // (black screen) if there is nothing meaningful under it.
    // Reset to a single safe root route.
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRouter.podcastLibraryRoute,
      (route) => false,
    );
  }

  void _recordProgressEvent({
    required int progress,
    required String stageDescription,
    required String status,
    required String? currentStage,
  }) {
    // Only add an event when something meaningful changed; this avoids
    // spamming duplicates when Firestore sends the same snapshot data.
    if (_lastStageDescription == stageDescription) return;
    _lastStageDescription = stageDescription;

    // Cap the event list to keep UI lightweight.
    const int maxEvents = 25;
    _events.insert(
      0,
      _ProgressEvent(
        at: DateTime.now(),
        progress: progress,
        stageDescription: stageDescription,
        status: status,
        currentStage: currentStage,
      ),
    );
    if (_events.length > maxEvents) {
      _events.removeRange(maxEvents, _events.length);
    }
  }

  /// Retry podcast generation by reading stored metadata and restarting the process
  Future<void> _retryGeneration() async {
    if (_isRetrying) return;

    setState(() => _isRetrying = true);

    try {
      // Get the failed podcast document to retrieve original parameters
      final podcastDoc = await FirebaseFirestore.instance
          .collection('podcasts')
          .doc(widget.podcastId)
          .get();

      if (!podcastDoc.exists) {
        throw Exception('Podcast data not found');
      }

      final data = podcastDoc.data()!;

      // Extract original generation parameters
      final documentUrls = List<String>.from(data['documentUrls'] ?? []);
      final documentNames = List<String>.from(data['documentNames'] ?? []);
      final quality = data['quality'] as String? ?? 'standard';
      final length = data['length'] as String? ?? 'medium';

      // Reconstruct preferences from stored data
      final preferencesData = data['preferences'] as Map<String, dynamic>?;
      final preferences = preferencesData != null
          ? PodcastGenerationPreferences.fromJson(preferencesData)
          : PodcastGenerationPreferences();

      // Reset the podcast document to processing state
      await FirebaseFirestore.instance
          .collection('podcasts')
          .doc(widget.podcastId)
          .update({
        'status': 'processing',
        'progress': 0,
        'error': FieldValue.delete(),
        'stageDescription': '🔄 Retrying generation...',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Show feedback
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🔄 Retrying podcast generation...'),
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Start generation again with the same parameters
      await _generationService.generateEnhancedPodcast(
        podcastId: widget.podcastId,
        documentUrls: documentUrls,
        documentNames: documentNames,
        quality: quality,
        length: length,
        preferences: preferences,
      );
    } catch (e) {
      debugPrint('❌ Retry failed: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to retry: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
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
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('podcasts')
                .doc(widget.podcastId)
                .snapshots(),
            builder: (context, snapshot) {
              // 🔍 DEBUG: Log every snapshot update
              debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
              debugPrint('🔍 PROGRESS SCREEN SNAPSHOT UPDATE');
              debugPrint('   Podcast ID: ${widget.podcastId}');
              debugPrint('   hasData: ${snapshot.hasData}');
              debugPrint('   connectionState: ${snapshot.connectionState}');

              if (snapshot.hasError) {
                debugPrint('   ❌ ERROR: ${snapshot.error}');
              }

              if (!snapshot.hasData) {
                debugPrint('   ⏳ Waiting for initial data...');
                debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
                return Column(
                  children: [
                    _buildHeader(context),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildProgressCard(
                                0,
                                'Connecting to progress updates…',
                                null,
                                isInitial: true,
                              ),
                              const SizedBox(height: 32),
                              _buildStageIcons(null, 0, isInitial: true),
                              const SizedBox(height: 32),
                              _buildStepFeed(
                                progress: 0,
                                stageDescription:
                                    'Starting up — your progress will appear here in a moment.',
                                currentStage: null,
                                status: 'processing',
                                isInitial: true,
                              ),
                              const SizedBox(height: 48),
                              _buildInfoCard(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              // The snapshot can be connected but the document may not exist yet.
              // This happens if generation hasn't written any Firestore updates.
              if (snapshot.data != null && !snapshot.data!.exists) {
                debugPrint('   ⚠️ Podcast doc does not exist yet. Waiting...');
                debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
                return Column(
                  children: [
                    _buildHeader(context),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildProgressCard(
                                0,
                                'Waiting for generation to start…',
                                null,
                                isInitial: true,
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Podcast ID: ${widget.podcastId}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withValues(alpha: 0.6),
                                    ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 32),
                              _buildStageIcons(null, 0, isInitial: true),
                              const SizedBox(height: 32),
                              _buildStepFeed(
                                progress: 0,
                                stageDescription:
                                    'No progress document yet — this usually means the generator hasn\'t written its first update.',
                                currentStage: null,
                                status: 'processing',
                                isInitial: true,
                              ),
                              const SizedBox(height: 48),
                              _buildInfoCard(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              final data = snapshot.data!.data() as Map<String, dynamic>?;
              debugPrint('   📄 Document data: $data');

              if (data == null) {
                debugPrint('   ❌ Document exists but data is null!');
                debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
                return _buildError('Podcast not found');
              }

              final status = data['status'] as String? ?? 'processing';
              final progress = data['progress'] as int? ?? 0;
              final stageDescription =
                  data['stageDescription'] as String? ?? 'Processing...';
              final currentStage = data['currentStage'] as String?;
              final error = data['error'] as String?;

              // Record the stage to show a rich on-screen timeline.
              _recordProgressEvent(
                progress: progress,
                stageDescription: stageDescription,
                status: status,
                currentStage: currentStage,
              );

              debugPrint('   ✅ Status: $status');
              debugPrint('   📊 Progress: $progress%');
              debugPrint('   📝 Stage: $stageDescription');
              debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

              // Handle failed status
              if (status == 'failed') {
                return _buildErrorState(
                    error ?? 'An unexpected error occurred', context);
              }

              // Navigate to player when complete
              if (status == 'completed') {
                // Haptic feedback for successful generation
                HapticFeedbackService().achievementUnlocked();

                Future.delayed(const Duration(milliseconds: 500), () {
                  if (mounted) {
                    Navigator.pushReplacementNamed(
                      context,
                      AppRouter.podcastPlayerRoute,
                      arguments: {'podcastId': widget.podcastId},
                    );
                  }
                });
              }

              return Column(
                children: [
                  _buildHeader(context),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Beautiful flashcard-style progress card
                            _buildProgressCard(
                                progress, stageDescription, currentStage),
                            const SizedBox(height: 32),
                            // Stage indicators
                            _buildStageIcons(currentStage, progress),
                            const SizedBox(height: 32),
                            _buildStepFeed(
                              progress: progress,
                              stageDescription: stageDescription,
                              currentStage: currentStage,
                              status: status,
                            ),
                            const SizedBox(height: 48),
                            // Info card
                            _buildInfoCard(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStepFeed({
    required int progress,
    required String stageDescription,
    required String? currentStage,
    required String status,
    bool isInitial = false,
  }) {
    // If we don't have any recorded events yet, show a helpful placeholder.
    final effectiveEvents = _events.isEmpty
        ? <_ProgressEvent>[
            _ProgressEvent(
              at: DateTime.now(),
              progress: progress,
              stageDescription: stageDescription,
              status: status,
              currentStage: currentStage,
            ),
          ]
        : _events;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.route,
                    size: 18,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Progress steps',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${progress.clamp(0, 100)}%',
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.75),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...effectiveEvents.take(8).toList().asMap().entries.map((entry) {
                final idx = entry.key;
                final e = entry.value;

                final bool isLatest = idx == 0;
                final Color dotColor = status == 'failed'
                    ? Colors.red
                    : (isLatest && !isInitial)
                        ? Theme.of(context).colorScheme.primary
                        : Colors.white.withValues(alpha: 0.7);

                return Padding(
                  padding: EdgeInsets.only(bottom: idx == 7 ? 0 : 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.stageDescription,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 13,
                                fontWeight: isLatest
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _formatEventMeta(e),
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.65),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (_events.length > 8) ...[
                const SizedBox(height: 8),
                Text(
                  '+ ${_events.length - 8} more steps…',
                  style: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatEventMeta(_ProgressEvent e) {
    final time =
        '${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}:${e.at.second.toString().padLeft(2, '0')}';

    final stage = (e.currentStage == null || e.currentStage!.trim().isEmpty)
        ? 'stage: unknown'
        : 'stage: ${e.currentStage}';
    return '$time • ${e.progress}% • $stage';
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          IconButton(
            onPressed: _goBackToPodcastLibrary,
            icon: Icon(
              Icons.arrow_back,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Generating Podcast',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Flashcard-style progress card matching onboarding theme
  Widget _buildProgressCard(
      int progress, String stageDescription, String? currentStage,
      {bool isInitial = false}) {
    return ScaleTransition(
      scale: _pulseAnimation,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.2),
                  Colors.white.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Column(
              children: [
                // Large circular progress indicator
                SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Background circle
                      Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.05),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.1),
                            width: 2,
                          ),
                        ),
                      ),
                      // Progress indicator
                      SizedBox(
                        width: 150,
                        height: 150,
                        child: CircularProgressIndicator(
                          value: progress / 100,
                          strokeWidth: 10,
                          backgroundColor: Colors.transparent,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getProgressColor(progress),
                          ),
                        ),
                      ),
                      // Percentage text
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$progress%',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Complete',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Stage description
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: isInitial
                            ? Icon(
                                Icons.hourglass_top,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.85),
                                size: 18,
                              )
                            : const CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          stageDescription,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Detailed stage journey - visual breakdown
                _buildStageIcons(currentStage, progress),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Info card matching flashcard theme
  Widget _buildInfoCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(20),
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
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You can leave or lock your device',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Generation continues in the background. You\'ll receive a notification when complete.',
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStageIcons(String? currentStage, int progress,
      {bool isInitial = false}) {
    final stages = [
      {'icon': Icons.download, 'label': 'Download', 'progress': 5},
      {'icon': Icons.search, 'label': 'Extract', 'progress': 15},
      {'icon': Icons.psychology, 'label': 'RAG', 'progress': 20},
      {'icon': Icons.analytics, 'label': 'Analyze', 'progress': 25},
      {'icon': Icons.article, 'label': 'Synthesize', 'progress': 30},
      {'icon': Icons.edit_note, 'label': 'Script', 'progress': 33},
      {'icon': Icons.chat_bubble, 'label': 'Humanize', 'progress': 35},
      {'icon': Icons.mic, 'label': 'Speech', 'progress': 70},
      {'icon': Icons.music_note, 'label': 'Mix', 'progress': 75},
      {'icon': Icons.book, 'label': 'Chapters', 'progress': 80},
      {'icon': Icons.cloud_upload, 'label': 'Upload', 'progress': 98},
    ];

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      children: stages.map((stage) {
        final stageProgress = stage['progress'] as int;
        final isActive = progress >= stageProgress;
        final isCurrent = progress >= stageProgress &&
            progress <
                (stages[stages.indexOf(stage) + 1]['progress'] as int? ?? 100);
        final isPending = !isActive;

        final Color borderColor;
        if (isCurrent) {
          borderColor = Theme.of(context).colorScheme.primary;
        } else if (isActive) {
          borderColor = Colors.white.withValues(alpha: 0.3);
        } else {
          borderColor = Colors.white.withValues(alpha: 0.1);
        }

        final Color fgColor;
        if (isActive) {
          fgColor = Colors.white;
        } else {
          fgColor = Colors.white.withValues(alpha: isInitial ? 0.45 : 0.3);
        }

        return Container(
          width: 70,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive
                ? Colors.white.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                stage['icon'] as IconData,
                color: fgColor,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                stage['label'] as String,
                style: TextStyle(
                  color: fgColor,
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (isCurrent) ...[
                const SizedBox(height: 6),
                Container(
                  width: 28,
                  height: 3,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ] else if (!isPending && progress >= 98) ...[
                const SizedBox(height: 6),
                Icon(
                  Icons.check_circle,
                  size: 14,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 64),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _goBackToPodcastLibrary,
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String errorMessage, BuildContext context) {
    return Column(
      children: [
        _buildHeader(context),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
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
                              Colors.red.withValues(alpha: 0.2),
                              Colors.red.withValues(alpha: 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.red.withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 64,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Generation Failed',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.15),
                              Colors.white.withValues(alpha: 0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          errorMessage,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.9),
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _goBackToPodcastLibrary,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Go Back'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        onPressed: _isRetrying ? null : _retryGeneration,
                        icon: _isRetrying
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.refresh),
                        label: Text(_isRetrying ? 'Retrying...' : 'Try Again'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isRetrying
                              ? Colors.grey
                              : Theme.of(context).colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _getProgressColor(int progress) {
    if (progress < 33) return Colors.blue;
    if (progress < 66) return Colors.purple;
    return Colors.green;
  }
}

class _ProgressEvent {
  final DateTime at;
  final int progress;
  final String stageDescription;
  final String status;
  final String? currentStage;

  const _ProgressEvent({
    required this.at,
    required this.progress,
    required this.stageDescription,
    required this.status,
    required this.currentStage,
  });
}
