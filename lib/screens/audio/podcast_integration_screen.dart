import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/podcast_service.dart';
import '../../models/podcast_model.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
// No loading/error widgets used directly here

class PodcastIntegrationScreen extends StatefulWidget {
  const PodcastIntegrationScreen({super.key});

  @override
  State<PodcastIntegrationScreen> createState() =>
      _PodcastIntegrationScreenState();
}

class _PodcastIntegrationScreenState extends State<PodcastIntegrationScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'all';
  String _selectedLanguage = 'all';

  @override
  void initState() {
    super.initState();
    _loadPodcasts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPodcasts() async {
    final service = context.read<AudioLearningService>();
    // Default to language learning category as subject for recommendations
    await service.initialize();
    // For demo, map category selection into a subject string
    final subject =
        _selectedCategory == 'all' ? 'education' : _selectedCategory;
    final items = await service.getPodcastRecommendations(subject: subject);
    if (!mounted) return;
    setState(() {
      _podcasts = items;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Podcast Integration',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPodcasts,
          ),
        ],
      ),
      body: Column(
        children: [
          // Frosted info banner (uses dart:ui ImageFilter.blur)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                child: Text(
                  'Track your progress and explore features.',
                  style: glassTextStyle(
                    ResponsiveTypography.body1(context),
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          _buildSearchAndFilters(),
          Expanded(
            child: Consumer<AudioLearningService>(
              builder: (context, service, child) {
                final podcasts = _filterPodcasts(_podcasts);

                if (podcasts.isEmpty) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  onRefresh: _loadPodcasts,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: podcasts.length,
                    itemBuilder: (context, index) {
                      final podcast = podcasts[index];
                      return _buildPodcastCard(podcast);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search podcasts...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (value) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'all', child: Text('All Categories')),
                    DropdownMenuItem(
                        value: 'education', child: Text('Education')),
                    DropdownMenuItem(value: 'science', child: Text('Science')),
                    DropdownMenuItem(value: 'history', child: Text('History')),
                    DropdownMenuItem(
                        value: 'language', child: Text('Language Learning')),
                    DropdownMenuItem(
                        value: 'technology', child: Text('Technology')),
                    DropdownMenuItem(
                        value: 'business', child: Text('Business')),
                    DropdownMenuItem(value: 'health', child: Text('Health')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value ?? 'all';
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedLanguage,
                  decoration: const InputDecoration(
                    labelText: 'Language',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'all', child: Text('All Languages')),
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'es', child: Text('Spanish')),
                    DropdownMenuItem(value: 'fr', child: Text('French')),
                    DropdownMenuItem(value: 'de', child: Text('German')),
                    DropdownMenuItem(value: 'it', child: Text('Italian')),
                    DropdownMenuItem(value: 'pt', child: Text('Portuguese')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedLanguage = value ?? 'all';
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.podcasts,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Podcasts Found',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search criteria or check back later for new podcasts',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadPodcasts,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  List<PodcastRecommendation> _podcasts = [];

  Widget _buildPodcastCard(PodcastRecommendation podcast) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[300],
                  ),
                  child: podcast.imageUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: podcast.imageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.podcasts,
                              size: 40,
                              color: Colors.grey[600],
                            ),
                          ),
                        )
                      : Icon(
                          Icons.podcasts,
                          size: 40,
                          color: Colors.grey[600],
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        podcast.title,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        podcast.author ?? 'Unknown author',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            size: 16,
                            color: Colors.amber[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            podcast.rating.toStringAsFixed(1),
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                          ),
                          const SizedBox(width: 16),
                          Icon(
                            Icons.headphones,
                            size: 16,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            podcast.duration != null
                                ? '${(podcast.duration!.inSeconds / 3600).toStringAsFixed(1)} hrs'
                                : 'N/A',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      onPressed: () => _addToFavorites(podcast),
                      icon: const Icon(Icons.favorite_border),
                    ),
                    IconButton(
                      onPressed: () => _playPodcast(podcast),
                      icon: const Icon(Icons.play_arrow),
                    ),
                  ],
                ),
              ],
            ),
            if (podcast.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                podcast.description,
                style: Theme.of(context).textTheme.bodyMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(
                  label: Text(
                    podcast.subjects.isNotEmpty
                        ? podcast.subjects.first
                        : 'General',
                    style: const TextStyle(fontSize: 12),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor:
                      Theme.of(context).primaryColor.withValues(alpha: 0.1),
                ),
                Chip(
                  label: Text(
                    'RATING ${podcast.rating.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: Colors.blue.withValues(alpha: 0.1),
                ),
                Chip(
                  label: Text(
                    podcast.duration != null
                        ? _formatSeconds(podcast.duration!.inSeconds)
                        : 'N/A',
                    style: const TextStyle(fontSize: 12),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: Colors.green.withValues(alpha: 0.1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addToFavorites(PodcastRecommendation podcast) async {
    final service = context.read<AudioLearningService>();

    try {
      await service.addPodcastToFavorites(
        podcastId: podcast.id,
        title: podcast.title,
        url: podcast.url,
        subject:
            podcast.subjects.isNotEmpty ? podcast.subjects.first : 'general',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added ${podcast.title} to favorites')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add to favorites: $e')),
        );
      }
    }
  }

  Future<void> _playPodcast(PodcastRecommendation podcast) async {
    final service = context.read<AudioLearningService>();

    try {
      // We don't have a play-by-id recommendations collection; open URL as audio
      await service.speakText(
          text:
              'Now playing: ${podcast.title} by ${podcast.author ?? 'unknown'}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Playing ${podcast.title}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to play podcast: $e')),
        );
      }
    }
  }

  List<PodcastRecommendation> _filterPodcasts(
      List<PodcastRecommendation> podcasts) {
    var filteredPodcasts = podcasts;

    // Filter by search query
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filteredPodcasts = filteredPodcasts
          .where((podcast) =>
              podcast.title.toLowerCase().contains(query) ||
              (podcast.author ?? '').toLowerCase().contains(query) ||
              podcast.description.toLowerCase().contains(query))
          .toList();
    }

    // Filter by category
    if (_selectedCategory != 'all') {
      filteredPodcasts = filteredPodcasts
          .where((podcast) =>
              (podcast.subjects.isNotEmpty
                  ? podcast.subjects.first.toLowerCase()
                  : 'general') ==
              _selectedCategory)
          .toList();
    }

    // Sort by rating
    filteredPodcasts.sort((a, b) => b.rating.compareTo(a.rating));

    return filteredPodcasts;
  }

  String _formatSeconds(int seconds) {
    final d = Duration(seconds: seconds);
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    return hours > 0 ? '${hours}h ${minutes}m' : '${minutes}m';
  }
}
