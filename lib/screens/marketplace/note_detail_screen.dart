import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../navigation/app_router.dart';
import 'pdf_viewer_screen.dart';

/// Note Detail Screen
/// Full preview of a marketplace note with purchase option
class NoteDetailScreen extends StatefulWidget {
  final MarketplaceItem note;

  const NoteDetailScreen({Key? key, required this.note}) : super(key: key);

  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  final HapticsService _haptics = HapticsService();
  bool _isUnlocking = false;
  bool _isLoadingRatings = true;
  bool _hasUnlocked = false;
  List<ItemRating> _ratings = [];

  @override
  void initState() {
    super.initState();
    _loadRatings();
    _checkUnlockStatus();
  }

  Future<void> _checkUnlockStatus() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        Logger.warning('User not authenticated in NoteDetailScreen');
        return;
      }

      final marketplaceService =
          Provider.of<MarketplaceService>(context, listen: false);
      final hasUnlocked = await marketplaceService.hasUnlockedNote(
        userId,
        widget.note.id,
      );

      setState(() {
        _hasUnlocked = hasUnlocked;
      });
    } catch (e) {
      Logger.error('Error checking unlock status: $e');
    }
  }

  Future<void> _loadRatings() async {
    try {
      final marketplaceService =
          Provider.of<MarketplaceService>(context, listen: false);
      final ratings = await marketplaceService.getNoteRatings(widget.note.id);

      setState(() {
        _ratings = ratings;
        _isLoadingRatings = false;
      });
    } catch (e) {
      Logger.error('Error loading ratings: $e');
      setState(() => _isLoadingRatings = false);
    }
  }

  Future<void> _viewPDF() async {
    _haptics.lightImpact();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MarketplacePDFViewerScreen(
          pdfUrl: widget.note.fileUrl!,
          noteTitle: widget.note.title,
          noteId: widget.note.id,
        ),
      ),
    );
  }

  Future<void> _unlockNote() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to unlock notes')),
      );
      return;
    }

    // Check if already unlocked
    final marketplaceService =
        Provider.of<MarketplaceService>(context, listen: false);
    final hasUnlocked = await marketplaceService.hasUnlockedNote(
      userId,
      widget.note.id,
    );

    if (hasUnlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You already own this note!')),
      );
      return;
    }

    // Check LP balance
    final lpService = Provider.of<LPEconomyService>(context, listen: false);
    final wallet = await lpService.getWallet(userId);

    if (wallet.balance < widget.note.priceLP) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Insufficient LP! Need ${widget.note.priceLP - wallet.balance} more LP'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    // Confirm purchase
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _buildPurchaseDialog(wallet.balance),
    );

    if (confirmed != true) return;

    setState(() => _isUnlocking = true);

    try {
      await marketplaceService.unlockNote(
        buyerId: userId,
        noteId: widget.note.id,
      );

      _haptics.success();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Note unlocked successfully! 🎉'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        Navigator.of(context).pop(true); // Return true to indicate purchase
      }
    } catch (e) {
      Logger.error('Error unlocking note: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to unlock note: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUnlocking = false);
      }
    }
  }

  void _shareNote() {
    _haptics.lightImpact();

    final shareText = '''
📚 Check out this note on FLAIRE Marketplace!

${widget.note.title}

Subject: ${widget.note.subject}
Price: ${widget.note.priceLP} LP
Rating: ${widget.note.avgRating.toStringAsFixed(1)} ⭐

${widget.note.description}
''';

    Share.share(shareText, subject: widget.note.title);
  }

  Future<void> _reportNote() async {
    _haptics.lightImpact();

    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _buildReportDialog(),
    );

    if (reason == null) return;

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        Logger.warning('User not authenticated for report');
        return;
      }

      final marketplaceService =
          Provider.of<MarketplaceService>(context, listen: false);

      // Submit report to Firestore
      await marketplaceService.reportNote(
        noteId: widget.note.id,
        reporterId: userId,
        reason: reason,
      );

      _haptics.success();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'Report submitted. Thank you for keeping FLAIRE safe! 🛡️'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error reporting note: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit report: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.overlayIconColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.share, color: context.overlayIconColor),
            onPressed: _shareNote,
          ),
          IconButton(
            icon: Icon(Icons.flag_outlined, color: context.overlayIconColor),
            onPressed: _reportNote,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).primaryColor.withValues(alpha: 0.3),
                  Theme.of(context).scaffoldBackgroundColor,
                  Theme.of(context).scaffoldBackgroundColor,
                ],
              ),
            ),
          ),

          // Content
          CustomScrollView(
            slivers: [
              // Hero Image/Preview
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 300,
                  child: Stack(
                    children: [
                      // Note preview with gradient background
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Theme.of(context)
                                  .primaryColor
                                  .withValues(alpha: 0.3),
                              context.infoColor.withValues(alpha: 0.2),
                              Theme.of(context)
                                  .primaryColor
                                  .withValues(alpha: 0.3),
                            ],
                          ),
                        ),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                          child: Container(
                            color: context.surfaceColor.withValues(alpha: 0.05),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: context.surfaceColor
                                          .withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: context.dividerColor
                                            .withValues(alpha: 0.3),
                                        width: 2,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.description,
                                      size: 60,
                                      color: context.iconSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.surfaceColor
                                          .withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: context.dividerColor
                                            .withValues(alpha: 0.2),
                                      ),
                                    ),
                                    child: Text(
                                      '${widget.note.pageCount} Pages • ${(widget.note.fileSize! / 1024 / 1024).toStringAsFixed(1)} MB',
                                      style: TextStyle(
                                        color: context.textPrimary
                                            .withValues(alpha: 0.9),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'PDF Document',
                                    style: TextStyle(
                                      color: context.textSecondary
                                          .withValues(alpha: 0.6),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Quality badge overlay
                      Positioned(
                        top: 100,
                        right: 16,
                        child: _buildQualityBadge(),
                      ),
                    ],
                  ),
                ),
              ),

              // Note Info
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        widget.note.title,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Creator info - tappable to view profile
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                AppRouter.userProfileRoute,
                                arguments: {'userId': widget.note.creatorId},
                              );
                            },
                            child: CircleAvatar(
                              radius: 20,
                              backgroundColor:
                                  context.surfaceColor.withValues(alpha: 0.2),
                              child: Text(
                                widget.note.creatorName[0].toUpperCase(),
                                style: TextStyle(
                                  color: context.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    Navigator.pushNamed(
                                      context,
                                      AppRouter.userProfileRoute,
                                      arguments: {
                                        'userId': widget.note.creatorId
                                      },
                                    );
                                  },
                                  child: Text(
                                    widget.note.creatorName,
                                    style: TextStyle(
                                      color: context.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  'Created ${_formatDate(widget.note.publishedAt)}',
                                  style: TextStyle(
                                    color: context.textSecondary
                                        .withValues(alpha: 0.6),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Stats
                      Row(
                        children: [
                          _buildStatChip(
                            Icons.star,
                            widget.note.avgRating.toStringAsFixed(1),
                            '${widget.note.ratingCount} ratings',
                            context.warningColor,
                          ),
                          const SizedBox(width: 12),
                          _buildStatChip(
                            Icons.lock_open_outlined,
                            '${widget.note.unlockCount}',
                            'unlocks',
                            context.infoColor,
                          ),
                          const SizedBox(width: 12),
                          _buildStatChip(
                            Icons.description_outlined,
                            '${widget.note.pageCount}',
                            'pages',
                            AppTheme.successColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Subject & Tags
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildTag(widget.note.subject, context.infoColor),
                          ...widget.note.tags.map((tag) =>
                              _buildTag(tag, Theme.of(context).primaryColor)),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Description
                      Text(
                        'Description',
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.note.description,
                        style: TextStyle(
                          color: context.textPrimary.withValues(alpha: 0.8),
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Quality Metrics
                      if (widget.note.aiAnalysis.isNotEmpty) ...[
                        Text(
                          'AI Quality Analysis',
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildQualityMetrics(),
                        const SizedBox(height: 24),
                      ],

                      // Ratings Section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Ratings & Reviews',
                            style: TextStyle(
                              color: context.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${widget.note.ratingCount} reviews',
                            style: TextStyle(
                              color:
                                  context.textSecondary.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Ratings List
              _isLoadingRatings
                  ? const SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    )
                  : _ratings.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              'No reviews yet. Be the first to review!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: context.textSecondary
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                _buildRatingCard(_ratings[index]),
                            childCount: _ratings.length,
                          ),
                        ),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),

          // Unlock Button (Fixed at bottom)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildUnlockButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildQualityBadge() {
    final score = (widget.note.qualityScore * 100).round();
    Color color;

    if (score >= 80) {
      color = AppTheme.successColor;
    } else if (score >= 60) {
      color = context.warningColor;
    } else {
      color = AppTheme.errorColor;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.3),
                color.withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Column(
            children: [
              Icon(Icons.verified, color: color, size: 32),
              const SizedBox(height: 4),
              Text(
                '$score%',
                style: TextStyle(
                  color: color,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Quality',
                style: TextStyle(
                  color: color.withValues(alpha: 0.8),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip(
      IconData icon, String value, String label, Color color) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: context.surfaceColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 4),
                  Text(
                    value,
                    style: TextStyle(
                      color: color,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: context.textSecondary.withValues(alpha: 0.6),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildQualityMetrics() {
    final analysis = widget.note.aiAnalysis;

    return Column(
      children: [
        _buildMetricBar('Clarity', analysis['clarity'] ?? 0.0),
        const SizedBox(height: 12),
        _buildMetricBar('Organization', analysis['organization'] ?? 0.0),
        const SizedBox(height: 12),
        _buildMetricBar('Completeness', analysis['completeness'] ?? 0.0),
        const SizedBox(height: 12),
        _buildMetricBar('Accuracy', analysis['accuracy'] ?? 0.0),
      ],
    );
  }

  Widget _buildMetricBar(String label, double value) {
    final percentage = (value * 100).round();
    Color color;

    if (percentage >= 80) {
      color = AppTheme.successColor;
    } else if (percentage >= 60) {
      color = context.warningColor;
    } else {
      color = AppTheme.errorColor;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: context.textPrimary.withValues(alpha: 0.8),
                fontSize: 14,
              ),
            ),
            Text(
              '$percentage%',
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: context.surfaceColor.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildRatingCard(ItemRating rating) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRouter.userProfileRoute,
                          arguments: {'userId': rating.userId},
                        );
                      },
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor:
                            context.surfaceColor.withValues(alpha: 0.2),
                        child: Text(
                          rating.userName[0].toUpperCase(),
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                AppRouter.userProfileRoute,
                                arguments: {'userId': rating.userId},
                              );
                            },
                            child: Text(
                              rating.userName,
                              style: TextStyle(
                                color: context.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            _formatDate(rating.createdAt),
                            style: TextStyle(
                              color:
                                  context.textSecondary.withValues(alpha: 0.5),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: List.generate(5, (index) {
                        return Icon(
                          index < rating.rating
                              ? Icons.star
                              : Icons.star_border,
                          size: 16,
                          color: context.warningColor,
                        );
                      }),
                    ),
                  ],
                ),
                if (rating.review != null && rating.review!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    rating.review!,
                    style: TextStyle(
                      color: context.textPrimary.withValues(alpha: 0.8),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnlockButton() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                context.surfaceColor.withValues(alpha: 0.7),
                context.surfaceColor.withValues(alpha: 0.9),
              ],
            ),
            border: Border(
              top: BorderSide(
                  color: context.dividerColor.withValues(alpha: 0.2)),
            ),
          ),
          child: SafeArea(
            top: false,
            child:
                _hasUnlocked ? _buildViewPDFButton() : _buildPurchaseButton(),
          ),
        ),
      ),
    );
  }

  Widget _buildViewPDFButton() {
    return ElevatedButton(
      onPressed: _viewPDF,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.successColor,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 0,
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.picture_as_pdf, size: 24),
          SizedBox(width: 12),
          Text(
            'View PDF',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(width: 8),
          Icon(Icons.check_circle, size: 20),
        ],
      ),
    );
  }

  Widget _buildPurchaseButton() {
    return Row(
      children: [
        // Price
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Price',
              style: TextStyle(
                color: context.textSecondary.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
            Row(
              children: [
                Icon(Icons.stars, color: context.warningColor, size: 20),
                const SizedBox(width: 6),
                Text(
                  '${widget.note.priceLP} LP',
                  style: TextStyle(
                    color: context.warningColor,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(width: 20),

        // Unlock Button
        Expanded(
          child: ElevatedButton(
            onPressed: _isUnlocking ? null : _unlockNote,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.infoColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _isUnlocking
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation(context.onPrimaryColor),
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_open, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Unlock Note',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPurchaseDialog(int currentBalance) {
    return AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Confirm Purchase',
        style: TextStyle(color: context.textPrimary),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Note: ${widget.note.title}',
            style: TextStyle(
                color: context.textPrimary, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Price:',
                  style: TextStyle(
                      color: context.textSecondary.withValues(alpha: 0.7))),
              Row(
                children: [
                  Icon(Icons.stars, color: context.warningColor, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${widget.note.priceLP} LP',
                    style: TextStyle(
                        color: context.warningColor,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Your Balance:',
                  style: TextStyle(
                      color: context.textSecondary.withValues(alpha: 0.7))),
              Row(
                children: [
                  Icon(Icons.stars, color: context.warningColor, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '$currentBalance LP',
                    style: TextStyle(
                        color: context.textPrimary,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          Divider(color: context.dividerColor, height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('After Purchase:',
                  style: TextStyle(
                      color: context.textSecondary.withValues(alpha: 0.7))),
              Row(
                children: [
                  Icon(Icons.stars, color: AppTheme.successColor, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${currentBalance - widget.note.priceLP} LP',
                    style: TextStyle(
                        color: AppTheme.successColor,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('Cancel',
              style: TextStyle(
                  color: context.textSecondary.withValues(alpha: 0.6))),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.infoColor,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Purchase'),
        ),
      ],
    );
  }

  Widget _buildReportDialog() {
    String? selectedReason;
    final reasons = [
      'Inappropriate Content',
      'Plagiarism',
      'Low Quality',
      'Misleading Information',
      'Spam',
      'Copyright Violation',
      'Other',
    ];

    return StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          backgroundColor: context.surfaceColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Report Note',
            style: TextStyle(color: context.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Why are you reporting this note?',
                style: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.7)),
              ),
              const SizedBox(height: 16),
              ...reasons.map((reason) {
                final isSelected = selectedReason == reason;
                return InkWell(
                  onTap: () {
                    setState(() => selectedReason = reason);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.errorColor.withValues(alpha: 0.2)
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.errorColor
                            : context.dividerColor.withValues(alpha: 0.2),
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.errorColor
                                  : context.dividerColor.withValues(alpha: 0.5),
                              width: 2,
                            ),
                          ),
                          child: isSelected
                              ? Center(
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.errorColor,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            reason,
                            style: TextStyle(
                              color: isSelected
                                  ? context.textPrimary
                                  : context.textPrimary.withValues(alpha: 0.9),
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: Text(
                'Cancel',
                style: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.6)),
              ),
            ),
            ElevatedButton(
              onPressed: selectedReason == null
                  ? null
                  : () => Navigator.of(context).pop(selectedReason),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                disabledBackgroundColor: context.dividerColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Submit Report'),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else {
      return '${(difference.inDays / 365).floor()}y ago';
    }
  }
}
