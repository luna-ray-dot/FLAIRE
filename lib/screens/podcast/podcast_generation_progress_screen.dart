import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../navigation/app_router.dart';
import '../../services/haptic_feedback_service.dart';
import '../../services/podcast/podcast_generation_service.dart';
import '../../services/podcast/podcast_notification_service.dart';
import '../../models/podcast/podcast_enhanced.dart';
import '../../theme/app_theme.dart';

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
  bool _hasShownFailureDialog = false; // Track if failure dialog was shown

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
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Resume podcast generation from where it failed (smart retry)
  /// This checks what stages were already completed and skips them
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
      final lastProgress = data['progress'] as int? ?? 0;
      final lastStage = data['currentStage'] as String?;

      // Reconstruct preferences from stored data
      final preferencesData = data['preferences'] as Map<String, dynamic>?;
      final preferences = preferencesData != null
          ? PodcastGenerationPreferences.fromJson(preferencesData)
          : PodcastGenerationPreferences();

      // Update to processing state BUT keep the last progress
      await FirebaseFirestore.instance
          .collection('podcasts')
          .doc(widget.podcastId)
          .update({
        'status': 'processing',
        'error': FieldValue.delete(),
        'stageDescription': '🔄 Resuming from ${lastProgress}%...',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Show feedback with resume info
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '🔄 Resuming from ${lastProgress}% (Stage: ${lastStage ?? 'unknown'})'),
            duration: const Duration(seconds: 3),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }

      // Resume generation with preserved state
      await _generationService.generateEnhancedPodcastWithResume(
        podcastId: widget.podcastId,
        documentUrls: documentUrls,
        documentNames: documentNames,
        quality: quality,
        length: length,
        preferences: preferences,
        resumeFromProgress: lastProgress,
        resumeFromStage: lastStage,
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
                return Center(
                  child:
                      CircularProgressIndicator(color: AppTheme.primaryColor),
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
              final isResuming = data['isResuming'] as bool? ?? false;
              final resumedFromProgress = data['resumedFromProgress'] as int?;

              debugPrint('   ✅ Status: $status');
              debugPrint('   📊 Progress: $progress%');
              debugPrint('   📝 Stage: $stageDescription');
              debugPrint('   🔄 Resuming: $isResuming');
              if (isResuming && resumedFromProgress != null) {
                debugPrint('   📍 Resumed from: $resumedFromProgress%');
              }
              debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

              // Handle failed status
              if (status == 'failed') {
                // Show in-app alert dialog when failure is first detected
                if (!_hasShownFailureDialog && mounted) {
                  _hasShownFailureDialog = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _showFailureDialog(
                          context, error ?? 'An unexpected error occurred');
                    }
                  });
                }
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
                            // Show resume banner if resuming
                            if (isResuming && resumedFromProgress != null)
                              _buildResumeBanner(resumedFromProgress, progress),
                            if (isResuming && resumedFromProgress != null)
                              const SizedBox(height: 24),
                            // Beautiful flashcard-style progress card
                            _buildProgressCard(
                                progress, stageDescription, currentStage),
                            const SizedBox(height: 32),
                            // Stage indicators
                            _buildStageIcons(currentStage, progress),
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

  // Resume banner showing smart retry information
  Widget _buildResumeBanner(int resumedFrom, int currentProgress) {
    final skippedPercentage = resumedFrom;
    final progressMade = currentProgress - resumedFrom;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.green.withValues(alpha: 0.25),
                Colors.blue.withValues(alpha: 0.25),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.green.withValues(alpha: 0.4),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.fast_forward,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🔄 Smart Resume Active',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Resumed from $resumedFrom% • Skipped completed stages',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.8),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Progress comparison
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatColumn(
                      icon: Icons.skip_next,
                      label: 'Skipped',
                      value: '$skippedPercentage%',
                      color: Colors.green,
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    _buildStatColumn(
                      icon: Icons.trending_up,
                      label: 'Progress',
                      value: progressMade >= 0
                          ? '+$progressMade%'
                          : '$progressMade%',
                      color: Colors.blue,
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    _buildStatColumn(
                      icon: Icons.speed,
                      label: 'Time Saved',
                      value:
                          '~${(skippedPercentage * 0.1).toStringAsFixed(0)}min',
                      color: Colors.amber,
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

  // Helper widget for stat columns in resume banner
  Widget _buildStatColumn({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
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
      int progress, String stageDescription, String? currentStage) {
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
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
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

  Widget _buildStageIcons(String? currentStage, int progress) {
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

        return Container(
          width: 70,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive
                ? Colors.white.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isCurrent
                  ? Colors.purple
                  : isActive
                      ? Colors.white.withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.1),
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                stage['icon'] as IconData,
                color: isActive
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.3),
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                stage['label'] as String,
                style: TextStyle(
                  color: isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.3),
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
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
            onPressed: () => Navigator.pop(context),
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
                        onPressed: () => Navigator.pop(context),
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

  /// Show in-app failure alert dialog with glassmorphic design
  void _showFailureDialog(BuildContext context, String errorMessage) {
    // Haptic feedback for error
    HapticFeedbackService().error();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.red.withValues(alpha: 0.3),
                      Colors.red.withValues(alpha: 0.2),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.red.withValues(alpha: 0.4),
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Error icon
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.red.withValues(alpha: 0.3),
                      ),
                      child: const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    Text(
                      '❌ Generation Failed',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),

                    // Error message
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        errorMessage,
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.9),
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              Navigator.of(context).pop();
                            },
                            icon: const Icon(Icons.arrow_back),
                            label: const Text('Go Back'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.2),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              _retryGeneration();
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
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
        );
      },
    );
  }

  Color _getProgressColor(int progress) {
    if (progress < 33) return Colors.blue;
    if (progress < 66) return Colors.purple;
    return Colors.green;
  }
}
