import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Podcast Analytics Screen
/// Displays podcast listening statistics and trends
class PodcastAnalyticsScreen extends StatefulWidget {
  const PodcastAnalyticsScreen({super.key});

  @override
  State<PodcastAnalyticsScreen> createState() => _PodcastAnalyticsScreenState();
}

class _PodcastAnalyticsScreenState extends State<PodcastAnalyticsScreen> {
  bool _isLoading = true;
  String? _userId;

  // Analytics data
  int _totalListened = 0;
  int _totalMinutes = 0;
  int _completedPodcasts = 0;
  List<Map<String, dynamic>> _recentPodcasts = [];
  Map<String, int> _categoryBreakdown = {};

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    _userId = user.uid;

    try {
      // Load podcast history from Firestore
      final historySnapshot = await FirebaseFirestore.instance
          .collection('podcast_history')
          .where('userId', isEqualTo: _userId)
          .orderBy('listenedAt', descending: true)
          .limit(50)
          .get();

      int totalMinutes = 0;
      int completed = 0;
      Map<String, int> categories = {};

      for (var doc in historySnapshot.docs) {
        final data = doc.data();
        final duration = data['durationSeconds'] ?? 0;
        final progress = data['progress'] ?? 0.0;
        final category = data['category'] ?? 'General';

        totalMinutes += ((duration * progress / 60).round()) as int;
        if (progress >= 0.9) completed++;

        categories[category] = (categories[category] ?? 0) + 1;
      }

      setState(() {
        _totalListened = historySnapshot.docs.length;
        _totalMinutes = totalMinutes;
        _completedPodcasts = completed;
        _categoryBreakdown = categories;
        _recentPodcasts =
            historySnapshot.docs.take(5).map((doc) => doc.data()).toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading podcast analytics: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎧 Podcast Analytics'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnalytics,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _userId == null
              ? _buildSignInPrompt()
              : _buildAnalyticsContent(),
    );
  }

  Widget _buildSignInPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.podcasts, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'Sign in to view your podcast analytics',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsContent() {
    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overview Cards
            _buildOverviewSection(),
            const SizedBox(height: 24),

            // Category Breakdown
            if (_categoryBreakdown.isNotEmpty) ...[
              const Text(
                'Categories',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _buildCategoryBreakdown(),
              const SizedBox(height: 24),
            ],

            // Recent Activity
            if (_recentPodcasts.isNotEmpty) ...[
              const Text(
                'Recent Activity',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _buildRecentActivity(),
            ],

            if (_totalListened == 0) _buildEmptyState(),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSection() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Podcasts',
            _totalListened.toString(),
            Icons.podcasts,
            Colors.purple,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Minutes',
            _totalMinutes.toString(),
            Icons.timer,
            Colors.blue,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Completed',
            _completedPodcasts.toString(),
            Icons.check_circle,
            Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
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

  Widget _buildCategoryBreakdown() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: _categoryBreakdown.entries.map((entry) {
            final percentage = (_totalListened > 0)
                ? (entry.value / _totalListened * 100).round()
                : 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.key),
                      Text('$percentage%'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: Colors.grey[300],
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _recentPodcasts.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final podcast = _recentPodcasts[index];
          return ListTile(
            leading: const Icon(Icons.podcasts, color: Colors.purple),
            title: Text(
              podcast['title'] ?? 'Unknown Podcast',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              podcast['category'] ?? 'General',
              style: TextStyle(color: Colors.grey[600]),
            ),
            trailing: Text(
              '${((podcast['progress'] ?? 0.0) * 100).round()}%',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.podcasts, size: 80, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No podcast history yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Start listening to podcasts to see your analytics here',
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
