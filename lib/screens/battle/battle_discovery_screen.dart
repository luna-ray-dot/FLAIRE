import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/enhanced_battle.dart';
import '../../services/enhanced_battle_service.dart';
import '../../services/battle_recommendation_service.dart'; // ⭐ P3.2: AI Recommendations
import '../../theme/app_theme.dart';
import '../../widgets/ui/glass_card.dart';
import 'create_battle_wizard_screen.dart';
import 'waiting_room_screen.dart';
import 'battle_qr_scanner_screen.dart';
import 'widgets/battle_card_widget.dart';

/// 🚀 P1.1 Task 4: Battle Discovery Screen
/// Kahoot-style public battle lobby with real-time updates
/// Features: Live battle list, quick join, battle cards, filtering
class BattleDiscoveryScreen extends StatefulWidget {
  const BattleDiscoveryScreen({super.key});

  @override
  State<BattleDiscoveryScreen> createState() => _BattleDiscoveryScreenState();
}

class _BattleDiscoveryScreenState extends State<BattleDiscoveryScreen>
    with SingleTickerProviderStateMixin {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  final BattleRecommendationService _recommendationService =
      BattleRecommendationService(); // ⭐ P3.2: AI Recommendations
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  late TabController _tabController;
  bool _isJoining = false;

  // Filter state
  String _searchQuery = '';
  Set<BattleDifficulty> _selectedDifficulties = {};
  Set<String> _selectedSubjects = {};
  Set<BattleMode> _selectedModes = {};
  String _sortBy = 'newest'; // newest, most_players, starting_soon
  int? _minPlayers;
  int? _maxPlayers;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {}); // Rebuild when tab changes to show/hide search bar
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _codeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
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
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: Column(
              children: [
                // Header
                _buildHeader(context),

                // Tabs
                _buildTabs(),

                // Search & Filter Bar (only shown in Public Battles tab)
                if (_tabController.index == 0) _buildSearchAndFilterBar(),

                // Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPublicBattlesTab(),
                      _buildJoinByCodeTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _navigateToCreateBattle(context),
            icon: const Icon(Icons.add),
            label: const Text('Create Battle'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back,
                color: Theme.of(context).colorScheme.onSurface),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Battle Lobby',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Join public battles or enter a code',
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                      fontSize: 14),
                ),
              ],
            ),
          ),
          // Stats badge
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('battles')
                        .where('status', isEqualTo: 'waiting')
                        .where('access', isEqualTo: 'public')
                        .snapshots(),
                    builder: (context, snapshot) {
                      final count =
                          snapshot.hasData ? snapshot.data!.docs.length : 0;
                      return Text(
                        '$count Live',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.blue,
        unselectedLabelColor: Colors.white70,
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: const [
          Tab(
            icon: Icon(Icons.public),
            text: 'Public Battles',
          ),
          Tab(
            icon: Icon(Icons.vpn_key),
            text: 'Join by Code',
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterBar() {
    final hasActiveFilters = _selectedDifficulties.isNotEmpty ||
        _selectedSubjects.isNotEmpty ||
        _selectedModes.isNotEmpty ||
        _minPlayers != null ||
        _maxPlayers != null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Search Bar
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search battles...',
                  hintStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white70),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.toLowerCase();
                  });
                },
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Filter Button
          GestureDetector(
            onTap: _showFilterBottomSheet,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: hasActiveFilters
                    ? Colors.blue
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasActiveFilters
                      ? Colors.blue
                      : Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.tune,
                    color: hasActiveFilters ? Colors.white : Colors.white70,
                  ),
                  if (hasActiveFilters)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Sort Button
          GestureDetector(
            onTap: _showSortOptions,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: const Icon(
                Icons.sort,
                color: Colors.white70,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPublicBattlesTab() {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    return StreamBuilder<QuerySnapshot>(
      stream: _getFilteredBattlesStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildErrorView('Error loading battles: ${snapshot.error}');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingView();
        }

        final battles = snapshot.data?.docs ?? [];

        // Apply client-side filters (search, difficulty, mode, etc.)
        final filteredBattles = _applyClientSideFilters(battles);

        // ⭐ P3.2: Enhanced with AI Recommendations and Popular Battles
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {}); // Trigger rebuild
          },
          child: CustomScrollView(
            slivers: [
              // ⭐ P3.2: AI-Powered Recommendations Section
              if (userId != null)
                SliverToBoxAdapter(
                  child: FutureBuilder<List<BattleRecommendation>>(
                    future: _recommendationService.getRecommendations(
                      userId: userId,
                      limit: 5,
                    ),
                    builder: (context, recSnapshot) {
                      // Handle errors gracefully - don't show error UI, just hide the section
                      if (recSnapshot.hasError) {
                        print('⚠️ Recommendations error: ${recSnapshot.error}');
                        return const SizedBox.shrink();
                      }
                      if (recSnapshot.hasData && recSnapshot.data!.isNotEmpty) {
                        return _buildRecommendationsSection(recSnapshot.data!);
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),

              // ⭐ P3.2: Popular Now Section
              SliverToBoxAdapter(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _recommendationService.getPopularBattles(limit: 3),
                  builder: (context, popularSnapshot) {
                    // Handle errors gracefully - don't show error UI, just hide the section
                    if (popularSnapshot.hasError) {
                      print(
                          '⚠️ Popular battles error: ${popularSnapshot.error}');
                      return const SizedBox.shrink();
                    }
                    if (popularSnapshot.hasData &&
                        popularSnapshot.data!.isNotEmpty) {
                      return _buildPopularBattlesSection(popularSnapshot.data!);
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),

              // ⭐ All Battles Section Header
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'All Available Battles',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              // ⭐ All Battles List
              if (filteredBattles.isEmpty)
                SliverFillRemaining(
                  child: _buildEmptyView(
                    hasFilters: _searchQuery.isNotEmpty ||
                        _selectedDifficulties.isNotEmpty ||
                        _selectedSubjects.isNotEmpty ||
                        _selectedModes.isNotEmpty ||
                        _minPlayers != null ||
                        _maxPlayers != null,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final battleData = filteredBattles[index].data()
                            as Map<String, dynamic>;
                        final battle = EnhancedBattle.fromMap(battleData);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: BattleCardWidget(
                            battle: battle,
                            onJoin: () => _joinBattle(battle.id),
                          ),
                        );
                      },
                      childCount: filteredBattles.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildJoinByCodeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 32),

          // Illustration
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(100),
            ),
            child: const Icon(
              Icons.qr_code_scanner,
              size: 100,
              color: Colors.white60,
            ),
          ),

          const SizedBox(height: 32),

          // Title
          const Text(
            'Join Private Battle',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Enter the 6-digit battle code shared by your host',
            style: TextStyle(color: Colors.white70, fontSize: 16),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 32),

          // Code Input
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextField(
                    controller: _codeController,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8,
                    ),
                    maxLength: 6,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'ABC123',
                      hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        letterSpacing: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white30),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white30),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: Colors.white, width: 2),
                      ),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isJoining ? null : _joinByCode,
                      icon: _isJoining
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.login),
                      label: Text(_isJoining ? 'Joining...' : 'Join Battle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Scan QR option
          GlassCard(
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BattleQrScannerScreen(),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_scanner,
                        color: Theme.of(context).colorScheme.onSurface),
                    const SizedBox(width: 12),
                    Text(
                      'Scan QR Code Instead',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Get Firestore stream with basic filters
  Stream<QuerySnapshot> _getFilteredBattlesStream() {
    var query = FirebaseFirestore.instance
        .collection('battles')
        .where('status', isEqualTo: 'waiting')
        .where('access', isEqualTo: 'public')
        .limit(50);

    // Apply sorting
    switch (_sortBy) {
      case 'newest':
        query = query.orderBy('createdAt', descending: true);
        break;
      case 'oldest':
        query = query.orderBy('createdAt', descending: false);
        break;
      default:
        query = query.orderBy('createdAt', descending: true);
    }

    return query.snapshots();
  }

  /// Apply client-side filters (search, difficulty, mode, players)
  List<QueryDocumentSnapshot> _applyClientSideFilters(
      List<QueryDocumentSnapshot> battles) {
    var filtered = battles;

    // Search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final name = (data['name'] as String? ?? '').toLowerCase();
        final subject = (data['subject'] as String? ?? '').toLowerCase();
        return name.contains(_searchQuery) || subject.contains(_searchQuery);
      }).toList();
    }

    // Difficulty filter
    if (_selectedDifficulties.isNotEmpty) {
      filtered = filtered.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final difficultyStr = data['difficulty'] as String? ?? '';
        final difficulty = BattleDifficulty.values.firstWhere(
          (d) => d.toString().split('.').last == difficultyStr,
          orElse: () => BattleDifficulty.easy,
        );
        return _selectedDifficulties.contains(difficulty);
      }).toList();
    }

    // Subject filter
    if (_selectedSubjects.isNotEmpty) {
      filtered = filtered.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final subject = data['subject'] as String? ?? '';
        return _selectedSubjects.contains(subject);
      }).toList();
    }

    // Mode filter
    if (_selectedModes.isNotEmpty) {
      filtered = filtered.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final modeStr = data['mode'] as String? ?? 'simultaneous';
        final mode = BattleMode.values.firstWhere(
          (m) => m.toString().split('.').last == modeStr,
          orElse: () => BattleMode.simultaneous,
        );
        return _selectedModes.contains(mode);
      }).toList();
    }

    // Player count filter
    if (_minPlayers != null || _maxPlayers != null) {
      filtered = filtered.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final participants = data['participants'] as List? ?? [];
        final count = participants.length;

        if (_minPlayers != null && count < _minPlayers!) return false;
        if (_maxPlayers != null && count > _maxPlayers!) return false;
        return true;
      }).toList();
    }

    // Apply sorting for client-side options
    if (_sortBy == 'most_players') {
      filtered.sort((a, b) {
        final aData = a.data() as Map<String, dynamic>;
        final bData = b.data() as Map<String, dynamic>;
        final aCount = (aData['participants'] as List? ?? []).length;
        final bCount = (bData['participants'] as List? ?? []).length;
        return bCount.compareTo(aCount);
      });
    }

    return filtered;
  }

  /// Show filter bottom sheet
  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildFilterBottomSheet(),
    );
  }

  /// Show sort options menu
  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildSortBottomSheet(),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 16),
          Text(
            'Loading battles...',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }

  /// Build filter bottom sheet
  Widget _buildFilterBottomSheet() {
    return StatefulBuilder(
      builder: (context, setModalState) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.15),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.15),
              ],
            ),
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return Column(
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filter Battles',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              _selectedDifficulties.clear();
                              _selectedSubjects.clear();
                              _selectedModes.clear();
                              _minPlayers = null;
                              _maxPlayers = null;
                            });
                            setState(() {});
                          },
                          child: Text(
                            'Clear All',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Scrollable content
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        // Difficulty Filter
                        _buildFilterSection(
                          'Difficulty',
                          BattleDifficulty.values.map((d) {
                            return FilterChipItem(
                              label: d.displayName,
                              selected: _selectedDifficulties.contains(d),
                              onSelected: (selected) {
                                setModalState(() {
                                  if (selected) {
                                    _selectedDifficulties.add(d);
                                  } else {
                                    _selectedDifficulties.remove(d);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),

                        // Mode Filter
                        _buildFilterSection(
                          'Battle Mode',
                          BattleMode.values.map((m) {
                            return FilterChipItem(
                              label: m.displayName,
                              selected: _selectedModes.contains(m),
                              onSelected: (selected) {
                                setModalState(() {
                                  if (selected) {
                                    _selectedModes.add(m);
                                  } else {
                                    _selectedModes.remove(m);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),

                        // Popular Subjects Filter
                        _buildFilterSection(
                          'Subject',
                          [
                            'Mathematics',
                            'Science',
                            'Physics',
                            'Chemistry',
                            'Biology',
                            'History',
                            'Geography',
                            'English',
                            'Computer Science',
                          ].map((subject) {
                            return FilterChipItem(
                              label: subject,
                              selected: _selectedSubjects.contains(subject),
                              onSelected: (selected) {
                                setModalState(() {
                                  if (selected) {
                                    _selectedSubjects.add(subject);
                                  } else {
                                    _selectedSubjects.remove(subject);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 24),

                        // Player Count Filter
                        const Text(
                          'Current Players',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildPlayerCountField(
                                'Min',
                                _minPlayers,
                                (value) {
                                  setModalState(() {
                                    _minPlayers = value?.isEmpty ?? true
                                        ? null
                                        : int.tryParse(value!);
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildPlayerCountField(
                                'Max',
                                _maxPlayers,
                                (value) {
                                  setModalState(() {
                                    _maxPlayers = value?.isEmpty ?? true
                                        ? null
                                        : int.tryParse(value!);
                                  });
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),

                  // Apply Button
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {}); // Apply filters
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Apply Filters',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFilterSection(String title, List<FilterChipItem> chips) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: chips.map((chip) {
            return FilterChip(
              label: Text(chip.label),
              selected: chip.selected,
              onSelected: chip.onSelected,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              selectedColor: Colors.blue,
              labelStyle: TextStyle(
                color: chip.selected ? Colors.white : Colors.white70,
                fontWeight: chip.selected ? FontWeight.bold : FontWeight.normal,
              ),
              checkmarkColor: Colors.white,
              side: BorderSide(
                color: chip.selected
                    ? Colors.blue
                    : Colors.white.withValues(alpha: 0.2),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPlayerCountField(
      String label, int? value, Function(String?) onChanged) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        style: const TextStyle(color: Colors.white),
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          border: InputBorder.none,
          counterText: '',
        ),
        controller: TextEditingController(
          text: value?.toString() ?? '',
        ),
        onChanged: onChanged,
        maxLength: 2,
      ),
    );
  }

  /// Build sort bottom sheet
  Widget _buildSortBottomSheet() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
            Theme.of(context).colorScheme.secondary.withValues(alpha: 0.15),
            Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.15),
          ],
        ),
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Text(
            'Sort By',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          _buildSortOption('Newest First', 'newest', Icons.access_time),
          _buildSortOption('Oldest First', 'oldest', Icons.history),
          _buildSortOption('Most Players', 'most_players', Icons.people),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSortOption(String label, String value, IconData icon) {
    final isSelected = _sortBy == value;
    return InkWell(
      onTap: () {
        setState(() {
          _sortBy = value;
        });
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView({bool hasFilters = false}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(60),
            ),
            child: Icon(
              hasFilters ? Icons.search_off : Icons.sports_esports,
              size: 60,
              color: Colors.white60,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            hasFilters ? 'No Battles Match Filters' : 'No Active Battles',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasFilters
                ? 'Try adjusting your filters'
                : 'Be the first to create one!',
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 24),
          if (hasFilters)
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _searchQuery = '';
                  _searchController.clear();
                  _selectedDifficulties.clear();
                  _selectedSubjects.clear();
                  _selectedModes.clear();
                  _minPlayers = null;
                  _maxPlayers = null;
                });
              },
              icon: const Icon(Icons.clear_all),
              label: const Text('Clear Filters'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            )
          else
            ElevatedButton.icon(
              onPressed: () => _navigateToCreateBattle(context),
              icon: const Icon(Icons.add),
              label: const Text('Create Battle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String message) {
    // 🔧 IMPROVED: More helpful error messages
    String displayMessage = message;
    String suggestion = 'Try again in a moment.';

    if (message.contains('index')) {
      displayMessage = 'Database is being set up';
      suggestion =
          'This usually takes a few minutes. Please wait and try again.';
    } else if (message.contains('permission')) {
      displayMessage = 'Access denied';
      suggestion = 'Please sign in again to continue.';
    } else if (message.contains('network') || message.contains('unavailable')) {
      displayMessage = 'Connection error';
      suggestion = 'Check your internet connection and try again.';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            displayMessage,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              suggestion,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToCreateBattle(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CreateBattleWizardScreen(),
      ),
    );
  }

  Future<void> _joinBattle(String battleId) async {
    setState(() => _isJoining = true);

    final error = await _battleService.joinBattle(battleId);

    setState(() => _isJoining = false);

    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Successfully joined battle!'),
          backgroundColor: Colors.green,
        ),
      );
      // Navigate to waiting room
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => WaitingRoomScreen(battleId: battleId),
        ),
      );
    }
  }

  Future<void> _joinByCode() async {
    final code = _codeController.text.trim().toUpperCase();

    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a battle code'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Battle code must be 6 characters'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // ⭐ PHASE 2.2: Enhanced join feedback with loading states

    // Show loading dialog with animated progress
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated loading spinner
                const SizedBox(
                  width: 60,
                  height: 60,
                  child: CircularProgressIndicator(
                    strokeWidth: 4,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                  ),
                ),
                const SizedBox(height: 20),
                // Progress message
                const Text(
                  'Validating Code...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Searching for battle: $code',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                // Animated dots
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(seconds: 2),
                  builder: (context, value, child) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) {
                        final delay = index * 0.33;
                        final dotValue = (value - delay).clamp(0.0, 1.0);
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: dotValue),
                          ),
                        );
                      }),
                    );
                  },
                  onEnd: () {
                    // Loop animation
                    if (mounted) {
                      setState(() {});
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    setState(() => _isJoining = true);

    try {
      // Find battle by code
      final snapshot = await FirebaseFirestore.instance
          .collection('battles')
          .where('battleCode', isEqualTo: code)
          .limit(1)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isEmpty) {
        // Close loading dialog
        Navigator.of(context).pop();

        setState(() => _isJoining = false);

        // Show error
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white),
                SizedBox(width: 12),
                Expanded(
                  child:
                      Text('Battle not found. Check the code and try again.'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final battleId = snapshot.docs.first.id;
      final battleData = snapshot.docs.first.data();
      final battleName = battleData['name'] ?? 'Battle';

      // Update loading message
      Navigator.of(context).pop(); // Close "Validating" dialog

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 60,
                    height: 60,
                    child: CircularProgressIndicator(
                      strokeWidth: 4,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Battle Found!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Joining "$battleName"...',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Attempt to join
      final error = await _battleService.joinBattle(battleId);

      setState(() => _isJoining = false);

      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();

      if (error != null) {
        // Show error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(error),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        // ⭐ SUCCESS: Show match found confirmation
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Success icon with animation
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.green.withValues(alpha: 0.2),
                            border: Border.all(color: Colors.green, width: 3),
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 50,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '🎉 Battle Joined!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Entering "$battleName"...',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );

        _codeController.clear();

        // Wait 1.5 seconds to show success, then navigate
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (!mounted) return;
          Navigator.of(context).pop(); // Close success dialog
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => WaitingRoomScreen(battleId: battleId),
            ),
          );
        });
      }
    } catch (e) {
      setState(() => _isJoining = false);

      if (!mounted) return;

      // Close loading dialog if still open
      Navigator.of(context).pop();

      // Show error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Error: $e'),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// ⭐ P3.2: Build AI-Powered Recommendations Section
  Widget _buildRecommendationsSection(
      List<BattleRecommendation> recommendations) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Icon(Icons.stars, color: Colors.amber, size: 24),
              SizedBox(width: 8),
              Text(
                'Recommended for You',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: recommendations.length,
            itemBuilder: (context, index) {
              final rec = recommendations[index];
              return Container(
                width: 280,
                margin: const EdgeInsets.only(right: 12),
                child: GlassCard(
                  child: InkWell(
                    onTap: () => _joinBattle(rec.battleId),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      color: Colors.amber,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${(rec.score * 100).toStringAsFixed(0)}% Match',
                                      style: const TextStyle(
                                        color: Colors.amber,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getDifficultyColor(rec.difficulty),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  rec.difficulty.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            rec.subject,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            rec.reasons.first,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              Icon(
                                Icons.people,
                                color: Colors.white.withValues(alpha: 0.7),
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${rec.participantCount} players',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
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
          ),
        ),
      ],
    );
  }

  /// ⭐ P3.2: Build Popular Battles Section
  Widget _buildPopularBattlesSection(
      List<Map<String, dynamic>> popularBattles) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Icon(Icons.trending_up, color: Colors.orange, size: 24),
              SizedBox(width: 8),
              Text(
                'Popular Now',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: popularBattles.length,
            itemBuilder: (context, index) {
              final popularData = popularBattles[index];
              final battleData = popularData['battle'] as Map<String, dynamic>;
              final battle = EnhancedBattle.fromMap(battleData);
              final popularityScore = popularData['popularityScore'] as double;

              return Container(
                width: 260,
                margin: const EdgeInsets.only(right: 12),
                child: GlassCard(
                  child: InkWell(
                    onTap: () => _joinBattle(popularData['battleId']),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.local_fire_department,
                                      color: Colors.orange,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${(popularityScore * 100).toStringAsFixed(0)}% Hot',
                                      style: const TextStyle(
                                        color: Colors.orange,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            battle.subject,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.visibility,
                                color: Colors.white.withValues(alpha: 0.7),
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${popularData['viewCount']} views',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Icon(
                                Icons.people,
                                color: Colors.white.withValues(alpha: 0.7),
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${popularData['participantCount']} players',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 12,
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
          ),
        ),
      ],
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

/// Helper class for filter chips
class FilterChipItem {
  final String label;
  final bool selected;
  final Function(bool) onSelected;

  FilterChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });
}
