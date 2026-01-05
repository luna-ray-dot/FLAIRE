import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Marketplace Notification Preferences Screen
/// Allows users to customize which marketplace notifications they receive
class MarketplaceNotificationPreferencesScreen extends StatefulWidget {
  final String userId;

  const MarketplaceNotificationPreferencesScreen({
    super.key,
    required this.userId,
  });

  @override
  State<MarketplaceNotificationPreferencesScreen> createState() =>
      _MarketplaceNotificationPreferencesScreenState();
}

class _MarketplaceNotificationPreferencesScreenState
    extends State<MarketplaceNotificationPreferencesScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = true;
  Map<String, bool> _preferences = {};

  // Default preferences
  final Map<String, NotificationPreference> _defaultPreferences = {
    // Creator Notifications
    'itemPublished': NotificationPreference(
      title: 'Item Published',
      description: 'When your item goes live in the marketplace',
      category: 'Creator',
      icon: Icons.publish,
      defaultEnabled: true,
    ),
    'itemPurchased': NotificationPreference(
      title: 'Item Purchased',
      description: 'When someone buys your item',
      category: 'Creator',
      icon: Icons.attach_money,
      defaultEnabled: true,
    ),
    'itemComment': NotificationPreference(
      title: 'New Comments',
      description: 'When someone comments on your item',
      category: 'Creator',
      icon: Icons.comment,
      defaultEnabled: true,
    ),
    'itemRating': NotificationPreference(
      title: 'New Ratings',
      description: 'When someone rates your item',
      category: 'Creator',
      icon: Icons.star,
      defaultEnabled: true,
    ),
    'revenueMilestone': NotificationPreference(
      title: 'Revenue Milestones',
      description: 'When you reach earnings achievements',
      category: 'Creator',
      icon: Icons.celebration,
      defaultEnabled: true,
    ),
    'qualityScoreUpdated': NotificationPreference(
      title: 'Quality Score Updates',
      description: 'When your item quality score changes',
      category: 'Creator',
      icon: Icons.analytics,
      defaultEnabled: true,
    ),
    'itemModerated': NotificationPreference(
      title: 'Moderation Alerts',
      description: 'When your item moderation status changes',
      category: 'Creator',
      icon: Icons.gavel,
      defaultEnabled: true,
    ),
    'itemTrending': NotificationPreference(
      title: 'Trending Alerts',
      description: 'When your item starts trending',
      category: 'Creator',
      icon: Icons.trending_up,
      defaultEnabled: true,
    ),
    'itemFollowed': NotificationPreference(
      title: 'Item Follows',
      description: 'When someone follows your item',
      category: 'Creator',
      icon: Icons.visibility,
      defaultEnabled: false,
    ),
    'itemWishlisted': NotificationPreference(
      title: 'Wishlist Additions',
      description: 'When someone adds your item to their wishlist',
      category: 'Creator',
      icon: Icons.favorite,
      defaultEnabled: false,
    ),

    // Buyer Notifications
    'itemUnlocked': NotificationPreference(
      title: 'Purchase Confirmations',
      description: 'When you successfully unlock an item',
      category: 'Buyer',
      icon: Icons.lock_open,
      defaultEnabled: true,
    ),
    'itemVersionUpdate': NotificationPreference(
      title: 'Version Updates',
      description: 'When purchased items have new versions',
      category: 'Buyer',
      icon: Icons.update,
      defaultEnabled: true,
    ),
    'itemPriceChanged': NotificationPreference(
      title: 'Price Changes',
      description: 'When wishlisted items change price',
      category: 'Buyer',
      icon: Icons.price_change,
      defaultEnabled: true,
    ),
    'creatorNewItem': NotificationPreference(
      title: 'New Items from Creators',
      description: 'When followed creators publish new items',
      category: 'Buyer',
      icon: Icons.new_releases,
      defaultEnabled: true,
    ),
    'similarItemsAvailable': NotificationPreference(
      title: 'Recommendations',
      description: 'Personalized item recommendations',
      category: 'Buyer',
      icon: Icons.recommend,
      defaultEnabled: false,
    ),
  };

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('settings')
          .doc('marketplace_notification_preferences')
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _preferences = Map<String, bool>.from(
            data.map((key, value) => MapEntry(key, value as bool)),
          );
        });
      } else {
        // Set defaults
        setState(() {
          _preferences = _defaultPreferences.map(
            (key, value) => MapEntry(key, value.defaultEnabled),
          );
        });
      }
    } catch (e) {
      Logger.error('Error loading notification preferences: $e');
      // Set defaults on error
      setState(() {
        _preferences = _defaultPreferences.map(
          (key, value) => MapEntry(key, value.defaultEnabled),
        );
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _savePreference(String key, bool value) async {
    try {
      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('settings')
          .doc('marketplace_notification_preferences')
          .set({key: value}, SetOptions(merge: true));

      setState(() {
        _preferences[key] = value;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preference saved'),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      Logger.error('Error saving notification preference: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error saving preference'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _enableAll() async {
    try {
      final allEnabled =
          _defaultPreferences.map((key, _) => MapEntry(key, true));

      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('settings')
          .doc('marketplace_notification_preferences')
          .set(allEnabled);

      setState(() {
        _preferences = allEnabled;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications enabled')),
      );
    } catch (e) {
      Logger.error('Error enabling all notifications: $e');
    }
  }

  Future<void> _disableAll() async {
    try {
      final allDisabled =
          _defaultPreferences.map((key, _) => MapEntry(key, false));

      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('settings')
          .doc('marketplace_notification_preferences')
          .set(allDisabled);

      setState(() {
        _preferences = allDisabled;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications disabled')),
      );
    } catch (e) {
      Logger.error('Error disabling all notifications: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return GradientScaffold(
        appBar: AppBar(title: const Text('Marketplace Notifications')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final categorizedPrefs = <String, List<String>>{};
    for (final entry in _defaultPreferences.entries) {
      final category = entry.value.category;
      if (!categorizedPrefs.containsKey(category)) {
        categorizedPrefs[category] = [];
      }
      categorizedPrefs[category]!.add(entry.key);
    }

    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Marketplace Notifications'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'enable_all') {
                _enableAll();
              } else if (value == 'disable_all') {
                _disableAll();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'enable_all',
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 20),
                    SizedBox(width: 8),
                    Text('Enable All'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'disable_all',
                child: Row(
                  children: [
                    Icon(Icons.cancel, size: 20),
                    SizedBox(width: 8),
                    Text('Disable All'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Customize Your Marketplace Notifications',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose which notifications you want to receive for marketplace activities',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),

          // Creator Notifications
          if (categorizedPrefs.containsKey('Creator')) ...[
            _buildCategoryHeader('Creator Notifications', Icons.store),
            ...categorizedPrefs['Creator']!.map((key) {
              final pref = _defaultPreferences[key]!;
              return _buildPreferenceItem(key, pref);
            }),
          ],

          const Divider(height: 32, thickness: 2),

          // Buyer Notifications
          if (categorizedPrefs.containsKey('Buyer')) ...[
            _buildCategoryHeader('Buyer Notifications', Icons.shopping_bag),
            ...categorizedPrefs['Buyer']!.map((key) {
              final pref = _defaultPreferences[key]!;
              return _buildPreferenceItem(key, pref);
            }),
          ],

          const SizedBox(height: 32),

          // Info Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 48,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'About Notifications',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'These preferences control both in-app and push notifications. '
                      'Changes take effect immediately.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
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

  Widget _buildCategoryHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 24, color: Theme.of(context).primaryColor),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceItem(String key, NotificationPreference pref) {
    final isEnabled = _preferences[key] ?? pref.defaultEnabled;

    return ListTile(
      leading: Icon(pref.icon,
          color: isEnabled ? Theme.of(context).primaryColor : Colors.grey),
      title: Text(pref.title),
      subtitle: Text(
        pref.description,
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Switch(
        value: isEnabled,
        onChanged: (value) => _savePreference(key, value),
      ),
      onTap: () => _savePreference(key, !isEnabled),
    );
  }
}

/// Notification preference model
class NotificationPreference {
  final String title;
  final String description;
  final String category;
  final IconData icon;
  final bool defaultEnabled;

  NotificationPreference({
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.defaultEnabled,
  });
}
