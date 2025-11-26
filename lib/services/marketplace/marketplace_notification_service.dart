import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';
import '../notifications/notification_service.dart';
import '../../core/services/service_registry.dart';

/// Marketplace Notification Service
/// Handles all in-app and push notifications for marketplace events
///
/// Features:
/// - Item publishing notifications
/// - Purchase/unlock notifications
/// - Comment/rating notifications
/// - Follow/wishlist notifications
/// - Version update notifications
/// - Price change alerts
/// - Revenue milestones
/// - Quality score updates
/// - Moderation status changes
/// - Trending item alerts
class MarketplaceNotificationService {
  factory MarketplaceNotificationService() => _instance;
  MarketplaceNotificationService._internal();
  static final MarketplaceNotificationService _instance =
      MarketplaceNotificationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== CREATOR NOTIFICATIONS ====================

  /// Notify creator that their item was successfully published
  Future<void> notifyItemPublished({
    required String creatorId,
    required String itemId,
    required String itemTitle,
    required String itemType, // 'note' or 'deck'
  }) async {
    try {
      // Check if user has this notification enabled
      if (!await _isNotificationEnabled(
        userId: creatorId,
        notificationType: 'itemPublished',
      )) {
        Logger.info('Notification disabled for user $creatorId: itemPublished');
        return;
      }

      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '✅ Item Published Successfully',
        body:
            'Your ${itemType == 'note' ? 'note' : 'flashcard deck'} "$itemTitle" is now live in the marketplace!',
        type: NotificationType.itemPublished,
        data: {
          'itemId': itemId,
          'itemTitle': itemTitle,
          'itemType': itemType,
          'screen': 'item_detail',
        },
        priority: NotificationPriority.high,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemPublished',
        title: 'Item Published',
        body:
            'Your ${itemType == 'note' ? 'note' : 'deck'} "$itemTitle" is now available',
        data: {'itemId': itemId, 'itemTitle': itemTitle},
      );

      Logger.info('Sent item published notification to creator: $creatorId');
    } catch (e) {
      Logger.error('Error sending item published notification: $e');
    }
  }

  /// Notify creator of new purchase
  Future<void> notifyItemPurchased({
    required String creatorId,
    required String buyerId,
    required String buyerName,
    required String itemId,
    required String itemTitle,
    required int lpEarned,
  }) async {
    try {
      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '💰 Item Purchased!',
        body: '$buyerName purchased "$itemTitle" - You earned $lpEarned LP!',
        type: NotificationType.itemPurchased,
        data: {
          'itemId': itemId,
          'buyerId': buyerId,
          'lpEarned': lpEarned.toString(),
          'screen': 'marketplace_earnings',
        },
        priority: NotificationPriority.high,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemPurchased',
        title: 'Item Purchased',
        body: '$buyerName purchased "$itemTitle" (+$lpEarned LP)',
        data: {
          'itemId': itemId,
          'buyerId': buyerId,
          'lpEarned': lpEarned,
        },
      );

      Logger.info('Sent purchase notification to creator: $creatorId');
    } catch (e) {
      Logger.error('Error sending purchase notification: $e');
    }
  }

  /// Notify creator of new comment on their item
  Future<void> notifyItemComment({
    required String creatorId,
    required String commenterId,
    required String commenterName,
    required String itemId,
    required String itemTitle,
    required String commentText,
  }) async {
    try {
      // Truncate comment if too long
      final displayComment = commentText.length > 50
          ? '${commentText.substring(0, 50)}...'
          : commentText;

      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '💬 New Comment on "$itemTitle"',
        body: '$commenterName: $displayComment',
        type: NotificationType.itemComment,
        data: {
          'itemId': itemId,
          'commenterId': commenterId,
          'screen': 'item_detail',
        },
        priority: NotificationPriority.normal,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemComment',
        title: 'New Comment',
        body: '$commenterName commented on "$itemTitle"',
        data: {'itemId': itemId, 'commenterId': commenterId},
      );

      Logger.info('Sent comment notification to creator: $creatorId');
    } catch (e) {
      Logger.error('Error sending comment notification: $e');
    }
  }

  /// Notify creator of new rating/review
  Future<void> notifyItemRating({
    required String creatorId,
    required String reviewerId,
    required String reviewerName,
    required String itemId,
    required String itemTitle,
    required double rating,
    String? reviewText,
  }) async {
    try {
      final stars = '⭐' * rating.round();
      final body = reviewText != null
          ? '$reviewerName rated "$itemTitle" $stars: ${reviewText.length > 40 ? '${reviewText.substring(0, 40)}...' : reviewText}'
          : '$reviewerName rated "$itemTitle" $stars';

      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '⭐ New Rating!',
        body: body,
        type: NotificationType.itemRating,
        data: {
          'itemId': itemId,
          'reviewerId': reviewerId,
          'rating': rating.toString(),
          'screen': 'item_detail',
        },
        priority: NotificationPriority.normal,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemRating',
        title: 'New Rating',
        body:
            '$reviewerName rated "$itemTitle" (${rating.toStringAsFixed(1)}⭐)',
        data: {'itemId': itemId, 'rating': rating},
      );

      Logger.info('Sent rating notification to creator: $creatorId');
    } catch (e) {
      Logger.error('Error sending rating notification: $e');
    }
  }

  /// Notify creator of revenue milestone
  Future<void> notifyRevenueMilestone({
    required String creatorId,
    required int totalRevenue,
    required int milestone, // e.g., 100, 500, 1000
  }) async {
    try {
      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '🎉 Revenue Milestone Reached!',
        body:
            'Congratulations! You\'ve earned $milestone LP total from marketplace sales!',
        type: NotificationType.revenueMilestone,
        data: {
          'totalRevenue': totalRevenue.toString(),
          'milestone': milestone.toString(),
          'screen': 'marketplace_earnings',
        },
        priority: NotificationPriority.high,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'revenueMilestone',
        title: 'Milestone Achieved',
        body: 'You\'ve earned $milestone LP from the marketplace!',
        data: {'totalRevenue': totalRevenue, 'milestone': milestone},
      );

      Logger.info('Sent revenue milestone notification to: $creatorId');
    } catch (e) {
      Logger.error('Error sending revenue milestone notification: $e');
    }
  }

  /// Notify creator of quality score update
  Future<void> notifyQualityScoreUpdated({
    required String creatorId,
    required String itemId,
    required String itemTitle,
    required double oldScore,
    required double newScore,
  }) async {
    try {
      final improved = newScore > oldScore;
      final emoji = improved ? '📈' : '📉';
      final action = improved ? 'improved' : 'changed';

      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '$emoji Quality Score Updated',
        body:
            'The quality score for "$itemTitle" $action from ${(oldScore * 10).toStringAsFixed(1)} to ${(newScore * 10).toStringAsFixed(1)}',
        type: NotificationType.qualityScoreUpdated,
        data: {
          'itemId': itemId,
          'oldScore': oldScore.toString(),
          'newScore': newScore.toString(),
          'screen': 'item_detail',
        },
        priority: NotificationPriority.normal,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'qualityScoreUpdated',
        title: 'Quality Score Updated',
        body:
            '"$itemTitle" quality score: ${(newScore * 10).toStringAsFixed(1)}',
        data: {'itemId': itemId, 'newScore': newScore},
      );

      Logger.info('Sent quality score notification to: $creatorId');
    } catch (e) {
      Logger.error('Error sending quality score notification: $e');
    }
  }

  /// Notify creator of moderation status change
  Future<void> notifyItemModerated({
    required String creatorId,
    required String itemId,
    required String itemTitle,
    required String status, // 'approved', 'rejected', 'flagged'
    String? reason,
  }) async {
    try {
      String emoji;
      String title;
      String body;

      switch (status) {
        case 'approved':
          emoji = '✅';
          title = 'Item Approved';
          body =
              '"$itemTitle" passed moderation and is now visible in the marketplace';
          break;
        case 'rejected':
          emoji = '❌';
          title = 'Item Rejected';
          body =
              '"$itemTitle" was rejected${reason != null ? ': $reason' : ''}';
          break;
        case 'flagged':
          emoji = '⚠️';
          title = 'Item Flagged for Review';
          body =
              '"$itemTitle" requires additional review${reason != null ? ': $reason' : ''}';
          break;
        default:
          emoji = 'ℹ️';
          title = 'Moderation Update';
          body = '"$itemTitle" moderation status changed';
      }

      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '$emoji $title',
        body: body,
        type: NotificationType.itemModerated,
        data: {
          'itemId': itemId,
          'status': status,
          'reason': reason ?? '',
          'screen': 'item_detail',
        },
        priority: status == 'rejected'
            ? NotificationPriority.high
            : NotificationPriority.normal,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemModerated',
        title: title,
        body: body,
        data: {'itemId': itemId, 'status': status, 'reason': reason},
      );

      Logger.info('Sent moderation notification to: $creatorId');
    } catch (e) {
      Logger.error('Error sending moderation notification: $e');
    }
  }

  // ==================== BUYER NOTIFICATIONS ====================

  /// Notify buyer of successful unlock
  Future<void> notifyItemUnlocked({
    required String buyerId,
    required String itemId,
    required String itemTitle,
    required String itemType,
    required int lpSpent,
  }) async {
    try {
      await ServiceRegistry.sendNotification(
        userId: buyerId,
        title: '🎉 Item Unlocked!',
        body: 'You can now access "$itemTitle" ($lpSpent LP spent)',
        type: NotificationType.itemUnlocked,
        data: {
          'itemId': itemId,
          'itemType': itemType,
          'screen': 'item_detail',
        },
        priority: NotificationPriority.high,
      );

      await _saveToFirestore(
        userId: buyerId,
        type: 'itemUnlocked',
        title: 'Item Unlocked',
        body: 'You unlocked "$itemTitle"',
        data: {'itemId': itemId, 'lpSpent': lpSpent},
      );

      Logger.info('Sent unlock notification to buyer: $buyerId');
    } catch (e) {
      Logger.error('Error sending unlock notification: $e');
    }
  }

  /// Notify followers of new version available
  Future<void> notifyItemVersionUpdate({
    required List<String> ownerIds,
    required String itemId,
    required String itemTitle,
    required int newVersion,
    required String changelog,
  }) async {
    try {
      final truncatedChangelog = changelog.length > 60
          ? '${changelog.substring(0, 60)}...'
          : changelog;

      for (final ownerId in ownerIds) {
        await ServiceRegistry.sendNotification(
          userId: ownerId,
          title: '🆕 Update Available',
          body: '"$itemTitle" v$newVersion: $truncatedChangelog',
          type: NotificationType.itemVersionUpdate,
          data: {
            'itemId': itemId,
            'version': newVersion.toString(),
            'screen': 'item_detail',
          },
          priority: NotificationPriority.normal,
        );

        await _saveToFirestore(
          userId: ownerId,
          type: 'itemVersionUpdate',
          title: 'Update Available',
          body: '"$itemTitle" v$newVersion',
          data: {'itemId': itemId, 'version': newVersion},
        );
      }

      Logger.info(
          'Sent version update notifications to ${ownerIds.length} owners');
    } catch (e) {
      Logger.error('Error sending version update notifications: $e');
    }
  }

  /// Notify followers of price change
  Future<void> notifyItemPriceChanged({
    required List<String> followerIds,
    required String itemId,
    required String itemTitle,
    required int oldPrice,
    required int newPrice,
  }) async {
    try {
      final priceChange = newPrice - oldPrice;
      final emoji = priceChange < 0 ? '📉' : '📈';
      final action = priceChange < 0 ? 'reduced' : 'increased';
      final difference = priceChange.abs();

      for (final followerId in followerIds) {
        await ServiceRegistry.sendNotification(
          userId: followerId,
          title: '$emoji Price Changed',
          body:
              '"$itemTitle" price $action by $difference LP (now $newPrice LP)',
          type: NotificationType.itemPriceChanged,
          data: {
            'itemId': itemId,
            'oldPrice': oldPrice.toString(),
            'newPrice': newPrice.toString(),
            'screen': 'item_detail',
          },
          priority: priceChange < 0
              ? NotificationPriority.normal
              : NotificationPriority.low,
        );

        await _saveToFirestore(
          userId: followerId,
          type: 'itemPriceChanged',
          title: 'Price Changed',
          body: '"$itemTitle" now $newPrice LP',
          data: {'itemId': itemId, 'newPrice': newPrice},
        );
      }

      Logger.info(
          'Sent price change notifications to ${followerIds.length} followers');
    } catch (e) {
      Logger.error('Error sending price change notifications: $e');
    }
  }

  /// Notify followers when creator publishes new item
  Future<void> notifyCreatorNewItem({
    required List<String> followerIds,
    required String creatorId,
    required String creatorName,
    required String itemId,
    required String itemTitle,
    required String itemType,
  }) async {
    try {
      for (final followerId in followerIds) {
        await ServiceRegistry.sendNotification(
          userId: followerId,
          title: '🆕 New Item from $creatorName',
          body:
              '$creatorName published a new ${itemType == 'note' ? 'note' : 'flashcard deck'}: "$itemTitle"',
          type: NotificationType.creatorNewItem,
          data: {
            'itemId': itemId,
            'creatorId': creatorId,
            'screen': 'item_detail',
          },
          priority: NotificationPriority.normal,
        );

        await _saveToFirestore(
          userId: followerId,
          type: 'creatorNewItem',
          title: 'New Item from $creatorName',
          body: '$creatorName published "$itemTitle"',
          data: {'itemId': itemId, 'creatorId': creatorId},
        );
      }

      Logger.info(
          'Sent new item notifications to ${followerIds.length} followers');
    } catch (e) {
      Logger.error('Error sending creator new item notifications: $e');
    }
  }

  /// Notify user that item is now trending
  Future<void> notifyItemTrending({
    required String creatorId,
    required String itemId,
    required String itemTitle,
    required int views,
    required int unlocks,
  }) async {
    try {
      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '🔥 Your Item is Trending!',
        body:
            '"$itemTitle" has $views views and $unlocks unlocks in the last 24 hours',
        type: NotificationType.itemTrending,
        data: {
          'itemId': itemId,
          'views': views.toString(),
          'unlocks': unlocks.toString(),
          'screen': 'item_detail',
        },
        priority: NotificationPriority.normal,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemTrending',
        title: 'Item Trending',
        body: '"$itemTitle" is getting popular!',
        data: {'itemId': itemId, 'views': views, 'unlocks': unlocks},
      );

      Logger.info('Sent trending notification to creator: $creatorId');
    } catch (e) {
      Logger.error('Error sending trending notification: $e');
    }
  }

  /// Notify user of similar items based on their purchases
  Future<void> notifySimilarItemsAvailable({
    required String userId,
    required List<String> itemIds,
    required String baseItemTitle,
  }) async {
    try {
      final count = itemIds.length;
      await ServiceRegistry.sendNotification(
        userId: userId,
        title: '💡 Similar Items Available',
        body:
            'Based on "$baseItemTitle", we found $count similar item${count > 1 ? 's' : ''} you might like',
        type: NotificationType.similarItemsAvailable,
        data: {
          'itemIds': itemIds.join(','),
          'screen': 'marketplace_search',
        },
        priority: NotificationPriority.low,
      );

      await _saveToFirestore(
        userId: userId,
        type: 'similarItemsAvailable',
        title: 'Similar Items',
        body: '$count items similar to "$baseItemTitle"',
        data: {'itemIds': itemIds},
      );

      Logger.info('Sent similar items notification to: $userId');
    } catch (e) {
      Logger.error('Error sending similar items notification: $e');
    }
  }

  /// Notify creator when someone follows their item
  Future<void> notifyItemFollowed({
    required String creatorId,
    required String followerId,
    required String followerName,
    required String itemId,
    required String itemTitle,
  }) async {
    try {
      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '👀 Item Followed',
        body: '$followerName is now following "$itemTitle"',
        type: NotificationType.itemFollowed,
        data: {
          'itemId': itemId,
          'followerId': followerId,
          'screen': 'item_detail',
        },
        priority: NotificationPriority.low,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemFollowed',
        title: 'Item Followed',
        body: '$followerName followed "$itemTitle"',
        data: {'itemId': itemId, 'followerId': followerId},
      );

      Logger.info('Sent follow notification to creator: $creatorId');
    } catch (e) {
      Logger.error('Error sending follow notification: $e');
    }
  }

  /// Notify creator when someone wishlists their item
  Future<void> notifyItemWishlisted({
    required String creatorId,
    required String userId,
    required String userName,
    required String itemId,
    required String itemTitle,
  }) async {
    try {
      await ServiceRegistry.sendNotification(
        userId: creatorId,
        title: '⭐ Added to Wishlist',
        body: '$userName added "$itemTitle" to their wishlist',
        type: NotificationType.itemWishlisted,
        data: {
          'itemId': itemId,
          'userId': userId,
          'screen': 'item_detail',
        },
        priority: NotificationPriority.low,
      );

      await _saveToFirestore(
        userId: creatorId,
        type: 'itemWishlisted',
        title: 'Added to Wishlist',
        body: '$userName wishlisted "$itemTitle"',
        data: {'itemId': itemId, 'userId': userId},
      );

      Logger.info('Sent wishlist notification to creator: $creatorId');
    } catch (e) {
      Logger.error('Error sending wishlist notification: $e');
    }
  }

  // ==================== HELPER METHODS ====================

  /// Save notification to Firestore for in-app notification center
  Future<void> _saveToFirestore({
    required String userId,
    required String type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
        'type': type,
        'title': title,
        'body': body,
        'data': data ?? {},
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error saving notification to Firestore: $e');
    }
  }

  /// Get user's FCM token for push notifications
  /// Reserved for future direct FCM push notification implementation
  // ignore: unused_element
  Future<String?> _getUserFCMToken(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      return userDoc.data()?['fcmToken'] as String?;
    } catch (e) {
      Logger.error('Error getting FCM token: $e');
      return null;
    }
  }

  /// Check if user has notifications enabled for this type
  Future<bool> _isNotificationEnabled({
    required String userId,
    required String notificationType,
  }) async {
    try {
      final prefsDoc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('marketplace_notification_preferences')
          .get();

      if (!prefsDoc.exists) return true; // Default to enabled

      final prefs = prefsDoc.data();
      return prefs?[notificationType] as bool? ?? true;
    } catch (e) {
      Logger.error('Error checking notification preferences: $e');
      return true; // Default to enabled on error
    }
  }

  /// Batch notify multiple users (for efficiency)
  Future<void> batchNotify({
    required List<String> userIds,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
    NotificationPriority priority = NotificationPriority.normal,
  }) async {
    try {
      for (final userId in userIds) {
        await ServiceRegistry.sendNotification(
          userId: userId,
          title: title,
          body: body,
          type: type,
          data: data,
          priority: priority,
        );
      }
      Logger.info('Sent batch notification to ${userIds.length} users');
    } catch (e) {
      Logger.error('Error sending batch notifications: $e');
    }
  }
}
