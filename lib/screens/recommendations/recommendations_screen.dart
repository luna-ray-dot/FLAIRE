import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/content_recommendation_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../navigation/app_router.dart';

/// Screen displaying personalized content recommendations
class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen>
    with SingleTickerProviderStateMixin {
  final ContentRecommendationService _recommendationService =
      ContentRecommendationService();
  late TabController _tabController;

  Map<String, List<Map<String, dynamic>>> _recommendations = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadRecommendations();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRecommendations() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.user;

    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final recommendations = await _recommendationService.getRecommendations(
        userId: user.id,
        limit: 10,
      );

      if (mounted) {
        setState(() {
          _recommendations = recommendations;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Recommendations',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecommendations,
            tooltip: 'Refresh',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Flashcards', icon: Icon(Icons.style, size: 18)),
            Tab(text: 'Groups', icon: Icon(Icons.group, size: 18)),
            Tab(text: 'Practice', icon: Icon(Icons.quiz, size: 18)),
            Tab(text: 'Marketplace', icon: Icon(Icons.shopping_bag, size: 18)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadRecommendations,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildRecommendationsList('flashcards'),
                  _buildRecommendationsList('groups'),
                  _buildRecommendationsList('practice'),
                  _buildRecommendationsList('marketplace'),
                ],
              ),
            ),
    );
  }

  Widget _buildRecommendationsList(String type) {
    final items = _recommendations[type] ?? [];

    if (items.isEmpty) {
      return _buildEmptyState(type);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildRecommendationCard(item, type);
      },
    );
  }

  Widget _buildRecommendationCard(Map<String, dynamic> item, String type) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id ?? '';

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () {
          // Track interaction
          _recommendationService.trackRecommendationInteraction(
            userId: userId,
            recommendationId: item['id'] ?? '',
            recommendationType: type,
            action: 'clicked',
          );

          // Navigate based on type
          _navigateToContent(type, item);
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _getTypeIcon(type),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] ?? item['name'] ?? 'Untitled',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (item['subject'] != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            item['subject'],
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _buildRecommendationBadge(item['recommendationType']),
                ],
              ),
              if (item['description'] != null) ...[
                const SizedBox(height: 12),
                Text(
                  item['description'],
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 14, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      item['reason'] ?? 'Recommended for you',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  _buildMetadata(item, type),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _getTypeIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'flashcards':
        icon = Icons.style;
        color = Colors.blue;
        break;
      case 'groups':
        icon = Icons.group;
        color = Colors.green;
        break;
      case 'practice':
        icon = Icons.quiz;
        color = Colors.orange;
        break;
      case 'marketplace':
        icon = Icons.shopping_bag;
        color = Colors.purple;
        break;
      default:
        icon = Icons.star;
        color = Colors.grey;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  Widget _buildRecommendationBadge(String? type) {
    if (type == null) return const SizedBox.shrink();

    String label;
    Color color;

    switch (type) {
      case 'weak_subject':
        label = 'For You';
        color = Colors.orange;
        break;
      case 'popular':
        label = 'Popular';
        color = Colors.blue;
        break;
      case 'subject_match':
        label = 'Match';
        color = Colors.green;
        break;
      default:
        label = 'New';
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildMetadata(Map<String, dynamic> item, String type) {
    List<Widget> metadata = [];

    if (item['rating'] != null) {
      metadata.add(Row(
        children: [
          const Icon(Icons.star, size: 14, color: Colors.amber),
          const SizedBox(width: 2),
          Text(
            item['rating'].toString(),
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ));
    }

    if (item['memberCount'] != null) {
      metadata.add(Row(
        children: [
          const Icon(Icons.people, size: 14, color: Colors.grey),
          const SizedBox(width: 2),
          Text(
            item['memberCount'].toString(),
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ));
    }

    if (item['cardCount'] != null) {
      metadata.add(Row(
        children: [
          const Icon(Icons.style, size: 14, color: Colors.grey),
          const SizedBox(width: 2),
          Text(
            '${item['cardCount']} cards',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ));
    }

    if (metadata.isEmpty) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: metadata,
    );
  }

  Widget _buildEmptyState(String type) {
    String title;
    String subtitle;
    IconData icon;

    switch (type) {
      case 'flashcards':
        title = 'No Flashcard Recommendations';
        subtitle = 'Study more to get personalized recommendations';
        icon = Icons.style;
        break;
      case 'groups':
        title = 'No Group Recommendations';
        subtitle = 'Set your study subjects to find matching groups';
        icon = Icons.group;
        break;
      case 'practice':
        title = 'No Practice Recommendations';
        subtitle = 'Complete some practice sessions first';
        icon = Icons.quiz;
        break;
      case 'marketplace':
        title = 'No Marketplace Recommendations';
        subtitle = 'Browse the marketplace to see recommendations';
        icon = Icons.shopping_bag;
        break;
      default:
        title = 'No Recommendations';
        subtitle = 'Check back later';
        icon = Icons.info;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToContent(String type, Map<String, dynamic> item) {
    // Navigate based on content type
    switch (type) {
      case 'flashcards':
        // Navigate to flashcard player
        Navigator.pushNamed(
          context,
          AppRouter.flashcardPlayerRoute,
          arguments: {'deckId': item['id']},
        );
        break;
      case 'groups':
        // Navigate to groups screen
        Navigator.pushNamed(context, AppRouter.groupsRoute);
        break;
      case 'practice':
        // Navigate to practice home
        Navigator.pushNamed(context, '/practice');
        break;
      case 'marketplace':
        // Navigate to marketplace
        Navigator.pushNamed(context, AppRouter.marketplaceRoute);
        break;
    }
  }
}
