import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../providers/auth_provider.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../navigation/app_router.dart';

/// Enhanced item preview screen showing content samples before purchase
class ItemPreviewScreen extends StatefulWidget {
  final MarketplaceItem item;

  const ItemPreviewScreen({
    super.key,
    required this.item,
  });

  @override
  State<ItemPreviewScreen> createState() => _ItemPreviewScreenState();
}

class _ItemPreviewScreenState extends State<ItemPreviewScreen>
    with SingleTickerProviderStateMixin {
  final MarketplaceService _marketplaceService = MarketplaceService();
  late TabController _tabController;

  List<MarketplaceItem> _creatorOtherItems = [];
  List<MarketplaceItem> _relatedItems = [];
  bool _isLoadingCreatorItems = true;
  bool _isLoadingRelatedItems = true;
  bool _isPurchased = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    // Check if already purchased
    _checkPurchaseStatus(authProvider.user!.id);

    // Load creator's other items
    _loadCreatorItems();

    // Load related items
    _loadRelatedItems();
  }

  Future<void> _checkPurchaseStatus(String userId) async {
    try {
      final purchased = await _marketplaceService.hasUserPurchased(
        userId: userId,
        itemId: widget.item.id,
      );
      if (mounted) {
        setState(() => _isPurchased = purchased);
      }
    } catch (e) {
      // Ignore errors
    }
  }

  Future<void> _loadCreatorItems() async {
    setState(() => _isLoadingCreatorItems = true);
    try {
      final items = await _marketplaceService.getCreatorItems(
        creatorId: widget.item.creatorId,
        limit: 10,
      );

      // Exclude current item
      final otherItems = items.where((i) => i.id != widget.item.id).toList();

      if (mounted) {
        setState(() {
          _creatorOtherItems = otherItems;
          _isLoadingCreatorItems = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingCreatorItems = false);
      }
    }
  }

  Future<void> _loadRelatedItems() async {
    setState(() => _isLoadingRelatedItems = true);
    try {
      final items = await _marketplaceService.searchItems(
        query: widget.item.tags.isNotEmpty
            ? widget.item.tags.first
            : widget.item.title,
        limit: 10,
      );

      // Exclude current item
      final related = items.where((i) => i.id != widget.item.id).toList();

      if (mounted) {
        setState(() {
          _relatedItems = related;
          _isLoadingRelatedItems = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingRelatedItems = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Preview'),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          if (!_isPurchased)
            TextButton.icon(
              onPressed: _handlePurchase,
              icon: const Icon(Icons.shopping_cart, color: Colors.white),
              label: Text(
                '${widget.item.priceLP} LP',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview', icon: Icon(Icons.info_outline)),
            Tab(text: 'Content', icon: Icon(Icons.preview)),
            Tab(text: 'Creator', icon: Icon(Icons.person)),
            Tab(text: 'Related', icon: Icon(Icons.explore)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildContentTab(),
          _buildCreatorTab(),
          _buildRelatedTab(),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item title and type
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.item.title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildTypeBadge(),
            ],
          ),
          const SizedBox(height: 8),

          // Creator info
          Row(
            children: [
              const Icon(Icons.person, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                widget.item.creatorName,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(width: 16),
              Icon(Icons.star, size: 16, color: Colors.amber[700]),
              const SizedBox(width: 4),
              Text(
                widget.item.avgRating.toStringAsFixed(1),
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(width: 4),
              Text(
                '(${widget.item.ratingCount})',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Description
          const Text(
            'Description',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.item.description,
            style: const TextStyle(fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 24),

          // Stats cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.download,
                  label: 'Downloads',
                  value: widget.item.unlockCount.toString(),
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.favorite,
                  label: 'Wishlist',
                  value: widget.item.wishlistCount.toString(),
                  color: Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Tags
          if (widget.item.tags.isNotEmpty) ...[
            const Text(
              'Tags',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.item.tags.map((tag) {
                return Chip(
                  label: Text(tag),
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  labelStyle: const TextStyle(color: AppTheme.primaryColor),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
          ],

          // Item details
          const Text(
            'Details',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _buildDetailRow('Type', _getTypeText()),
          if (widget.item.pageCount != null)
            _buildDetailRow('Pages', widget.item.pageCount.toString()),
          if (widget.item.isDeck && widget.item.cardCount != null)
            _buildDetailRow('Cards', widget.item.cardCount.toString()),
          if (widget.item.fileSize != null)
            _buildDetailRow('Size', _formatFileSize(widget.item.fileSize!)),
          _buildDetailRow('Subject', widget.item.subject),
          const SizedBox(height: 32),

          // Purchase button
          if (!_isPurchased)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _handlePurchase,
                icon: const Icon(Icons.shopping_cart),
                label: Text(
                  'Purchase for ${widget.item.priceLP} LP',
                  style: const TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.successColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.check_circle, color: AppTheme.successColor),
                  SizedBox(width: 8),
                  Text(
                    'Already Purchased',
                    style: TextStyle(
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildContentTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Preview notice
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: Colors.blue),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'This is a limited preview. Purchase to access full content.',
                    style: TextStyle(color: Colors.blue),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Content preview based on type
          if (widget.item.isDeck)
            _buildDeckContentPreview()
          else
            _buildNoteContentPreview(),
        ],
      ),
    );
  }

  Widget _buildDeckContentPreview() {
    final previewCards = widget.item.previewCards ?? [];

    if (previewCards.isEmpty) {
      return _buildNoPreviewAvailable();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sample Flashcards (${previewCards.length} of ${widget.item.cardCount ?? "?"})',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...previewCards.asMap().entries.map((entry) {
          final index = entry.key;
          final card = entry.value;
          return _buildFlashcardPreview(card, index + 1);
        }),
      ],
    );
  }

  Widget _buildFlashcardPreview(FlashcardPreview card, int number) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card number
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Card $number',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Front
            const Text(
              'Front:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              card.front,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),

            // Back
            const Text(
              'Back:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              card.back,
              style: const TextStyle(fontSize: 16),
            ),

            // Hint if available
            if (card.hint != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb_outline,
                        size: 16, color: Colors.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hint: ${card.hint}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.amber[900],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Image if available
            if (card.imageUrl != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(
                  imageUrl: card.imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    height: 150,
                    color: Colors.grey[200],
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 150,
                    color: Colors.grey[300],
                    child: const Center(
                      child: Icon(Icons.broken_image, size: 48),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNoteContentPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Content Preview',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),

        // Preview image if available
        if (widget.item.previewUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: widget.item.previewUrl!,
              fit: BoxFit.cover,
              placeholder: (context, url) => const Center(
                child: CircularProgressIndicator(),
              ),
              errorWidget: (context, url, error) => _buildNoPreviewAvailable(),
            ),
          )
        else
          _buildNoPreviewAvailable(),

        const SizedBox(height: 24),

        // Item statistics
        const SizedBox(height: 24),
        const Text(
          'Statistics',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDetailRow('Views', widget.item.viewCount.toString()),
                _buildDetailRow(
                    'Downloads', widget.item.unlockCount.toString()),
                _buildDetailRow('Reviews', widget.item.ratingCount.toString()),
                _buildDetailRow('Rating',
                    '${widget.item.avgRating.toStringAsFixed(1)} / 5.0'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoPreviewAvailable() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.visibility_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Preview not available',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Purchase to access full content',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildCreatorTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Creator profile card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                    child: Text(
                      widget.item.creatorName[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.item.creatorName,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.star, size: 20, color: Colors.amber[700]),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.item.avgRating.toStringAsFixed(1)} average rating',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Other items by creator
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'More from this creator',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_creatorOtherItems.length > 3)
                TextButton(
                  onPressed: () {
                    // Navigate to creator profile/items
                  },
                  child: const Text('See All'),
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (_isLoadingCreatorItems)
            const Center(child: CircularProgressIndicator())
          else if (_creatorOtherItems.isEmpty)
            const Text(
              'No other items from this creator',
              style: TextStyle(color: Colors.grey),
            )
          else
            ..._creatorOtherItems.take(3).map((item) => _buildItemCard(item)),
        ],
      ),
    );
  }

  Widget _buildRelatedTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Related Items',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Based on tags and category',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          if (_isLoadingRelatedItems)
            const Center(child: CircularProgressIndicator())
          else if (_relatedItems.isEmpty)
            const Text(
              'No related items found',
              style: TextStyle(color: Colors.grey),
            )
          else
            ..._relatedItems.take(5).map((item) => _buildItemCard(item)),
        ],
      ),
    );
  }

  Widget _buildItemCard(MarketplaceItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            item.isDeck ? Icons.style : Icons.description,
            color: AppTheme.primaryColor,
          ),
        ),
        title: Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Row(
          children: [
            Icon(Icons.star, size: 14, color: Colors.amber[700]),
            const SizedBox(width: 4),
            Text('${item.avgRating.toStringAsFixed(1)}'),
            const SizedBox(width: 12),
            Text('${item.priceLP} LP'),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => _navigateToItem(item),
      ),
    );
  }

  Widget _buildTypeBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: widget.item.isDeck
            ? Colors.purple.withValues(alpha: 0.1)
            : Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        widget.item.isDeck ? 'FLASHCARDS' : 'NOTES',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: widget.item.isDeck ? Colors.purple : Colors.blue,
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _getTypeText() {
    if (widget.item.isDeck) return 'Flashcard Deck';
    return 'Study Notes';
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _handlePurchase() {
    Navigator.pushNamed(
      context,
      AppRouter.marketplaceItemDetailRoute,
      arguments: widget.item,
    );
  }

  void _navigateToItem(MarketplaceItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ItemPreviewScreen(item: item),
      ),
    );
  }
}
