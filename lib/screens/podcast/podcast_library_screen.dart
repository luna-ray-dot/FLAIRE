import 'dart:ui';
import 'package:flutter/material.dart';
import '../../models/podcast/podcast.dart';
import '../../services/podcast/podcast_service.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';

class PodcastLibraryScreen extends StatefulWidget {
  const PodcastLibraryScreen({super.key});

  @override
  State<PodcastLibraryScreen> createState() => _PodcastLibraryScreenState();
}

class _PodcastLibraryScreenState extends State<PodcastLibraryScreen> {
  final PodcastService _podcastService = PodcastService();
  String _searchQuery = '';
  PodcastQuality? _filterQuality;
  PodcastLength? _filterLength;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF1A237E),
                  const Color(0xFF4A148C),
                  const Color(0xFF880E4F),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  _buildSearchBar(),
                  _buildFilterChips(),
                  Expanded(
                    child: StreamBuilder<List<Podcast>>(
                      stream: _podcastService.getUserPodcasts(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child:
                                CircularProgressIndicator(color: Colors.white),
                          );
                        }

                        if (snapshot.hasError) {
                          return _buildErrorState(snapshot.error.toString());
                        }

                        final podcasts = snapshot.data ?? [];
                        final filteredPodcasts = _filterPodcasts(podcasts);

                        if (filteredPodcasts.isEmpty) {
                          return _buildEmptyState();
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 100),
                          child: _buildPodcastGrid(filteredPodcasts),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Glassmorphic bottom navigation
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GlassmorphicBottomNav(
              currentRoute: AppRouter.podcastLibraryRoute,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Text(
            'My Podcasts',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search podcasts...',
                hintStyle:
                    TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                prefixIcon: Icon(
                  Icons.search,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          _buildFilterChip(
            label: 'All',
            isSelected: _filterQuality == null && _filterLength == null,
            onTap: () {
              setState(() {
                _filterQuality = null;
                _filterLength = null;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Standard',
            isSelected: _filterQuality == PodcastQuality.standard,
            onTap: () {
              setState(() {
                _filterQuality = _filterQuality == PodcastQuality.standard
                    ? null
                    : PodcastQuality.standard;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Premium',
            isSelected: _filterQuality == PodcastQuality.premium,
            onTap: () {
              setState(() {
                _filterQuality = _filterQuality == PodcastQuality.premium
                    ? null
                    : PodcastQuality.premium;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Short',
            isSelected: _filterLength == PodcastLength.short,
            onTap: () {
              setState(() {
                _filterLength = _filterLength == PodcastLength.short
                    ? null
                    : PodcastLength.short;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Average',
            isSelected: _filterLength == PodcastLength.average,
            onTap: () {
              setState(() {
                _filterLength = _filterLength == PodcastLength.average
                    ? null
                    : PodcastLength.average;
              });
            },
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Long',
            isSelected: _filterLength == PodcastLength.long,
            onTap: () {
              setState(() {
                _filterLength = _filterLength == PodcastLength.long
                    ? null
                    : PodcastLength.long;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  List<Podcast> _filterPodcasts(List<Podcast> podcasts) {
    return podcasts.where((podcast) {
      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!podcast.title.toLowerCase().contains(query) &&
            !(podcast.documentName?.toLowerCase().contains(query) ?? false)) {
          return false;
        }
      }

      // Quality filter
      if (_filterQuality != null && podcast.quality != _filterQuality) {
        return false;
      }

      // Length filter
      if (_filterLength != null && podcast.length != _filterLength) {
        return false;
      }

      return true;
    }).toList();
  }

  Widget _buildPodcastGrid(List<Podcast> podcasts) {
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.75,
      ),
      itemCount: podcasts.length,
      itemBuilder: (context, index) {
        return _buildPodcastCard(podcasts[index]);
      },
    );
  }

  Widget _buildPodcastCard(Podcast podcast) {
    return GestureDetector(
      onTap: () {
        if (podcast.isCompleted) {
          Navigator.pushNamed(
            context,
            AppRouter.podcastPlayerRoute,
            arguments: podcast.id,
          );
        }
      },
      onLongPress: () => _showPodcastOptions(podcast),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Thumbnail area
                    Expanded(
                      flex: 3,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _getThumbnailColors(podcast),
                          ),
                        ),
                        child: Center(
                          child: _getPodcastIcon(podcast),
                        ),
                      ),
                    ),

                    // Info area
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Title
                            Text(
                              podcast.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),

                            // Duration and quality badges
                            Row(
                              children: [
                                if (podcast.isCompleted) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.access_time,
                                          size: 12,
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          podcast.formattedDuration,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.8),
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                if (podcast.quality == PodcastQuality.premium)
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.amber.withValues(alpha: 0.3),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Icon(
                                      Icons.workspace_premium,
                                      size: 14,
                                      color: Colors.amber[300],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Status overlay
                if (podcast.isProcessing)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              value:
                                  podcast.status.progressPercentage.toDouble() /
                                      100,
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getProgressColor(
                                  podcast.status.progressPercentage.toDouble(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${podcast.status.progressPercentage}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Failed overlay
                if (podcast.isFailed)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.error_outline,
                          size: 40,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ),

                // Play overlay for completed
                if (podcast.isCompleted)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 20,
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

  Widget _getPodcastIcon(Podcast podcast) {
    if (podcast.isProcessing) {
      return const Icon(Icons.hourglass_empty, size: 48, color: Colors.white70);
    } else if (podcast.isFailed) {
      return const Icon(Icons.error_outline, size: 48, color: Colors.red);
    } else {
      return const Icon(Icons.mic_rounded, size: 48, color: Colors.white);
    }
  }

  List<Color> _getThumbnailColors(Podcast podcast) {
    if (podcast.quality == PodcastQuality.premium) {
      return [const Color(0xFF7B1FA2), const Color(0xFFE91E63)];
    } else {
      return [const Color(0xFF3F51B5), const Color(0xFF1A237E)];
    }
  }

  Color _getProgressColor(double progress) {
    if (progress < 25) return Colors.blue;
    if (progress < 50) return Colors.purple;
    if (progress < 75) return Colors.pink;
    return Colors.green;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.mic_none_rounded,
              size: 80,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 24),
            Text(
              _searchQuery.isNotEmpty ||
                      _filterQuality != null ||
                      _filterLength != null
                  ? 'No podcasts match your filters'
                  : 'No podcasts yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty ||
                      _filterQuality != null ||
                      _filterLength != null
                  ? 'Try adjusting your search or filters'
                  : 'Create your first AI-generated podcast!',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 24),
            const Text(
              'Error Loading Podcasts',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              error,
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showPodcastOptions(Podcast podcast) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A237E).withValues(alpha: 0.95),
              const Color(0xFF4A148C).withValues(alpha: 0.95),
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      podcast.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 20),
                    if (podcast.isCompleted) ...[
                      _buildOptionTile(
                        icon: Icons.play_circle_filled,
                        title: 'Play',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.pushNamed(
                            context,
                            AppRouter.podcastPlayerRoute,
                            arguments: podcast.id,
                          );
                        },
                      ),
                      _buildOptionTile(
                        icon: Icons.share,
                        title: 'Share',
                        onTap: () {
                          Navigator.pop(context);
                          // Share functionality handled in player
                        },
                      ),
                      _buildOptionTile(
                        icon: Icons.edit,
                        title: 'Rename',
                        onTap: () => _showRenameDialog(podcast),
                      ),
                    ],
                    _buildOptionTile(
                      icon: Icons.delete,
                      title: 'Delete',
                      color: Colors.red,
                      onTap: () => _confirmDelete(podcast),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.white),
      title: Text(
        title,
        style: TextStyle(
          color: color ?? Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showRenameDialog(Podcast podcast) {
    Navigator.pop(context);

    final controller = TextEditingController(text: podcast.title);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A237E).withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Rename Podcast',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter new name',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
            enabledBorder: UnderlineInputBorder(
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.white),
            ),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty && newName != podcast.title) {
                try {
                  await _podcastService.updatePodcastTitle(
                    podcast.id,
                    newName,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Podcast renamed successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  Logger.error('Error renaming podcast', null, e);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              } else {
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE91E63),
            ),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Podcast podcast) {
    Navigator.pop(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A237E).withValues(alpha: 0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Podcast?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${podcast.title}"? This action cannot be undone.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _podcastService.deletePodcast(podcast.id);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Podcast deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                Logger.error('Error deleting podcast', null, e);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
