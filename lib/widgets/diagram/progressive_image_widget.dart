import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/progressive_loading_service.dart';
import '../../services/diagram_quality_service.dart';
import '../../services/diagram_feedback_service.dart';
import '../../services/diagram_accessibility_service.dart';
import '../../core/services/service_registry.dart';
import '../../theme/app_theme.dart';

/// Progressive Image Widget
/// Phase 2 - Enhancement #5 & #6
///
/// Displays diagrams with progressive loading:
/// 1. Shows loading skeleton initially
/// 2. Streams in diagram data as it becomes available
/// 3. Shows offline state if no connection
/// 4. Provides smooth transitions between quality levels
/// 5. Collects user feedback (thumbs up/down) - Enhancement #6
/// 6. Shows quality indicator (optional) - Enhancement #6
class ProgressiveImageWidget extends StatefulWidget {
  final String prompt;
  final String subject;
  final String topic;
  final String style;
  final String complexity;
  final String colorScheme;
  final String annotationDensity;
  final double? width;
  final double? height;
  final BoxFit fit;
  final bool showLoadingIndicator;
  final bool showOfflineIndicator;
  final bool showFeedbackButtons; // Enhancement #6: Feedback collection
  final bool showQualityBadge; // Enhancement #6: Quality indicator
  final String? userId; // For feedback submission
  final VoidCallback? onTap;

  const ProgressiveImageWidget({
    super.key,
    required this.prompt,
    required this.subject,
    required this.topic,
    this.style = 'colorful',
    this.complexity = 'moderate',
    this.colorScheme = 'standard',
    this.annotationDensity = 'standard',
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.showLoadingIndicator = true,
    this.showOfflineIndicator = true,
    this.showFeedbackButtons = true, // Enhancement #6: On by default
    this.showQualityBadge =
        false, // Enhancement #6: Off by default (minimal UI)
    this.userId,
    this.onTap,
  });

  @override
  State<ProgressiveImageWidget> createState() => _ProgressiveImageWidgetState();
}

class _ProgressiveImageWidgetState extends State<ProgressiveImageWidget>
    with SingleTickerProviderStateMixin {
  final ProgressiveLoadingService _loadingService = ProgressiveLoadingService();
  late final DiagramQualityService _qualityService;
  late final DiagramFeedbackService _feedbackService;
  late final DiagramAccessibilityService _accessibilityService;

  ProgressiveImageData? _currentData;
  bool _isLoading = true;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Enhancement #6: Quality and feedback state
  QualityScore? _qualityScore;
  FeedbackRating? _userFeedback;

  // Enhancement #7: Accessibility state
  DiagramAccessibilityData? _accessibilityData;

  @override
  void initState() {
    super.initState();
    _qualityService = ServiceRegistry().diagramQualityService;
    _feedbackService = ServiceRegistry().diagramFeedbackService;
    _accessibilityService = ServiceRegistry().diagramAccessibilityService;

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _loadImage();
    _loadUserFeedback(); // Enhancement #6: Load existing feedback
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    setState(() => _isLoading = true);

    await for (final data in _loadingService.loadDiagramProgressively(
      prompt: widget.prompt,
      subject: widget.subject,
      topic: widget.topic,
      style: widget.style,
      complexity: widget.complexity,
      colorScheme: widget.colorScheme,
      annotationDensity: widget.annotationDensity,
    )) {
      if (mounted) {
        setState(() {
          _currentData = data;
          _isLoading = !data.isComplete;
        });

        // Fade in animation when image loads
        if (data.hasData) {
          _fadeController.forward();

          // Enhancement #6: Validate quality in background
          if (data.source == ImageSource.network) {
            _validateQuality(data.base64Data!);
            // Enhancement #7: Generate accessibility data in background
            _generateAccessibilityData(data.base64Data!);
          }
        }
      }

      if (data.isComplete) {
        break;
      }
    }
  }

  // Enhancement #6: Load user's existing feedback (background)
  Future<void> _loadUserFeedback() async {
    if (widget.userId == null) return;

    final feedback = await _feedbackService.getUserFeedback(
      userId: widget.userId!,
      prompt: widget.prompt,
      subject: widget.subject,
      topic: widget.topic,
    );

    if (mounted && feedback != null) {
      setState(() => _userFeedback = feedback);
    }
  }

  // Enhancement #6: Validate quality in background (no UI block)
  Future<void> _validateQuality(String base64Data) async {
    final score = await _qualityService.validateDiagramQuality(
      prompt: widget.prompt,
      base64Data: base64Data,
      subject: widget.subject,
      topic: widget.topic,
    );

    if (mounted) {
      setState(() => _qualityScore = score);
    }
  }

  // Enhancement #7: Generate accessibility data in background (no UI block)
  Future<void> _generateAccessibilityData(String base64Data) async {
    final data = await _accessibilityService.generateAccessibilityData(
      prompt: widget.prompt,
      base64ImageData: base64Data,
      subject: widget.subject,
      topic: widget.topic,
    );

    if (mounted) {
      setState(() => _accessibilityData = data);
    }
  }

  // Enhancement #6: Submit user feedback (thumbs up/down)
  Future<void> _submitFeedback(FeedbackRating rating) async {
    if (widget.userId == null) return;

    await _feedbackService.submitFeedback(
      userId: widget.userId!,
      prompt: widget.prompt,
      subject: widget.subject,
      topic: widget.topic,
      rating: rating,
    );

    if (mounted) {
      setState(() => _userFeedback = rating);

      // Show subtle confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            rating == FeedbackRating.positive
                ? 'Thanks for the feedback!'
                : 'Feedback recorded. We\'ll improve this.',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Enhancement #7: Wrap with Semantics for screen reader support
    return Semantics(
      label: _accessibilityData?.altText ??
          'Educational diagram: ${widget.prompt}',
      hint: 'Double tap to view diagram details',
      image: true,
      child: ExcludeSemantics(
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _buildContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    // Error state
    if (_currentData?.isError == true) {
      return _buildErrorState();
    }

    // Offline state (no cache)
    if (_currentData?.isOffline == true) {
      return _buildOfflineState();
    }

    // Loading state (no data yet)
    if (_currentData == null || !_currentData!.hasData) {
      return _buildLoadingState();
    }

    // Image loaded
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildImage(),
        if (_isLoading && widget.showLoadingIndicator) _buildLoadingOverlay(),
        if (_currentData?.source == ImageSource.cache && !_isLoading)
          _buildCachedBadge(),
        // Enhancement #6: Quality badge (optional, minimal UI)
        if (widget.showQualityBadge && _qualityScore != null && !_isLoading)
          _buildQualityBadge(),
        // Enhancement #6: Feedback buttons (thumbs up/down)
        if (widget.showFeedbackButtons && widget.userId != null && !_isLoading)
          _buildFeedbackButtons(),
      ],
    );
  }

  Widget _buildImage() {
    final imageData = _currentData!.base64Data!;

    try {
      final bytes = base64Decode(imageData);

      return FadeTransition(
        opacity: _fadeAnimation,
        child: Image.memory(
          bytes,
          fit: widget.fit,
          width: widget.width,
          height: widget.height,
          errorBuilder: (context, error, stackTrace) {
            return _buildErrorState();
          },
        ),
      );
    } catch (e) {
      return _buildErrorState();
    }
  }

  Widget _buildLoadingState() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.grey[900]!,
            Colors.grey[850]!.withValues(alpha: 0.8),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'Generating diagram...',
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

  Widget _buildLoadingOverlay() {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Loading...',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCachedBadge() {
    return Positioned(
      bottom: 8,
      right: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: AppTheme.successColor.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.offline_bolt,
              color: Colors.white,
              size: 14,
            ),
            SizedBox(width: 4),
            Text(
              'Cached',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfflineState() {
    if (!widget.showOfflineIndicator) {
      return const SizedBox.shrink();
    }

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.warningColor.withValues(alpha: 0.2),
            AppTheme.warningColor.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off,
              size: 48,
              color: AppTheme.warningColor.withValues(alpha: 0.7),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'Offline',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'This diagram is not cached.\nConnect to the internet to view it.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.errorColor.withValues(alpha: 0.2),
            AppTheme.errorColor.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: AppTheme.errorColor.withValues(alpha: 0.7),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'Failed to load',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            TextButton.icon(
              onPressed: _loadImage,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Enhancement #6: Quality badge (minimal, small indicator)
  Widget _buildQualityBadge() {
    if (_qualityScore == null) return const SizedBox.shrink();

    final level = _qualityScore!.level;
    Color badgeColor;
    IconData icon;

    switch (level) {
      case QualityLevel.excellent:
        badgeColor = AppTheme.successColor;
        icon = Icons.verified;
        break;
      case QualityLevel.good:
        badgeColor = Colors.green;
        icon = Icons.check_circle;
        break;
      case QualityLevel.acceptable:
        badgeColor = AppTheme.warningColor;
        icon = Icons.info;
        break;
      case QualityLevel.poor:
        badgeColor = AppTheme.errorColor;
        icon = Icons.warning;
        break;
    }

    return Positioned(
      top: 8,
      left: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: badgeColor.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 12),
            const SizedBox(width: 3),
            Text(
              level.name.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Enhancement #6: Feedback buttons (minimal thumbs up/down)
  Widget _buildFeedbackButtons() {
    return Positioned(
      top: 8,
      right: 8,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFeedbackButton(
              icon: Icons.thumb_up_rounded,
              rating: FeedbackRating.positive,
              isSelected: _userFeedback == FeedbackRating.positive,
            ),
            const SizedBox(width: 4),
            _buildFeedbackButton(
              icon: Icons.thumb_down_rounded,
              rating: FeedbackRating.negative,
              isSelected: _userFeedback == FeedbackRating.negative,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackButton({
    required IconData icon,
    required FeedbackRating rating,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => _submitFeedback(rating),
      child: Container(
        padding: const EdgeInsets.all(6),
        child: Icon(
          icon,
          size: 16,
          color: isSelected
              ? (rating == FeedbackRating.positive
                  ? AppTheme.successColor
                  : AppTheme.errorColor)
              : Colors.white.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

/// Network Status Banner Widget
/// Shows at top of screen when offline
class NetworkStatusBanner extends StatelessWidget {
  final bool isOnline;
  final VoidCallback? onDismiss;

  const NetworkStatusBanner({
    super.key,
    required this.isOnline,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (isOnline) {
      return const SizedBox.shrink();
    }

    return Material(
      color: AppTheme.warningColor,
      elevation: 4,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingM,
          vertical: AppTheme.spacingS,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: AppTheme.spacingS),
            Expanded(
              child: const Text(
                'You are offline. Viewing cached content only.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 20),
                onPressed: onDismiss,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    );
  }
}
