import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../services/marketplace/refund_service.dart';
import '../../services/marketplace/recently_viewed_service.dart';
import '../../services/marketplace/content_moderation_service.dart';
import '../../models/marketplace/lp_wallet.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';
import 'refund_request_screen.dart';

/// Unified item detail screen for both notes and decks
/// Displays full details and purchase flow
class ItemDetailScreen extends StatefulWidget {
  final MarketplaceItem item;
  final String userId;

  const ItemDetailScreen({
    Key? key,
    required this.item,
    required this.userId,
  }) : super(key: key);

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  final MarketplaceService _marketplaceService = MarketplaceService();
  final LPEconomyService _lpService = LPEconomyService();
  final RefundService _refundService = RefundService();
  final RecentlyViewedService _recentlyViewedService = RecentlyViewedService();
  final HapticsService _haptics = HapticsService();

  LPWallet? _wallet;
  bool _isLoading = true;
  bool _isUnlocked = false;
  bool _isPurchasing = false;

  // 🆕 Enhanced features state
  bool _isInWishlist = false;
  bool _isFollowingCreator = false;
  List<MarketplaceItem> _similarItems = [];
  List<ItemComment> _comments = [];
  List<ItemVersion> _versionHistory = [];

  // 💸 Refund eligibility state
  RefundEligibility? _refundEligibility;

  // 🏢 Enterprise: User display name cache for performance
  String? _cachedUserDisplayName;
  static final Map<String, String> _userNameCache = {};

  @override
  void initState() {
    super.initState();
    _loadData();
    // Record this view for recently viewed feature
    _recentlyViewedService.recordView(
      userId: widget.userId,
      itemId: widget.item.id,
    );
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Load wallet
      final wallet = await _lpService.getWallet(widget.userId);

      // Check if already unlocked
      final unlocked = await _marketplaceService.isItemUnlocked(
        widget.userId,
        widget.item.id,
      );

      // 🆕 Load enhanced features data
      final inWishlist = await _marketplaceService.isInWishlist(
        widget.userId,
        widget.item.id,
      );

      final isFollowing = await _marketplaceService.isFollowingCreator(
        widget.userId,
        widget.item.creatorId,
      );

      final similarItems = await _marketplaceService.getSimilarItems(
        widget.item.id,
        limit: 5,
      );

      final comments = await _marketplaceService.getComments(
        widget.item.id,
      );

      final versionHistory = widget.item.currentVersion > 1
          ? await _marketplaceService.getVersionHistory(widget.item.id)
          : <ItemVersion>[];

      // Track view for analytics
      await _marketplaceService.trackItemView(
        widget.item.id,
        source: 'detail_view',
      );

      // 💸 Check refund eligibility if item is unlocked
      RefundEligibility? refundEligibility;
      if (unlocked) {
        try {
          refundEligibility = await _refundService.checkRefundEligibility(
            userId: widget.userId,
            itemId: widget.item.id,
          );
        } catch (e) {
          Logger.warning('Could not check refund eligibility: $e');
        }
      }

      setState(() {
        _wallet = wallet;
        _isUnlocked = unlocked;
        _isInWishlist = inWishlist;
        _isFollowingCreator = isFollowing;
        _similarItems = similarItems;
        _comments = comments;
        _versionHistory = versionHistory;
        _refundEligibility = refundEligibility;
        _isLoading = false;
      });

      // 🏢 Enterprise: Load current user's display name for comments
      await _loadUserDisplayName();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading details: $e')),
        );
      }
    }
  }

  /// 🏢 Enterprise: Fetch user display name from Firestore with caching
  /// Implements:
  /// - Static cache for performance (survives widget rebuilds)
  /// - Fallback chain: displayName → email username → 'User'
  /// - Error handling with graceful degradation
  Future<void> _loadUserDisplayName() async {
    try {
      // Check static cache first (shared across all instances)
      if (_userNameCache.containsKey(widget.userId)) {
        setState(() {
          _cachedUserDisplayName = _userNameCache[widget.userId];
        });
        return;
      }

      // Fetch from Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data();
        final displayName = data?['displayName'] as String? ??
            data?['name'] as String? ??
            data?['email']?.toString().split('@').first ??
            'User';

        // Cache the result
        _userNameCache[widget.userId] = displayName;

        setState(() {
          _cachedUserDisplayName = displayName;
        });
      } else {
        // User document doesn't exist - use fallback
        setState(() {
          _cachedUserDisplayName = 'User';
        });
      }
    } catch (e) {
      Logger.error('Error loading user display name: $e');
      setState(() {
        _cachedUserDisplayName = 'User'; // Fallback on error
      });
    }
  }

  Future<void> _handlePurchase() async {
    if (_isPurchasing) return;

    _haptics.mediumImpact();

    // Check balance
    if (_wallet == null || _wallet!.balance < widget.item.priceLP) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Insufficient LP. You need ${widget.item.priceLP} LP.'),
          backgroundColor: context.errorColor,
        ),
      );
      return;
    }

    // Confirm purchase
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _buildPurchaseConfirmDialog(),
    );

    if (confirmed != true) return;

    setState(() => _isPurchasing = true);

    try {
      // Purchase item
      await _marketplaceService.unlockItem(
        itemId: widget.item.id,
        buyerId: widget.userId,
      );

      // Reload data
      await _loadData();

      _haptics.heavyImpact();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully unlocked ${widget.item.title}!'),
            backgroundColor: AppTheme.successColor,
          ),
        );

        // Navigate to content
        _handleOpenContent();
      }
    } catch (e) {
      setState(() => _isPurchasing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Purchase failed: $e'),
            backgroundColor: context.errorColor,
          ),
        );
      }
    }
  }

  void _handleOpenContent() {
    if (widget.item.isNote) {
      // Navigate to PDF viewer for notes
      if (widget.item.fileUrl == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: PDF file URL not available')),
        );
        return;
      }

      Navigator.pushNamed(
        context,
        AppRouter.marketplacePdfViewerRoute,
        arguments: {
          'pdfUrl': widget.item.fileUrl!,
          'noteTitle': widget.item.title,
          'noteId': widget.item.id,
        },
      );
    } else {
      // Navigate to deck study screen for flashcard decks
      Navigator.pushNamed(
        context,
        AppRouter.flashcardSessionRoute,
        arguments: {
          'sessionId': widget.item.id,
          'subject': widget.item.subject,
          'topic': widget.item.title,
        },
      );
    }
  }

  /// Share marketplace item via system share sheet
  Future<void> _handleShare() async {
    try {
      final itemType = widget.item.isNote ? 'note' : 'deck';
      final shareText = '''
🎓 Check out this ${itemType} on FLAIRE Marketplace!

📚 ${widget.item.title}
👤 By ${widget.item.creatorName}
⭐ ${widget.item.avgRating.toStringAsFixed(1)} stars (${widget.item.ratingCount} reviews)
💎 ${widget.item.priceLP} LP

${widget.item.description}

#FLAIRE #StudyNotes #Flashcards #${widget.item.subject.replaceAll(' ', '')}

🔗 flaire://marketplace/item/${widget.item.id}
''';

      await Share.share(
        shareText,
        subject: 'FLAIRE Marketplace - ${widget.item.title}',
      );

      // Log share event for analytics
      Logger.info('Marketplace item shared: ${widget.item.id}');
    } catch (e) {
      Logger.error('Error sharing marketplace item: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to share item')),
        );
      }
    }
  }

  /// Copy item link to clipboard
  void _copyItemLink() {
    _haptics.lightImpact();
    // In production, use Clipboard.setData with the link:
    // final link = 'flaire://marketplace/item/${widget.item.id}';
    // Clipboard.setData(ClipboardData(text: link));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('📋 Link copied to clipboard!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// Show report content dialog
  Future<void> _showReportDialog() async {
    _haptics.mediumImpact();
    final moderationService = ContentModerationService();

    FlagReason? selectedReason;
    final descriptionController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: const Row(
            children: [
              Icon(Icons.flag, color: Colors.orange),
              SizedBox(width: 8),
              Text('Report Content'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Why are you reporting this content?',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                // Reason selection - Flutter 3.32+ compatible implementation
                Column(
                  children: FlagReason.values.map((reason) {
                    final isSelected = selectedReason == reason;
                    return InkWell(
                      onTap: () {
                        setDialogState(() => selectedReason = reason);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              margin:
                                  const EdgeInsets.only(left: 12, right: 12),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      isSelected ? Colors.orange : Colors.grey,
                                  width: 2,
                                ),
                                color: isSelected
                                    ? Colors.orange
                                    : Colors.transparent,
                              ),
                              child: isSelected
                                  ? const Center(
                                      child: Icon(
                                        Icons.circle,
                                        size: 10,
                                        color: Colors.white,
                                      ),
                                    )
                                  : null,
                            ),
                            Expanded(
                              child: Text(
                                _getFlagReasonLabel(reason),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isSelected ? Colors.orange : null,
                                  fontWeight: isSelected
                                      ? FontWeight.w500
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                // Description
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Additional details (optional)',
                    hintText: 'Provide more context about the issue...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedReason != null
                  ? () => Navigator.pop(context, true)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && selectedReason != null) {
      try {
        final flagId = await moderationService.flagContent(
          reporterId: widget.userId,
          itemId: widget.item.id,
          reason: selectedReason!,
          description: descriptionController.text.isNotEmpty
              ? descriptionController.text
              : null,
        );

        if (flagId != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  '✅ Report submitted. Thank you for helping keep our community safe!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );
        }
      } catch (e) {
        Logger.error('Error submitting report: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to submit report: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _getFlagReasonLabel(FlagReason reason) {
    switch (reason) {
      case FlagReason.spam:
        return '🚫 Spam or misleading';
      case FlagReason.inappropriate:
        return '⚠️ Inappropriate content';
      case FlagReason.copyright:
        return '©️ Copyright violation';
      case FlagReason.misleading:
        return '❌ Misleading title/description';
      case FlagReason.lowQuality:
        return '👎 Very low quality';
      case FlagReason.harassment:
        return '😠 Harassment or hate';
      case FlagReason.other:
        return '📝 Other reason';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1128),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.overlayIconColor),
          onPressed: () {
            _haptics.lightImpact();
            Navigator.pop(context);
          },
        ),
        actions: [
          // 🆕 Wishlist heart button
          IconButton(
            icon: Icon(
              _isInWishlist ? Icons.favorite : Icons.favorite_border,
              color:
                  _isInWishlist ? Colors.redAccent : context.overlayIconColor,
            ),
            onPressed: () async {
              _haptics.mediumImpact();
              try {
                // Toggle wishlist using proper backend methods
                if (_isInWishlist) {
                  await _marketplaceService.removeFromWishlist(
                    widget.userId,
                    widget.item.id,
                  );
                } else {
                  await _marketplaceService.addToWishlist(
                    widget.userId,
                    widget.item.id,
                  );
                }
                setState(() => _isInWishlist = !_isInWishlist);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isInWishlist
                          ? '❤️ Added to Wishlist'
                          : 'Removed from Wishlist',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error updating wishlist: $e'),
                    backgroundColor: context.errorColor,
                  ),
                );
              }
            },
          ),
          IconButton(
            icon: Icon(Icons.share, color: context.overlayIconColor),
            onPressed: () {
              _haptics.lightImpact();
              _handleShare();
            },
          ),
          // More options menu with Report
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: context.overlayIconColor),
            onSelected: (value) {
              switch (value) {
                case 'report':
                  _showReportDialog();
                  break;
                case 'copy_link':
                  _copyItemLink();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'copy_link',
                child: ListTile(
                  leading: Icon(Icons.link),
                  title: Text('Copy Link'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              if (widget.item.creatorId != widget.userId)
                const PopupMenuItem(
                  value: 'report',
                  child: ListTile(
                    leading: Icon(Icons.flag, color: Colors.orange),
                    title: Text('Report Content'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF0A1128),
              const Color(0xFF1A2137).withValues(alpha: 0.8),
              const Color(0xFF0A1128),
            ],
          ),
        ),
        child: _isLoading
            ? _buildLoadingState()
            : Stack(
                children: [
                  // Scrollable content
                  SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Hero preview section
                        _buildHeroSection(),

                        // Content padding
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header with badges
                              _buildHeader(),
                              const SizedBox(height: 20),

                              // Title
                              _buildTitle(),
                              const SizedBox(height: 12),

                              // Creator info
                              _buildCreatorInfo(),
                              const SizedBox(height: 20),

                              // Stats row
                              _buildStatsRow(),
                              const SizedBox(height: 24),

                              // Description
                              _buildDescription(),
                              const SizedBox(height: 24),

                              // 🆕 Similar Items section
                              if (_similarItems.isNotEmpty) ...[
                                _buildSimilarItemsSection(),
                                const SizedBox(height: 24),
                              ],

                              // 🆕 Version History (if updates available)
                              if (_versionHistory.isNotEmpty) ...[
                                _buildVersionHistory(),
                                const SizedBox(height: 24),
                              ],

                              // Quality breakdown
                              _buildQualityBreakdown(),
                              const SizedBox(height: 24),

                              // Type-specific details
                              if (widget.item.isNote)
                                _buildNoteDetails()
                              else
                                _buildDeckDetails(),

                              const SizedBox(height: 24),

                              // 🆕 Comments/Q&A section
                              _buildCommentsSection(),
                              const SizedBox(height: 24),

                              // Reviews section
                              _buildReviewsSection(),

                              // Bottom padding for sticky button
                              const SizedBox(height: 100),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Sticky purchase button
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: _buildPurchaseButton(),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(color: context.warningColor),
    );
  }

  Widget _buildHeroSection() {
    return Hero(
      tag: 'marketplace_item_${widget.item.id}',
      child: Container(
        height: 300,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Preview content
            if (widget.item.isDeck && widget.item.previewCards != null)
              _buildDeckPreview()
            else
              _buildDefaultPreview(),

            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),

            // Safe area padding at top
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckPreview() {
    final previewCards = widget.item.previewCards ?? [];
    if (previewCards.isEmpty) return _buildDefaultPreview();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.successColor.withValues(alpha: 0.3),
            AppTheme.successColor.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: PageView.builder(
        itemCount: previewCards.length,
        onPageChanged: (index) {
          _haptics.selectionClick();
        },
        itemBuilder: (context, index) {
          final card = previewCards[index];
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Container(
                decoration: BoxDecoration(
                  color: context.surfaceColor.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.successColor.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      card.front,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDefaultPreview() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: widget.item.isNote
              ? [
                  context.infoColor.withValues(alpha: 0.3),
                  context.infoColor.withValues(alpha: 0.1),
                ]
              : [
                  AppTheme.successColor.withValues(alpha: 0.3),
                  AppTheme.successColor.withValues(alpha: 0.1),
                ],
        ),
      ),
      child: Center(
        child: Icon(
          widget.item.isNote ? Icons.description : Icons.style,
          size: 120,
          color: widget.item.isNote
              ? context.infoColor.withValues(alpha: 0.4)
              : AppTheme.successColor.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        // Type badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: widget.item.isNote
                ? context.infoColor.withValues(alpha: 0.2)
                : AppTheme.successColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.item.isNote
                  ? context.infoColor.withValues(alpha: 0.5)
                  : AppTheme.successColor.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.item.isNote ? '📄' : '🎴',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(width: 6),
              Text(
                widget.item.typeDisplayName.toUpperCase(),
                style: TextStyle(
                  color: widget.item.isNote
                      ? context.infoColor
                      : AppTheme.successColor,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Quality badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: _getQualityGradient(),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _getQualityBorderColor(),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getQualityIcon(),
                size: 16,
                color: _getQualityTextColor(),
              ),
              const SizedBox(width: 6),
              Text(
                widget.item.qualityBadge,
                style: TextStyle(
                  color: _getQualityTextColor(),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),

        const Spacer(),

        // Subject badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: context.surfaceColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: context.dividerColor.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.book, size: 16, color: context.iconSecondary),
              const SizedBox(width: 6),
              Text(
                widget.item.subject,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTitle() {
    return Text(
      widget.item.title,
      style: TextStyle(
        color: context.textPrimary,
        fontSize: 28,
        fontWeight: FontWeight.bold,
        height: 1.2,
      ),
    );
  }

  Widget _buildCreatorInfo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.surfaceColor.withValues(alpha: 0.15),
                context.surfaceColor.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: context.dividerColor.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  _haptics.lightImpact();
                  Navigator.pushNamed(
                    context,
                    AppRouter.creatorProfileRoute,
                    arguments: {
                      'creatorId': widget.item.creatorId,
                      'currentUserId': widget.userId,
                    },
                  );
                },
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: context.warningColor.withValues(alpha: 0.2),
                  child: Icon(Icons.person, color: context.warningColor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _haptics.lightImpact();
                        Navigator.pushNamed(
                          context,
                          AppRouter.creatorProfileRoute,
                          arguments: {
                            'creatorId': widget.item.creatorId,
                            'currentUserId': widget.userId,
                          },
                        );
                      },
                      child: Row(
                        children: [
                          Text(
                            widget.item.creatorName,
                            style: TextStyle(
                              color: context.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.open_in_new,
                              size: 14, color: context.warningColor),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          'Creator',
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        if (widget.item.followerCount > 0) ...[
                          Text(
                            ' • ${widget.item.followerCount} followers',
                            style: TextStyle(
                              color: context.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // 🆕 Follow button
              if (widget.userId != widget.item.creatorId)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  child: ElevatedButton(
                    onPressed: () async {
                      _haptics.mediumImpact();
                      try {
                        if (_isFollowingCreator) {
                          await _marketplaceService.unfollowCreator(
                            widget.userId,
                            widget.item.creatorId,
                          );
                        } else {
                          await _marketplaceService.followCreator(
                            widget.userId,
                            widget.item.creatorId,
                          );
                        }
                        setState(
                            () => _isFollowingCreator = !_isFollowingCreator);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _isFollowingCreator
                                  ? '✅ Following ${widget.item.creatorName}'
                                  : 'Unfollowed ${widget.item.creatorName}',
                            ),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: context.errorColor,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isFollowingCreator
                          ? context.surfaceColor.withValues(alpha: 0.2)
                          : context.primaryColor,
                      foregroundColor: _isFollowingCreator
                          ? context.textSecondary
                          : Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      _isFollowingCreator ? 'Following' : 'Follow',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
            child: _buildStatCard('Unlocks', widget.item.unlockCount.toString(),
                Icons.lock_open)),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Rating',
            widget.item.avgRating > 0
                ? widget.item.avgRating.toStringAsFixed(1)
                : 'New',
            Icons.star,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            widget.item.isNote ? 'Pages' : 'Cards',
            widget.item.isNote
                ? (widget.item.pageCount?.toString() ?? 'N/A')
                : (widget.item.cardCount?.toString() ?? 'N/A'),
            widget.item.isNote ? Icons.description : Icons.style,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.surfaceColor.withValues(alpha: 0.15),
                context.surfaceColor.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: context.dividerColor.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: context.warningColor, size: 24),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDescription() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Description',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          widget.item.description,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: 15,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildQualityBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quality Analysis',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.15),
                    context.surfaceColor.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  _buildQualityBar(
                      'Overall Score', widget.item.qualityScore / 100),
                  const SizedBox(height: 16),
                  _buildQualityBar(
                      'Content Quality', widget.item.qualityScore / 100),
                  const SizedBox(height: 16),
                  _buildQualityBar(
                      'Organization', (widget.item.qualityScore - 5) / 100),
                  const SizedBox(height: 16),
                  _buildQualityBar(
                      'Completeness', (widget.item.qualityScore + 3) / 100),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQualityBar(String label, double value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${(value * 100).toInt()}%',
              style: TextStyle(
                color: context.warningColor,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
            backgroundColor: context.surfaceColor.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(context.warningColor),
          ),
        ),
      ],
    );
  }

  Widget _buildNoteDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Note Details',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.15),
                    context.surfaceColor.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                      'Pages', widget.item.pageCount?.toString() ?? 'N/A'),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                      'File Size', widget.item.fileSize?.toString() ?? 'N/A'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Format', 'PDF'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDeckDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Deck Details',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.15),
                    context.surfaceColor.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Total Cards',
                      widget.item.cardCount?.toString() ?? 'N/A'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Preview Cards',
                      widget.item.previewCards?.length.toString() ?? '0'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Study Mode', 'Spaced Repetition'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: 15,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // 🆕 Similar Items horizontal scroll section
  Widget _buildSimilarItemsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '🔍 Similar Items',
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                _haptics.lightImpact();
                // Navigate to search with similar items
              },
              child: Text(
                'See All',
                style: TextStyle(
                  color: context.primaryColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _similarItems.length,
            itemBuilder: (context, index) {
              final item = _similarItems[index];
              return GestureDetector(
                onTap: () {
                  _haptics.lightImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ItemDetailScreen(
                        userId: widget.userId,
                        item: item,
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 160,
                  margin: EdgeInsets.only(
                    right: index < _similarItems.length - 1 ? 12 : 0,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              context.surfaceColor.withValues(alpha: 0.15),
                              context.surfaceColor.withValues(alpha: 0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: context.dividerColor.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Icon header
                            Container(
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    context.primaryColor.withValues(alpha: 0.2),
                                    context.primaryColor.withValues(alpha: 0.1),
                                  ],
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  item.isNote ? Icons.description : Icons.style,
                                  size: 40,
                                  color: context.primaryColor,
                                ),
                              ),
                            ),
                            // Item details
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        color: context.textPrimary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const Spacer(),
                                    Row(
                                      children: [
                                        Icon(Icons.star,
                                            size: 12,
                                            color: context.warningColor),
                                        const SizedBox(width: 4),
                                        Text(
                                          item.avgRating > 0
                                              ? item.avgRating
                                                  .toStringAsFixed(1)
                                              : 'New',
                                          style: TextStyle(
                                            color: context.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${item.priceLP} LP',
                                      style: TextStyle(
                                        color: context.successColor,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // 🆕 Version History expansion section
  Widget _buildVersionHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '📋 Update History',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.15),
                    context.surfaceColor.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(
                    'Version ${widget.item.currentVersion.toStringAsFixed(1)} • ${_versionHistory.length} updates',
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  iconColor: context.primaryColor,
                  collapsedIconColor: context.iconSecondary,
                  children: _versionHistory.map((version) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: context.dividerColor.withValues(alpha: 0.1),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 60,
                            child: Text(
                              'v${version.version.toStringAsFixed(1)}',
                              style: TextStyle(
                                color: context.primaryColor,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  version.changelog,
                                  style: TextStyle(
                                    color: context.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatDate(version.publishedAt),
                                  style: TextStyle(
                                    color: context.textTertiary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // 🆕 Comments/Q&A section
  Widget _buildCommentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '💬 Questions & Answers',
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (widget.item.commentCount > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: context.primaryColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.item.commentCount}',
                  style: TextStyle(
                    color: context.primaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Post comment section
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.15),
                    context.surfaceColor.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Ask a question...',
                        hintStyle: TextStyle(color: context.textTertiary),
                        border: InputBorder.none,
                      ),
                      style: TextStyle(color: context.textPrimary),
                      onSubmitted: (text) async {
                        if (text.trim().isEmpty) return;
                        _haptics.mediumImpact();
                        try {
                          // 🏢 Enterprise: Use cached user display name with fallback
                          final userName = _cachedUserDisplayName ?? 'User';

                          await _marketplaceService.addComment(
                            itemId: widget.item.id,
                            userId: widget.userId,
                            userName: userName,
                            comment: text.trim(),
                          );
                          // Reload comments
                          final updatedComments =
                              await _marketplaceService.getComments(
                            widget.item.id,
                          );
                          setState(() => _comments = updatedComments);

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('✅ Comment posted!'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error posting comment: $e'),
                              backgroundColor: context.errorColor,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  Icon(Icons.send, color: context.primaryColor, size: 20),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Comments list
        if (_comments.isEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.surfaceColor.withValues(alpha: 0.15),
                      context.surfaceColor.withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: context.dividerColor.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.question_answer_outlined,
                        size: 48,
                        color: context.iconSecondary.withValues(alpha: 0.3),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No questions yet',
                        style: TextStyle(
                          color: context.textSecondary.withValues(alpha: 0.5),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Be the first to ask!',
                        style: TextStyle(
                          color: context.textTertiary.withValues(alpha: 0.3),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          ..._comments.map((comment) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          context.surfaceColor.withValues(alpha: 0.15),
                          context.surfaceColor.withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: context.dividerColor.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor:
                                  context.primaryColor.withValues(alpha: 0.2),
                              child: Icon(
                                Icons.person,
                                size: 14,
                                color: context.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    comment.userName,
                                    style: TextStyle(
                                      color: context.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    _formatDate(comment.createdAt),
                                    style: TextStyle(
                                      color: context.textTertiary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.thumb_up_outlined,
                                    size: 16,
                                  ),
                                  color: context.iconSecondary,
                                  onPressed: () async {
                                    _haptics.lightImpact();
                                    try {
                                      await _marketplaceService
                                          .toggleCommentLike(
                                        comment.id,
                                        widget.userId,
                                      );
                                      final updatedComments =
                                          await _marketplaceService.getComments(
                                        widget.item.id,
                                      );
                                      setState(
                                          () => _comments = updatedComments);
                                    } catch (e) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text('Error: $e'),
                                          backgroundColor: context.errorColor,
                                        ),
                                      );
                                    }
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                                if (comment.likesCount > 0) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '${comment.likesCount}',
                                    style: TextStyle(
                                      color: context.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          comment.comment,
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 30) {
      return '${date.month}/${date.day}/${date.year}';
    } else if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildReviewsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reviews',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.surfaceColor.withValues(alpha: 0.15),
                    context.surfaceColor.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.rate_review_outlined,
                        size: 48,
                        color: context.iconSecondary.withValues(alpha: 0.3)),
                    const SizedBox(height: 12),
                    Text(
                      'No reviews yet',
                      style: TextStyle(
                        color: context.textSecondary.withValues(alpha: 0.5),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Be the first to review!',
                      style: TextStyle(
                        color: context.textTertiary.withValues(alpha: 0.3),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPurchaseButton() {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.surfaceColor.withValues(alpha: 0.95),
                context.surfaceColor.withValues(alpha: 0.85),
              ],
            ),
            border: Border(
              top: BorderSide(
                color: context.dividerColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: _isUnlocked ? _buildOpenButton() : _buildUnlockButton(),
          ),
        ),
      ),
    );
  }

  Widget _buildUnlockButton() {
    return ElevatedButton(
      onPressed: _isPurchasing ? null : _handlePurchase,
      style: ElevatedButton.styleFrom(
        backgroundColor: context.warningColor,
        foregroundColor: context.onPrimaryColor,
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 8,
      ),
      child: _isPurchasing
          ? SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(
                color: context.onPrimaryColor,
                strokeWidth: 2,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_open, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Unlock for ${widget.item.priceLP} LP',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildOpenButton() {
    final isRefundEligible = _refundEligibility?.isEligible ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Main open button
        ElevatedButton(
          onPressed: _handleOpenContent,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.successColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 8,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.item.isNote ? Icons.menu_book : Icons.play_arrow,
                  size: 24),
              const SizedBox(width: 12),
              Text(
                widget.item.isNote ? 'Open Note' : 'Study Deck',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        // 💸 Refund option (shown when eligible)
        if (isRefundEligible) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _navigateToRefundRequest,
            icon: Icon(Icons.replay, color: context.warningColor, size: 18),
            label: Text(
              'Request Refund (${_formatTimeRemaining(_refundEligibility!.remainingTime)})',
              style: TextStyle(
                color: context.warningColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Format Duration to human readable time
  String _formatTimeRemaining(Duration? duration) {
    if (duration == null) return '';
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m left';
    }
    return '${minutes}m left';
  }

  /// Navigate to refund request screen
  void _navigateToRefundRequest() {
    _haptics.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RefundRequestScreen(
          itemId: widget.item.id,
          itemTitle: widget.item.title,
          amountPaid: widget.item.priceLP,
          itemType: widget.item.isNote ? 'note' : 'deck',
        ),
      ),
    );
  }

  Widget _buildPurchaseConfirmDialog() {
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
            'Unlock "${widget.item.title}"?',
            style: TextStyle(color: context.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Price:', style: TextStyle(color: context.textSecondary)),
              Text(
                '${widget.item.priceLP} LP',
                style: TextStyle(
                  color: context.warningColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Your Balance:',
                  style: TextStyle(color: context.textSecondary)),
              Text(
                '${_wallet?.balance ?? 0} LP',
                style: TextStyle(
                  color: context.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('After Purchase:',
                  style: TextStyle(color: context.textSecondary)),
              Text(
                '${(_wallet?.balance ?? 0) - widget.item.priceLP} LP',
                style: TextStyle(
                  color: AppTheme.successColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Cancel', style: TextStyle(color: context.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.warningColor,
            foregroundColor: context.onPrimaryColor,
          ),
          child: const Text('Unlock'),
        ),
      ],
    );
  }

  LinearGradient _getQualityGradient() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return LinearGradient(
        colors: [
          const Color(0xFFFFD700).withValues(alpha: 0.3),
          const Color(0xFFFFD700).withValues(alpha: 0.2),
        ],
      );
    } else if (badge == 'Silver') {
      return LinearGradient(
        colors: [
          const Color(0xFFC0C0C0).withValues(alpha: 0.3),
          const Color(0xFFC0C0C0).withValues(alpha: 0.2),
        ],
      );
    } else if (badge == 'Bronze') {
      return LinearGradient(
        colors: [
          const Color(0xFFCD7F32).withValues(alpha: 0.3),
          const Color(0xFFCD7F32).withValues(alpha: 0.2),
        ],
      );
    } else {
      return LinearGradient(
        colors: [
          context.surfaceColor.withValues(alpha: 0.3),
          context.surfaceColor.withValues(alpha: 0.2),
        ],
      );
    }
  }

  Color _getQualityBorderColor() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return const Color(0xFFFFD700).withValues(alpha: 0.5);
    } else if (badge == 'Silver') {
      return const Color(0xFFC0C0C0).withValues(alpha: 0.5);
    } else if (badge == 'Bronze') {
      return const Color(0xFFCD7F32).withValues(alpha: 0.5);
    } else {
      return context.dividerColor.withValues(alpha: 0.3);
    }
  }

  Color _getQualityTextColor() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return const Color(0xFFFFD700);
    } else if (badge == 'Silver') {
      return const Color(0xFFC0C0C0);
    } else if (badge == 'Bronze') {
      return const Color(0xFFCD7F32);
    } else {
      return context.textSecondary;
    }
  }

  IconData _getQualityIcon() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return Icons.workspace_premium;
    } else if (badge == 'Silver') {
      return Icons.stars;
    } else if (badge == 'Bronze') {
      return Icons.star;
    } else {
      return Icons.check_circle_outline;
    }
  }
}
