import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../services/marketplace/algolia_search_service.dart';
import '../../services/marketplace/shopping_cart_service.dart';
import '../../services/marketplace/bundle_service.dart';
import '../../services/marketplace/advanced_filter_service.dart';
import '../../services/marketplace/recently_viewed_service.dart';
import '../../services/marketplace/featured_items_service.dart';
import '../../models/marketplace/lp_wallet.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marketplace/lp_balance_widget.dart';
import '../../widgets/marketplace/marketplace_item_card.dart';
import '../../l10n/app_localizations.dart';
import '../../navigation/app_router.dart';
import 'item_detail_screen.dart';
import 'publish_note_screen.dart';
import 'my_earnings_screen.dart';
import 'my_unlocked_notes_screen.dart';
import 'shopping_cart_screen.dart';
import 'bundle_detail_screen.dart';
import 'bundle_discovery_screen.dart';
import 'bundle_management_screen.dart';
import '../../widgets/marketplace/marketplace_skeleton.dart';
import '../../widgets/marketplace/marketplace_empty_states.dart';

/// Marketplace Home Screen
/// Browse and search for notes in the marketplace
class MarketplaceHomeScreen extends StatefulWidget {
  final String userId;

  const MarketplaceHomeScreen({
    Key? key,
    required this.userId,
  }) : super(key: key);

  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen>
    with SingleTickerProviderStateMixin {
  final MarketplaceService _marketplaceService = MarketplaceService();
  final LPEconomyService _lpService = LPEconomyService();
  final ShoppingCartService _cartService = ShoppingCartService();
  final BundleService _bundleService = BundleService();
  final RecentlyViewedService _recentlyViewedService = RecentlyViewedService();
  final FeaturedItemsService _featuredService = FeaturedItemsService();
  final HapticsService _haptics = HapticsService();

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce; // For real-time search debouncing

  // Updated to use MarketplaceItem (unified)
  List<MarketplaceItem> _items = [];
  List<MarketplaceItem> _trendingItems = [];
  List<MarketplaceItem> _recommendedItems =
      []; // 🆕 Personalized recommendations
  List<MarketplaceItem> _followedCreatorsItems =
      []; // 🆕 Followed creators feed
  List<MarketplaceCollection> _collections = []; // 🆕 Curated collections
  List<MarketplaceBundle> _bundles = []; // 🆕 Featured bundles
  List<MarketplaceItem> _recentlyViewed = []; // 🆕 Recently viewed items
  List<MarketplaceItem> _featuredItems = []; // 🆕 Featured/promoted items

  LPWallet? _wallet;
  int _cartItemCount = 0; // 🆕 Cart count for badge
  bool _isLoading = true;
  String? _error; // ✅ Store error message for persistent error state
  String _selectedSubject = 'All';
  String _sortBy = 'recent';
  MarketplaceFilters? _activeFilters; // 🆕 Advanced filter options

  // 🆕 Content type filter
  MarketplaceItemType?
      _contentTypeFilter; // null = All, note = Notes only, deck = Decks only

  final List<String> _subjects = [
    'All',
    'Mathematics',
    'Science',
    'History',
    'Literature',
    'Computer Science',
    'Physics',
    'Chemistry',
    'Biology',
    'Economics',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  /// Debounced search - triggers search after user stops typing
  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (query.isEmpty || query.length >= 2) {
        _search();
      }
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null; // ✅ Clear previous errors
    });

    try {
      // Load wallet
      final wallet = await _lpService.getWallet(widget.userId);

      // 🆕 Load cart count
      final cartCount = await _cartService.getCartCount(widget.userId);

      // Load trending items (unified)
      final trending = await _marketplaceService.getTrendingItems(
        typeFilter: _contentTypeFilter,
        limit: 5,
      );

      // 🆕 Load personalized recommendations
      final recommended =
          await _marketplaceService.getRecommendations(widget.userId);

      // 🆕 Load followed creators' activity
      final followedItems =
          await _marketplaceService.getFollowedCreatorsActivity(widget.userId);

      // 🆕 Load featured collections
      final collections = await _marketplaceService.getCollections(
        type: CollectionType.editorsPick,
      );

      // 🆕 Load featured bundles
      final bundles = await _bundleService.getFeaturedBundles(limit: 5);

      // 🆕 Load featured/promoted items
      final featured = await _featuredService.getHomepageFeatured(limit: 5);

      // 🆕 Load recently viewed items
      final recentlyViewed = await _recentlyViewedService.getRecentlyViewed(
        widget.userId,
        limit: 8,
      );

      // Load all items (unified)
      final items = await _marketplaceService.searchItems(
        typeFilter: _contentTypeFilter,
        limit: 50,
      );

      if (!mounted) return;
      setState(() {
        _wallet = wallet;
        _cartItemCount = cartCount;
        _trendingItems = trending;
        _recommendedItems = recommended;
        _followedCreatorsItems = followedItems;
        _collections = collections;
        _bundles = bundles;
        _featuredItems = featured;
        _recentlyViewed = recentlyViewed;
        _items = items;
        _isLoading = false;
        _error = null; // ✅ Clear any errors on successful load
      });

      // ✅ Show helpful message if marketplace is completely empty
      if (items.isEmpty && trending.isEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.white),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Marketplace is empty. Be the first to publish!',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.blue,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Publish',
              textColor: Colors.white,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PublishNoteScreen(),
                  ),
                );
              },
            ),
          ),
        );
      }
    } on FirebaseException catch (e) {
      // 🔧 IMPROVED: Better error messages for Firebase errors
      String errorMsg = 'Firebase error: ${e.message ?? e.code}';

      // Check if it's an index building error
      if (e.code == 'failed-precondition' ||
          e.message?.contains('index') == true ||
          e.message?.contains('building') == true) {
        errorMsg =
            '⏳ Database setup in progress\n\nThe marketplace is being prepared. This usually takes 5-10 minutes.\n\nPlease try again in a few minutes.';
      } else if (e.code == 'permission-denied') {
        errorMsg =
            '🔒 Permission denied\n\nPlease sign in again or check your account permissions.';
      } else if (e.code == 'unavailable') {
        errorMsg =
            '📡 Connection issue\n\nPlease check your internet connection and try again.';
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMsg; // ✅ Store error for display
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor:
                e.code == 'failed-precondition' ? Colors.orange : Colors.red,
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadData,
            ),
          ),
        );
      }
    } catch (e) {
      // 🔧 IMPROVED: More helpful error message with specific guidance
      String errorMessage = 'Error loading marketplace';
      String errorDetails = e.toString();

      // Parse common errors
      if (errorDetails.contains('permission-denied')) {
        errorMessage = 'Permission denied. Please sign in again.';
      } else if (errorDetails.contains('unavailable') ||
          errorDetails.contains('network')) {
        errorMessage = 'Network error. Please check your connection.';
      } else if (errorDetails.contains('not-found')) {
        errorMessage = 'Marketplace data not found. Try refreshing.';
      } else if (errorDetails.contains('index')) {
        errorMessage =
            'Database setup in progress. Please wait a moment and try again.';
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMessage; // ✅ Store error for display
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(errorMessage)),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: _loadData,
            ),
          ),
        );
      }
    }
  }

  Future<void> _search() async {
    _haptics.lightImpact();

    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null; // ✅ Clear errors when starting new search
    });

    try {
      // 🆕 Use Algolia search for better results when query is not empty
      final query = _searchController.text.trim();
      List<MarketplaceItem> items;

      if (query.isNotEmpty && query.length >= 2) {
        // Try Algolia search first for better relevance
        try {
          final algoliaService = AlgoliaSearchService();

          // Build Algolia filter string
          final filterParts = <String>[];
          if (_contentTypeFilter != null) {
            filterParts.add('type:${_contentTypeFilter!.name}');
          }
          if (_selectedSubject != 'All') {
            filterParts.add('subject:$_selectedSubject');
          }
          final filtersString =
              filterParts.isNotEmpty ? filterParts.join(' AND ') : null;

          final result = await algoliaService.searchItems(
            query: query,
            filters: filtersString,
            hitsPerPage: 50,
          );
          items = result.items;
        } catch (algoliaError) {
          // Fallback to regular search if Algolia fails
          items = await _marketplaceService.searchItems(
            query: query,
            typeFilter: _contentTypeFilter,
            subject: _selectedSubject == 'All' ? null : _selectedSubject,
            limit: 50,
          );
        }
      } else {
        // Use regular search for empty query or filters-only search
        items = await _marketplaceService.searchItems(
          query: query,
          typeFilter: _contentTypeFilter,
          subject: _selectedSubject == 'All' ? null : _selectedSubject,
          limit: 50,
        );
      }

      if (!mounted) return;
      setState(() {
        _items = _sortItems(items);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<MarketplaceItem> _sortItems(List<MarketplaceItem> items) {
    final sorted = List<MarketplaceItem>.from(items);

    switch (_sortBy) {
      case 'recent':
        sorted.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
        break;
      case 'popular':
        sorted.sort((a, b) => b.unlockCount.compareTo(a.unlockCount));
        break;
      case 'price_low':
        sorted.sort((a, b) => a.priceLP.compareTo(b.priceLP));
        break;
      case 'price_high':
        sorted.sort((a, b) => b.priceLP.compareTo(a.priceLP));
        break;
      case 'quality':
        sorted.sort((a, b) => b.qualityScore.compareTo(a.qualityScore));
        break;
      case 'rating':
        sorted.sort((a, b) => b.avgRating.compareTo(a.avgRating));
        break;
    }

    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0A1128),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n?.marketplace ?? 'Marketplace',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: context.overlayTextColor,
          ),
        ),
        actions: [
          // Bundle Deals Icon
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange.shade600, Colors.red.shade600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.local_offer, size: 20, color: Colors.white),
            ),
            tooltip: 'Bundle Deals',
            onPressed: () {
              _haptics.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BundleDiscoveryScreen(),
                ),
              );
            },
          ),

          // Shopping Cart Icon with Badge
          _buildCartIcon(),

          // LP Balance
          if (_wallet != null)
            LPBalanceWidget(
              onTap: () {
                _haptics.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MyEarningsScreen(),
                  ),
                );
              },
            ),
          const SizedBox(width: 8),

          // Menu
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: context.overlayIconColor),
            color: context.surfaceColor,
            onSelected: (value) {
              _haptics.lightImpact();
              switch (value) {
                case 'publish':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PublishNoteScreen(),
                    ),
                  ).then((_) => _loadData());
                  break;
                case 'wishlist':
                  // Navigate to wishlist screen
                  _showWishlist();
                  break;
                case 'my_notes':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MyUnlockedNotesScreen(),
                    ),
                  );
                  break;
                case 'earnings':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MyEarningsScreen(),
                    ),
                  );
                  break;
                case 'manage_bundles':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          BundleManagementScreen(creatorId: widget.userId),
                    ),
                  );
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'publish',
                child: Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: context.warningColor),
                    const SizedBox(width: 12),
                    Text(l10n?.publishNote ?? 'Publish Note',
                        style: TextStyle(color: context.textPrimary)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'manage_bundles',
                child: Row(
                  children: [
                    Icon(Icons.card_giftcard, color: Colors.orange),
                    const SizedBox(width: 12),
                    Text('Manage Bundles',
                        style: TextStyle(color: context.textPrimary)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'wishlist',
                child: Row(
                  children: [
                    Icon(Icons.favorite, color: Colors.red),
                    const SizedBox(width: 12),
                    Text(l10n?.myWishlist ?? 'My Wishlist',
                        style: TextStyle(color: context.textPrimary)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'my_notes',
                child: Row(
                  children: [
                    Icon(Icons.library_books, color: context.infoColor),
                    const SizedBox(width: 12),
                    Text(l10n?.myUnlockedNotes ?? 'My Unlocked Notes',
                        style: TextStyle(color: context.textPrimary)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'earnings',
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet,
                        color: AppTheme.successColor),
                    const SizedBox(width: 12),
                    Text(l10n?.myEarnings ?? 'My Earnings',
                        style: TextStyle(color: context.textPrimary)),
                  ],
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
        child: SafeArea(
          child: Column(
            children: [
              // 🆕 Prominent Stats Banner with LP Balance
              _buildStatsBanner(),

              // Search Bar
              _buildSearchBar(),

              // 🆕 Search Results Count
              if (_searchController.text.isNotEmpty && !_isLoading)
                _buildSearchResultsCount(),

              // 🆕 Content Type Filter
              _buildContentTypeFilter(),

              // 🆕 Advanced Filters Row
              _buildAdvancedFiltersRow(),

              // Subject Filters
              _buildSubjectFilters(),

              // Sort Options
              _buildSortOptions(),

              // Tabs
              TabBar(
                controller: _tabController,
                indicatorColor: context.warningColor,
                labelColor: context.warningColor,
                unselectedLabelColor: context.textSecondary,
                onTap: (_) => _haptics.selectionClick(),
                tabs: const [
                  Tab(text: 'Browse'),
                  Tab(text: 'Trending 🔥'),
                ],
              ),

              // Content
              Expanded(
                child: _error != null
                    ? _buildErrorState() // ✅ Show error state if error exists
                    : _isLoading
                        ? _buildLoadingState()
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildBrowseTab(),
                              _buildTrendingTab(),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  /// 🛒 Cart icon with badge showing item count
  Widget _buildCartIcon() {
    return Stack(
      children: [
        IconButton(
          icon: Icon(
            Icons.shopping_cart_outlined,
            color: context.overlayIconColor,
          ),
          onPressed: () {
            _haptics.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ShoppingCartScreen(),
              ),
            ).then((_) => _loadData()); // Refresh after returning from cart
          },
          tooltip: 'Shopping Cart',
        ),
        if (_cartItemCount > 0)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.secondaryColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.surfaceColor,
                  width: 1.5,
                ),
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                _cartItemCount > 99 ? '99+' : _cartItemCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  /// 🆕 Stats Banner with LP Balance prominently displayed
  Widget _buildStatsBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.amber.withValues(alpha: 0.15),
                  Colors.orange.withValues(alpha: 0.1),
                  Colors.purple.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.amber.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // LP Balance (Main)
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () {
                      _haptics.lightImpact();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MyEarningsScreen(),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Colors.amber.withValues(alpha: 0.8),
                                Colors.orange.withValues(alpha: 0.6),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.amber.withValues(alpha: 0.4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.stars,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Balance',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              _wallet != null
                                  ? '${_formatNumber(_wallet!.balance)} LP'
                                  : '--- LP',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Divider
                Container(
                  height: 40,
                  width: 1,
                  color: Colors.white.withValues(alpha: 0.2),
                ),

                // Quick Stats
                Expanded(
                  flex: 2,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Cart Count
                      _buildQuickStat(
                        icon: Icons.shopping_cart,
                        value: '$_cartItemCount',
                        label: 'Cart',
                        color: Colors.blue,
                        onTap: () {
                          _haptics.lightImpact();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ShoppingCartScreen(),
                            ),
                          ).then((_) => _loadData());
                        },
                      ),
                      // Items count
                      _buildQuickStat(
                        icon: Icons.library_books,
                        value: '${_items.length}',
                        label: 'Items',
                        color: Colors.green,
                        onTap: null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStat({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  color: Colors.white,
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
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  context.surfaceColor.withValues(alpha: 0.1),
                  context.surfaceColor.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.dividerColor.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: context.textPrimary),
              decoration: InputDecoration(
                hintText: _contentTypeFilter == null
                    ? 'Search notes & decks...'
                    : _contentTypeFilter == MarketplaceItemType.note
                        ? 'Search notes...'
                        : 'Search decks...',
                hintStyle: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.5)),
                prefixIcon: Icon(Icons.search, color: context.iconSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: context.iconSecondary),
                        onPressed: () {
                          _haptics.lightImpact();
                          _searchController.clear();
                          _search();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
              onChanged: _onSearchChanged, // Real-time search
              onSubmitted: (_) => _search(),
            ),
          ),
        ),
      ),
    );
  }

  // 🆕 Search Results Count Widget
  Widget _buildSearchResultsCount() {
    final query = _searchController.text.trim();
    final count = _items.length;
    final typeLabel = _contentTypeFilter == null
        ? 'items'
        : _contentTypeFilter == MarketplaceItemType.note
            ? 'notes'
            : 'decks';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  count > 0
                      ? AppTheme.successColor.withValues(alpha: 0.15)
                      : context.errorColor.withValues(alpha: 0.15),
                  count > 0
                      ? AppTheme.successColor.withValues(alpha: 0.08)
                      : context.errorColor.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: count > 0
                    ? AppTheme.successColor.withValues(alpha: 0.3)
                    : context.errorColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  count > 0 ? Icons.check_circle : Icons.search_off,
                  size: 18,
                  color: count > 0 ? AppTheme.successColor : context.errorColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 14,
                        color: context.textPrimary,
                      ),
                      children: [
                        TextSpan(
                          text: '$count ',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: count > 0
                                ? AppTheme.successColor
                                : context.errorColor,
                          ),
                        ),
                        TextSpan(text: '$typeLabel found for '),
                        TextSpan(
                          text: '"$query"',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Clear search button
                GestureDetector(
                  onTap: () {
                    _haptics.lightImpact();
                    _searchController.clear();
                    _search();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: context.surfaceColor.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: context.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🆕 Content Type Filter Widget
  Widget _buildContentTypeFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            'Show:',
            style: TextStyle(
              color: context.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                _buildTypeChip('All', null, Icons.apps),
                const SizedBox(width: 8),
                _buildTypeChip(
                    '📄 Notes', MarketplaceItemType.note, Icons.description),
                const SizedBox(width: 8),
                _buildTypeChip(
                    '🎴 Decks', MarketplaceItemType.deck, Icons.style),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(
      String label, MarketplaceItemType? type, IconData icon) {
    final isSelected = _contentTypeFilter == type;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          _haptics.selectionClick();
          setState(() {
            _contentTypeFilter = type;
          });
          _loadData(); // Reload with new filter
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isSelected
                      ? [
                          context.warningColor.withValues(alpha: 0.3),
                          context.warningColor.withValues(alpha: 0.2),
                        ]
                      : [
                          context.surfaceColor.withValues(alpha: 0.1),
                          context.surfaceColor.withValues(alpha: 0.05),
                        ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? context.warningColor.withValues(alpha: 0.5)
                      : context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isSelected
                        ? context.warningColor
                        : context.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: isSelected
                            ? context.warningColor
                            : context.textSecondary,
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      overflow: TextOverflow.ellipsis,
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

  // 🆕 Advanced Filters Row
  Widget _buildAdvancedFiltersRow() {
    final hasFilters = _activeFilters != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          // Advanced Filters Button
          GestureDetector(
            onTap: () {
              _haptics.lightImpact();
              _showAdvancedFiltersSheet();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: hasFilters
                    ? AppTheme.secondaryColor.withValues(alpha: 0.2)
                    : context.surfaceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: hasFilters
                      ? AppTheme.secondaryColor.withValues(alpha: 0.5)
                      : context.dividerColor.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune,
                    size: 16,
                    color: hasFilters
                        ? AppTheme.secondaryColor
                        : context.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Filters',
                    style: TextStyle(
                      fontSize: 13,
                      color: hasFilters
                          ? AppTheme.secondaryColor
                          : context.textSecondary,
                      fontWeight:
                          hasFilters ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  if (hasFilters) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 10,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Clear Filters Button (shown when filters are active)
          if (hasFilters) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                _haptics.lightImpact();
                setState(() => _activeFilters = null);
                _loadData();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: context.errorColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: context.errorColor.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.close, size: 14, color: context.errorColor),
                    const SizedBox(width: 4),
                    Text(
                      'Clear',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.errorColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const Spacer(),

          // Price Range Indicator (if set)
          if (_activeFilters?.minPrice != null ||
              _activeFilters?.maxPrice != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accentColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_activeFilters?.minPrice ?? 0}-${_activeFilters?.maxPrice ?? 1000} LP',
                style: TextStyle(
                  fontSize: 11,
                  color: AppTheme.accentColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 🆕 Show Advanced Filters Bottom Sheet
  void _showAdvancedFiltersSheet() {
    // Initialize with current filters or defaults
    var minPrice = (_activeFilters?.minPrice ?? 0).toDouble();
    var maxPrice = (_activeFilters?.maxPrice ?? 1000).toDouble();
    var minRating = _activeFilters?.minRating ?? 0.0;
    var verifiedOnly = _activeFilters?.isVerifiedCreator ?? false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF1A2137),
                const Color(0xFF0A1128),
              ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(Icons.tune, color: AppTheme.secondaryColor, size: 24),
                    const SizedBox(width: 12),
                    const Text(
                      'Advanced Filters',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setSheetState(() {
                          minPrice = 0;
                          maxPrice = 1000;
                          minRating = 0.0;
                          verifiedOnly = false;
                        });
                      },
                      child: Text(
                        'Reset',
                        style: TextStyle(color: AppTheme.accentColor),
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, color: Colors.white24),

              // Filter Options
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Price Range
                      const Text(
                        '💰 Price Range (LP)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(
                            '${minPrice.toInt()} LP',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const Spacer(),
                          Text(
                            '${maxPrice.toInt()} LP',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                      RangeSlider(
                        values: RangeValues(minPrice, maxPrice),
                        min: 0,
                        max: 1000,
                        divisions: 20,
                        activeColor: AppTheme.accentColor,
                        inactiveColor: Colors.white24,
                        onChanged: (values) {
                          setSheetState(() {
                            minPrice = values.start;
                            maxPrice = values.end;
                          });
                        },
                      ),

                      const SizedBox(height: 24),

                      // Minimum Rating
                      const Text(
                        '⭐ Minimum Rating',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Slider(
                              value: minRating,
                              min: 0,
                              max: 5,
                              divisions: 10,
                              activeColor: Colors.amber,
                              inactiveColor: Colors.white24,
                              onChanged: (value) {
                                setSheetState(() => minRating = value);
                              },
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.star,
                                    color: Colors.amber, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  minRating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Verified Creators Only
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: verifiedOnly
                                ? AppTheme.successColor.withValues(alpha: 0.5)
                                : Colors.white24,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.verified,
                              color: verifiedOnly
                                  ? AppTheme.successColor
                                  : Colors.white54,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Verified Creators Only',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Show content from verified creators',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: verifiedOnly,
                              onChanged: (value) {
                                setSheetState(() => verifiedOnly = value);
                              },
                              activeTrackColor:
                                  AppTheme.successColor.withValues(alpha: 0.5),
                              thumbColor:
                                  WidgetStateProperty.resolveWith((states) {
                                if (states.contains(WidgetState.selected)) {
                                  return AppTheme.successColor;
                                }
                                return Colors.grey;
                              }),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Apply Button
              Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      // Apply filters using MarketplaceFilters
                      setState(() {
                        _activeFilters = MarketplaceFilters(
                          minPrice: minPrice > 0 ? minPrice.toInt() : null,
                          maxPrice: maxPrice < 1000 ? maxPrice.toInt() : null,
                          minRating: minRating > 0 ? minRating : null,
                          isVerifiedCreator: verifiedOnly ? true : null,
                        );
                      });
                      _loadData();
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.secondaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Apply Filters',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectFilters() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _subjects.length,
        itemBuilder: (context, index) {
          final subject = _subjects[index];
          final isSelected = subject == _selectedSubject;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                _haptics.selectionClick();
                setState(() => _selectedSubject = subject);
                _search();
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isSelected
                            ? [
                                context.warningColor.withValues(alpha: 0.3),
                                context.warningColor.withValues(alpha: 0.2),
                              ]
                            : [
                                context.surfaceColor.withValues(alpha: 0.1),
                                context.surfaceColor.withValues(alpha: 0.05),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? context.warningColor.withValues(alpha: 0.5)
                            : context.dividerColor.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      subject,
                      style: TextStyle(
                        color: isSelected
                            ? context.warningColor
                            : context.textSecondary,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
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

  Widget _buildSortOptions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            'Sort by:',
            style: TextStyle(color: context.textSecondary, fontSize: 14),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildSortChip('Recent', 'recent', Icons.access_time),
                  _buildSortChip('Popular', 'popular', Icons.trending_up),
                  _buildSortChip('Price ↑', 'price_low', Icons.arrow_upward),
                  _buildSortChip('Price ↓', 'price_high', Icons.arrow_downward),
                  _buildSortChip('Quality', 'quality', Icons.star),
                  _buildSortChip('Rating', 'rating', Icons.thumb_up),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortChip(String label, String value, IconData icon) {
    final isSelected = _sortBy == value;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          _haptics.selectionClick();
          setState(() {
            _sortBy = value;
            _items = _sortItems(_items);
          });
        },
        child: Chip(
          avatar: Icon(icon,
              size: 16,
              color: isSelected ? context.warningColor : context.iconSecondary),
          label: Text(label),
          labelStyle: TextStyle(
            color: isSelected ? context.warningColor : context.textSecondary,
            fontSize: 12,
          ),
          backgroundColor: isSelected
              ? context.warningColor.withValues(alpha: 0.2)
              : context.surfaceColor.withValues(alpha: 0.1),
          side: BorderSide(
            color: isSelected
                ? context.warningColor.withValues(alpha: 0.5)
                : context.dividerColor.withValues(alpha: 0.2),
          ),
        ),
      ),
    );
  }

  Widget _buildBrowseTab() {
    if (_items.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: context.warningColor,
      backgroundColor: context.surfaceColor,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 🌟 Featured Items Section (top of page)
          if (_featuredItems.isNotEmpty) ...[
            _buildFeaturedCarousel(),
            const SizedBox(height: 24),
          ],

          // 🆕 Recently Viewed Section (shown first for easy access)
          if (_recentlyViewed.isNotEmpty) ...[
            _buildSectionHeader(
              title: '👁️ Recently Viewed',
              icon: Icons.history,
              onSeeAll: () {
                _haptics.lightImpact();
                _showRecentlyViewedSheet();
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _recentlyViewed.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < _recentlyViewed.length - 1 ? 12 : 0,
                    ),
                    child: _buildHorizontalItemCard(_recentlyViewed[index]),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],

          // 🆕 Personalized Recommendations Section
          if (_recommendedItems.isNotEmpty) ...[
            _buildSectionHeader(
              title: '✨ Recommended for You',
              icon: Icons.auto_awesome,
              onSeeAll: () {
                // Navigate to full recommendations page
                _haptics.lightImpact();
                Navigator.pushNamed(context, AppRouter.recommendationsRoute);
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _recommendedItems.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < _recommendedItems.length - 1 ? 12 : 0,
                    ),
                    child: _buildHorizontalItemCard(_recommendedItems[index]),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],

          // 🆕 Followed Creators Feed Section
          if (_followedCreatorsItems.isNotEmpty) ...[
            _buildSectionHeader(
              title: '👥 From Creators You Follow',
              icon: Icons.people,
              onSeeAll: () {
                // Navigate to followed creators page
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _followedCreatorsItems.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < _followedCreatorsItems.length - 1 ? 12 : 0,
                    ),
                    child:
                        _buildHorizontalItemCard(_followedCreatorsItems[index]),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],

          // 🆕 Featured Collections Section
          if (_collections.isNotEmpty) ...[
            _buildSectionHeader(
              title: '📚 Featured Collections',
              icon: Icons.collections_bookmark,
              onSeeAll: () {
                // Navigate to all collections page
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _collections.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < _collections.length - 1 ? 12 : 0,
                    ),
                    child: _buildCollectionCard(_collections[index]),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],

          // 🆕 Featured Bundles Section
          if (_bundles.isNotEmpty) ...[
            _buildSectionHeader(
              title: '📦 Featured Bundles',
              icon: Icons.inventory_2,
              onSeeAll: () {
                // Navigate to all bundles page
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _bundles.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < _bundles.length - 1 ? 12 : 0,
                    ),
                    child: _buildBundleCard(_bundles[index]),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Section Header for Browse All
          _buildSectionHeader(
            title: 'Browse All',
            icon: Icons.grid_view,
          ),
          const SizedBox(height: 12),

          // All Items List
          ...List.generate(_items.length, (index) {
            final item = _items[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MarketplaceItemCard(
                item: item,
                isTrending: false,
                showPreview: true,
                onTap: () {
                  _haptics.lightImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ItemDetailScreen(
                        item: item,
                        userId: widget.userId,
                      ),
                    ),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTrendingTab() {
    if (_trendingItems.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: context.warningColor,
      backgroundColor: context.surfaceColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _trendingItems.length,
        itemBuilder: (context, index) {
          final item = _trendingItems[index];

          return MarketplaceItemCard(
            item: item,
            isTrending: true,
            showPreview: true,
            onTap: () {
              _haptics.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ItemDetailScreen(
                    item: item,
                    userId: widget.userId,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        children: [
          // Stats banner skeleton
          const StatsBannerSkeleton(),
          const SizedBox(height: 16),
          // Recently viewed skeleton
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: HorizontalItemListSkeleton(count: 3),
          ),
          const SizedBox(height: 24),
          // Item list skeleton
          const MarketplaceItemListSkeleton(count: 3),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    final isIndexBuilding = _error?.contains('⏳') == true ||
        _error?.contains('Database setup') == true;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: (isIndexBuilding ? Colors.orange : Colors.red)
                    .withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isIndexBuilding ? Icons.hourglass_bottom : Icons.error_outline,
                size: 64,
                color: isIndexBuilding
                    ? Colors.orange.shade400
                    : Colors.red.shade400,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isIndexBuilding
                  ? 'Setting Up Marketplace'
                  : 'Oops! Something went wrong',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Failed to load marketplace',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[600],
                  ),
              textAlign: TextAlign.center,
            ),
            if (isIndexBuilding) ...[
              const SizedBox(height: 16),
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(
                'This is a one-time setup',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[500],
                      fontStyle: FontStyle.italic,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _error = null;
                    });
                    _loadData();
                  },
                  icon: const Icon(Icons.refresh),
                  label: Text(isIndexBuilding ? 'Check Again' : 'Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isIndexBuilding ? Colors.orange : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _error = null;
                      _isLoading = false;
                    });
                  },
                  icon: const Icon(Icons.close),
                  label: const Text('Dismiss'),
                  style: OutlinedButton.styleFrom(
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
    );
  }

  Widget _buildEmptyState() {
    final isSearchActive = _searchController.text.isNotEmpty ||
        _selectedSubject != 'All' ||
        _contentTypeFilter != null;

    final filterText = _contentTypeFilter == null
        ? 'items'
        : _contentTypeFilter == MarketplaceItemType.note
            ? 'notes'
            : 'decks';

    if (isSearchActive) {
      // Search/filter yielded no results
      return MarketplaceEmptyState(
        type: EmptyStateType.noSearchResults,
        customSubtitle: _selectedSubject != 'All'
            ? 'No $filterText available for $_selectedSubject'
            : 'Try different keywords or filters',
        actionLabel: 'Clear Filters',
        onAction: () {
          _haptics.lightImpact();
          setState(() {
            _searchController.clear();
            _selectedSubject = 'All';
            _contentTypeFilter = null;
          });
          _search();
        },
      );
    }

    // Completely empty marketplace
    return MarketplaceEmptyState(
      type: EmptyStateType.noItems,
      actionLabel: 'Be First to Publish',
      onAction: () {
        _haptics.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const PublishNoteScreen(),
          ),
        ).then((_) => _loadData());
      },
    );
  }

  // 🌟 Featured Items Carousel with auto-scroll
  Widget _buildFeaturedCarousel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.amber.withValues(alpha: 0.3),
                    Colors.orange.withValues(alpha: 0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.star, color: Colors.amber, size: 20),
            ),
            const SizedBox(width: 12),
            const Text(
              'Featured',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'HOT',
                style: TextStyle(
                  color: Colors.amber,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Carousel
        SizedBox(
          height: 220,
          child: PageView.builder(
            controller: PageController(viewportFraction: 0.9),
            itemCount: _featuredItems.length,
            itemBuilder: (context, index) {
              final item = _featuredItems[index];
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _buildFeaturedCard(item),
              );
            },
          ),
        ),
        // Page indicators
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _featuredItems.length,
            (index) => Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.amber.withValues(alpha: index == 0 ? 0.8 : 0.3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Featured item card with premium styling
  Widget _buildFeaturedCard(MarketplaceItem item) {
    return GestureDetector(
      onTap: () {
        _haptics.lightImpact();
        // Track featured click
        _featuredService.trackClick(item.id);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ItemDetailScreen(
              item: item,
              userId: widget.userId,
            ),
          ),
        ).then((_) => _loadData());
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.amber.withValues(alpha: 0.15),
              Colors.orange.withValues(alpha: 0.1),
              context.surfaceColor.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.amber.withValues(alpha: 0.4),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.withValues(alpha: 0.2),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Featured badge
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.amber, Colors.orange],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'FEATURED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Type badge
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: item.type == MarketplaceItemType.deck
                      ? Colors.blue.withValues(alpha: 0.8)
                      : Colors.green.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.type == MarketplaceItemType.deck
                          ? Icons.style
                          : Icons.description,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.type == MarketplaceItemType.deck ? 'Deck' : 'Note',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Content
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: Colors.amber.withValues(alpha: 0.3),
                        child: const Icon(Icons.person,
                            size: 14, color: Colors.amber),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'by ${item.creatorName}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.stars,
                                color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${item.priceLP} LP',
                              style: const TextStyle(
                                color: Colors.amber,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Stats row
                  Row(
                    children: [
                      Icon(Icons.star,
                          size: 14, color: Colors.amber.withValues(alpha: 0.8)),
                      const SizedBox(width: 4),
                      Text(
                        item.avgRating > 0
                            ? item.avgRating.toStringAsFixed(1)
                            : 'New',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.lock_open,
                          size: 14, color: Colors.white.withValues(alpha: 0.6)),
                      const SizedBox(width: 4),
                      Text(
                        '${item.unlockCount}',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.surfaceColor.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.subject,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 11,
                          ),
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
    );
  }

  // 🆕 Build section header with optional "See All" button
  Widget _buildSectionHeader({
    required String title,
    required IconData icon,
    VoidCallback? onSeeAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: context.warningColor, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.textPrimary,
              ),
            ),
          ],
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: () {
              _haptics.lightImpact();
              onSeeAll();
            },
            child: Text(
              'See All',
              style: TextStyle(
                color: context.warningColor,
                fontSize: 14,
              ),
            ),
          ),
      ],
    );
  }

  // 🆕 Build horizontal item card (compact version)
  Widget _buildHorizontalItemCard(MarketplaceItem item) {
    return GestureDetector(
      onTap: () {
        _haptics.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ItemDetailScreen(
              item: item,
              userId: widget.userId,
            ),
          ),
        );
      },
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              context.surfaceColor.withValues(alpha: 0.15),
              context.surfaceColor.withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: context.dividerColor.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview or Type Badge
            Container(
              height: 80,
              decoration: BoxDecoration(
                color: context.warningColor.withValues(alpha: 0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Center(
                child: Icon(
                  item.isNote ? Icons.description : Icons.style,
                  size: 40,
                  color: context.warningColor,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Creator
                  Text(
                    item.creatorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Price & Rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.bolt,
                              size: 14, color: context.warningColor),
                          const SizedBox(width: 2),
                          Text(
                            '${item.priceLP}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: context.warningColor,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Icon(Icons.star, size: 12, color: Colors.amber),
                          const SizedBox(width: 2),
                          Text(
                            item.avgRating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 11,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🆕 Build collection card
  Widget _buildCollectionCard(MarketplaceCollection collection) {
    return GestureDetector(
      onTap: () {
        _haptics.lightImpact();
        // Navigate to collection detail
      },
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              context.primaryColor.withValues(alpha: 0.2),
              context.primaryColor.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: context.primaryColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.collections_bookmark,
                    color: context.primaryColor, size: 24),
                const SizedBox(width: 8),
                if (collection.discountPercent != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: context.errorColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '-${collection.discountPercent!.round()}%',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  collection.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${collection.itemIds.length} items',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 🆕 Build bundle card
  Widget _buildBundleCard(MarketplaceBundle bundle) {
    return GestureDetector(
      onTap: () {
        _haptics.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BundleDetailScreen(bundleId: bundle.id),
          ),
        );
      },
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.secondaryColor.withValues(alpha: 0.2),
              AppTheme.secondaryColor.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.secondaryColor.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Header row with icon and discount badge
            Row(
              children: [
                Icon(Icons.inventory_2,
                    color: AppTheme.secondaryColor, size: 24),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '-${bundle.discountPercent}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            // Title and details
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bundle.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.library_books,
                        size: 14, color: context.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${bundle.itemCount} items',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${bundle.bundlePrice} LP',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentColor,
                      ),
                    ),
                  ],
                ),
                if (bundle.originalPrice > bundle.bundlePrice) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Save ${bundle.savings} LP',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.successColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 🆕 Show recently viewed in bottom sheet
  void _showRecentlyViewedSheet() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A2137),
              const Color(0xFF0A1128),
            ],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.history, color: AppTheme.accentColor, size: 24),
                  const SizedBox(width: 12),
                  const Text(
                    'Recently Viewed',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () async {
                      await _recentlyViewedService.clearHistory(widget.userId);
                      setState(() => _recentlyViewed = []);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('History cleared'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Clear'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white24),
            // Items
            Expanded(
              child: _recentlyViewed.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 64, color: Colors.white30),
                          const SizedBox(height: 16),
                          Text(
                            'No recently viewed items',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _recentlyViewed.length,
                      itemBuilder: (context, index) {
                        final item = _recentlyViewed[index];
                        return Dismissible(
                          key: Key(item.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.delete, color: Colors.red),
                          ),
                          onDismissed: (_) async {
                            await _recentlyViewedService.removeFromHistory(
                              widget.userId,
                              item.id,
                            );
                            setState(() {
                              _recentlyViewed
                                  .removeWhere((i) => i.id == item.id);
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: MarketplaceItemCard(
                              item: item,
                              isTrending: false,
                              showPreview: false,
                              onTap: () {
                                Navigator.pop(context);
                                _haptics.lightImpact();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ItemDetailScreen(
                                      item: item,
                                      userId: widget.userId,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // 🆕 Show wishlist in bottom sheet
  void _showWishlist() async {
    final wishlistItems = await _marketplaceService.getWishlist(widget.userId);

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A2137),
              const Color(0xFF0A1128),
            ],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.favorite, color: Colors.red, size: 24),
                  const SizedBox(width: 12),
                  Text(
                    'My Wishlist',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${wishlistItems.length} items',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white24),
            // Items
            Expanded(
              child: wishlistItems.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.favorite_border,
                              size: 64, color: Colors.white30),
                          const SizedBox(height: 16),
                          Text(
                            'Your wishlist is empty',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: wishlistItems.length,
                      itemBuilder: (context, index) {
                        final item = wishlistItems[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: MarketplaceItemCard(
                            item: item,
                            isTrending: false,
                            showPreview: true,
                            onTap: () {
                              Navigator.pop(context);
                              _haptics.lightImpact();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ItemDetailScreen(
                                    item: item,
                                    userId: widget.userId,
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton.extended(
      onPressed: () {
        _haptics.mediumImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const PublishNoteScreen(),
          ),
        ).then((_) => _loadData());
      },
      backgroundColor: context.warningColor,
      icon: Icon(Icons.add, color: context.onPrimaryColor),
      label: Text(
        'Publish Content',
        style: TextStyle(
            color: context.onPrimaryColor, fontWeight: FontWeight.bold),
      ),
    );
  }
}
