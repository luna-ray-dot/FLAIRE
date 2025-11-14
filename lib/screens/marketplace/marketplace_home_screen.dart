import 'package:flutter/material.dart';
import 'dart:ui';
import '../../models/marketplace/marketplace_item.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../models/marketplace/lp_wallet.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marketplace/lp_balance_widget.dart';
import '../../widgets/marketplace/marketplace_item_card.dart';
import 'item_detail_screen.dart';
import 'publish_note_screen.dart';
import 'my_earnings_screen.dart';
import 'my_unlocked_notes_screen.dart';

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
  final HapticsService _haptics = HapticsService();

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Updated to use MarketplaceItem (unified)
  List<MarketplaceItem> _items = [];
  List<MarketplaceItem> _trendingItems = [];

  LPWallet? _wallet;
  bool _isLoading = true;
  String _selectedSubject = 'All';
  String _sortBy = 'recent';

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
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Load wallet
      final wallet = await _lpService.getWallet(widget.userId);

      // Load trending items (unified)
      final trending = await _marketplaceService.getTrendingItems(
        typeFilter: _contentTypeFilter,
        limit: 5,
      );

      // Load all items (unified)
      final items = await _marketplaceService.searchItems(
        typeFilter: _contentTypeFilter,
        limit: 50,
      );

      setState(() {
        _wallet = wallet;
        _trendingItems = trending;
        _items = items;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading marketplace: $e')),
        );
      }
    }
  }

  Future<void> _search() async {
    _haptics.lightImpact();

    setState(() => _isLoading = true);

    try {
      final items = await _marketplaceService.searchItems(
        query: _searchController.text.trim(),
        typeFilter: _contentTypeFilter,
        subject: _selectedSubject == 'All' ? null : _selectedSubject,
        limit: 50,
      );

      setState(() {
        _items = _sortItems(items);
        _isLoading = false;
      });
    } catch (e) {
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
    return Scaffold(
      backgroundColor: const Color(0xFF0A1128),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Marketplace',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: context.overlayTextColor,
          ),
        ),
        actions: [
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
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'publish',
                child: Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: context.warningColor),
                    const SizedBox(width: 12),
                    Text('Publish Note',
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
                    Text('My Unlocked Notes',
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
                    Text('My Earnings',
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
              // Search Bar
              _buildSearchBar(),

              // 🆕 Content Type Filter
              _buildContentTypeFilter(),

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
                child: _isLoading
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
              onSubmitted: (_) => _search(),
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
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final item = _items[index];

          return MarketplaceItemCard(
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
          );
        },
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
    return Center(
      child: CircularProgressIndicator(color: context.warningColor),
    );
  }

  Widget _buildEmptyState() {
    final filterText = _contentTypeFilter == null
        ? 'items'
        : _contentTypeFilter == MarketplaceItemType.note
            ? 'notes'
            : 'decks';

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined,
              size: 80, color: context.iconSecondary.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            'No $filterText found',
            style: TextStyle(
              color: context.textSecondary.withValues(alpha: 0.5),
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters',
            style: TextStyle(
              color: context.textTertiary.withValues(alpha: 0.3),
              fontSize: 14,
            ),
          ),
        ],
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
