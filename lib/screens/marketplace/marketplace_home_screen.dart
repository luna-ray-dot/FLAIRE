import 'package:flutter/material.dart';
import 'dart:ui';
import '../../models/marketplace/marketplace_note.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../models/marketplace/lp_wallet.dart';
import '../../utils/haptics_service.dart';
import '../../widgets/marketplace/note_card.dart';
import '../../widgets/marketplace/lp_balance_widget.dart';
import 'note_detail_screen.dart';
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

  List<MarketplaceNote> _notes = [];
  List<MarketplaceNote> _trendingNotes = [];
  LPWallet? _wallet;
  bool _isLoading = true;
  String _selectedSubject = 'All';
  String _sortBy = 'recent';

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

      // Load trending notes
      final trending = await _marketplaceService.getTrendingNotes(limit: 5);

      // Load all notes
      final notes = await _marketplaceService.searchNotes(limit: 50);

      setState(() {
        _wallet = wallet;
        _trendingNotes = trending;
        _notes = notes;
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
      final notes = await _marketplaceService.searchNotes(
        query: _searchController.text.trim(),
        subject: _selectedSubject == 'All' ? null : _selectedSubject,
        limit: 50,
      );

      setState(() {
        _notes = _sortNotes(notes);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  List<MarketplaceNote> _sortNotes(List<MarketplaceNote> notes) {
    final sorted = List<MarketplaceNote>.from(notes);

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
        title: const Text(
          'Marketplace',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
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
            icon: const Icon(Icons.more_vert, color: Colors.white),
            color: const Color(0xFF1A2137),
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
              const PopupMenuItem(
                value: 'publish',
                child: Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: Colors.amber),
                    SizedBox(width: 12),
                    Text('Publish Note', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'my_notes',
                child: Row(
                  children: [
                    Icon(Icons.library_books, color: Colors.blue),
                    SizedBox(width: 12),
                    Text('My Unlocked Notes',
                        style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'earnings',
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet, color: Colors.green),
                    SizedBox(width: 12),
                    Text('My Earnings', style: TextStyle(color: Colors.white)),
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

              // Subject Filters
              _buildSubjectFilters(),

              // Sort Options
              _buildSortOptions(),

              // Tabs
              TabBar(
                controller: _tabController,
                indicatorColor: Colors.amber,
                labelColor: Colors.amber,
                unselectedLabelColor: Colors.white60,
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
                  Colors.white.withValues(alpha: 0.1),
                  Colors.white.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search notes...',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white70),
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
                                Colors.amber.withValues(alpha: 0.3),
                                Colors.orange.withValues(alpha: 0.2),
                              ]
                            : [
                                Colors.white.withValues(alpha: 0.1),
                                Colors.white.withValues(alpha: 0.05),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.amber.withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      subject,
                      style: TextStyle(
                        color: isSelected ? Colors.amber : Colors.white70,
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
          const Text(
            'Sort by:',
            style: TextStyle(color: Colors.white70, fontSize: 14),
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
            _notes = _sortNotes(_notes);
          });
        },
        child: Chip(
          avatar: Icon(icon,
              size: 16, color: isSelected ? Colors.amber : Colors.white70),
          label: Text(label),
          labelStyle: TextStyle(
            color: isSelected ? Colors.amber : Colors.white70,
            fontSize: 12,
          ),
          backgroundColor: isSelected
              ? Colors.amber.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.1),
          side: BorderSide(
            color: isSelected
                ? Colors.amber.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.2),
          ),
        ),
      ),
    );
  }

  Widget _buildBrowseTab() {
    if (_notes.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: Colors.amber,
      backgroundColor: const Color(0xFF1A2137),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _notes.length,
        itemBuilder: (context, index) {
          return NoteCard(
            note: _notes[index],
            onTap: () {
              _haptics.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => NoteDetailScreen(
                    note: _notes[index],
                  ),
                ),
              ).then((_) => _loadData());
            },
          );
        },
      ),
    );
  }

  Widget _buildTrendingTab() {
    if (_trendingNotes.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: Colors.amber,
      backgroundColor: const Color(0xFF1A2137),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _trendingNotes.length,
        itemBuilder: (context, index) {
          return NoteCard(
            note: _trendingNotes[index],
            isTrending: true,
            onTap: () {
              _haptics.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => NoteDetailScreen(
                    note: _trendingNotes[index],
                  ),
                ),
              ).then((_) => _loadData());
            },
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(color: Colors.amber),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined,
              size: 80, color: Colors.white.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            'No notes found',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your filters',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.3),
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
      backgroundColor: Colors.amber,
      icon: const Icon(Icons.add, color: Colors.black),
      label: const Text(
        'Publish Note',
        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
      ),
    );
  }
}
