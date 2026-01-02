import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';

/// Content Moderation Service
/// 
/// Handles content review, flagging, and moderation actions.
/// Features:
/// - Flag content for review
/// - Process moderation queue
/// - Track moderation history
/// - Automated content filtering
class ContentModerationService {
  factory ContentModerationService() => _instance;
  ContentModerationService._internal();
  static final ContentModerationService _instance = ContentModerationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================================
  // FLAG CONTENT
  // ============================================================================

  /// Flag content for moderation review
  Future<String?> flagContent({
    required String reporterId,
    required String itemId,
    required FlagReason reason,
    String? description,
  }) async {
    try {
      final flagRef = _firestore.collection('content_flags').doc();
      
      final flag = ContentFlag(
        id: flagRef.id,
        itemId: itemId,
        reporterId: reporterId,
        reason: reason,
        description: description,
        status: FlagStatus.pending,
        createdAt: DateTime.now(),
      );

      await flagRef.set(flag.toFirestore());

      // Update item's flag count
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'flagCount': FieldValue.increment(1),
        'lastFlaggedAt': FieldValue.serverTimestamp(),
      });

      // Auto-suspend if too many flags
      await _checkAutoSuspend(itemId);

      Logger.info('Content flagged: $itemId for ${reason.name}');
      return flagRef.id;
    } catch (e) {
      Logger.error('Error flagging content: $e');
      return null;
    }
  }

  /// Check if item should be auto-suspended based on flag count
  Future<void> _checkAutoSuspend(String itemId) async {
    const autoSuspendThreshold = 5;

    final itemDoc = await _firestore.collection('marketplace_items').doc(itemId).get();
    if (!itemDoc.exists) return;

    final flagCount = itemDoc.data()?['flagCount'] ?? 0;

    if (flagCount >= autoSuspendThreshold) {
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'status': 'suspended',
        'suspensionReason': 'Auto-suspended due to multiple flags',
        'suspendedAt': FieldValue.serverTimestamp(),
      });

      // Create moderation action record
      await _createModerationAction(
        itemId: itemId,
        action: ModerationAction.suspend,
        moderatorId: 'system',
        reason: 'Auto-suspended: exceeded flag threshold ($autoSuspendThreshold)',
      );

      Logger.warning('Item auto-suspended: $itemId (flag count: $flagCount)');
    }
  }

  // ============================================================================
  // MODERATION QUEUE
  // ============================================================================

  /// Get pending moderation items
  Future<List<ModerationQueueItem>> getModertionQueue({
    int limit = 50,
    FlagReason? filterReason,
  }) async {
    try {
      Query query = _firestore
          .collection('content_flags')
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: false);

      if (filterReason != null) {
        query = query.where('reason', isEqualTo: filterReason.name);
      }

      final snapshot = await query.limit(limit).get();

      final items = <ModerationQueueItem>[];

      for (final flagDoc in snapshot.docs) {
        final flag = ContentFlag.fromFirestore(flagDoc);
        
        // Get item details
        final itemDoc = await _firestore
            .collection('marketplace_items')
            .doc(flag.itemId)
            .get();

        if (itemDoc.exists) {
          final item = MarketplaceItem.fromFirestore(itemDoc);
          items.add(ModerationQueueItem(flag: flag, item: item));
        }
      }

      return items;
    } catch (e) {
      Logger.error('Error getting moderation queue: $e');
      return [];
    }
  }

  /// Get moderation queue count
  Future<int> getQueueCount() async {
    try {
      final snapshot = await _firestore
          .collection('content_flags')
          .where('status', isEqualTo: 'pending')
          .count()
          .get();

      return snapshot.count ?? 0;
    } catch (e) {
      Logger.error('Error getting queue count: $e');
      return 0;
    }
  }

  /// Get counts by reason
  Future<Map<FlagReason, int>> getCountsByReason() async {
    try {
      final snapshot = await _firestore
          .collection('content_flags')
          .where('status', isEqualTo: 'pending')
          .get();

      final counts = <FlagReason, int>{};
      for (final doc in snapshot.docs) {
        final reasonStr = doc.data()['reason'] as String?;
        if (reasonStr != null) {
          final reason = FlagReason.values.firstWhere(
            (r) => r.name == reasonStr,
            orElse: () => FlagReason.other,
          );
          counts[reason] = (counts[reason] ?? 0) + 1;
        }
      }

      return counts;
    } catch (e) {
      Logger.error('Error getting counts by reason: $e');
      return {};
    }
  }

  // ============================================================================
  // MODERATION ACTIONS
  // ============================================================================

  /// Approve content (dismiss flag)
  Future<bool> approveContent({
    required String flagId,
    required String moderatorId,
    String? note,
  }) async {
    try {
      await _firestore.collection('content_flags').doc(flagId).update({
        'status': 'dismissed',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': moderatorId,
        'moderatorNote': note,
      });

      final flagDoc = await _firestore.collection('content_flags').doc(flagId).get();
      final itemId = flagDoc.data()?['itemId'];

      if (itemId != null) {
        await _createModerationAction(
          itemId: itemId,
          action: ModerationAction.approve,
          moderatorId: moderatorId,
          reason: note ?? 'Content approved',
        );
      }

      Logger.info('Content approved by $moderatorId');
      return true;
    } catch (e) {
      Logger.error('Error approving content: $e');
      return false;
    }
  }

  /// Reject and remove content
  Future<bool> rejectContent({
    required String flagId,
    required String moderatorId,
    required String reason,
    bool permanentBan = false,
  }) async {
    try {
      // Update flag
      await _firestore.collection('content_flags').doc(flagId).update({
        'status': 'accepted',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': moderatorId,
        'moderatorNote': reason,
      });

      // Get item details
      final flagDoc = await _firestore.collection('content_flags').doc(flagId).get();
      final itemId = flagDoc.data()?['itemId'];

      if (itemId != null) {
        // Remove/suspend item
        await _firestore.collection('marketplace_items').doc(itemId).update({
          'status': permanentBan ? 'removed' : 'suspended',
          'removalReason': reason,
          'removedAt': FieldValue.serverTimestamp(),
          'removedBy': moderatorId,
        });

        await _createModerationAction(
          itemId: itemId,
          action: permanentBan ? ModerationAction.remove : ModerationAction.suspend,
          moderatorId: moderatorId,
          reason: reason,
        );

        // Notify creator
        await _notifyCreator(itemId, reason);
      }

      Logger.info('Content rejected by $moderatorId');
      return true;
    } catch (e) {
      Logger.error('Error rejecting content: $e');
      return false;
    }
  }

  /// Warn creator without removing content
  Future<bool> warnCreator({
    required String flagId,
    required String moderatorId,
    required String warningMessage,
  }) async {
    try {
      // Update flag
      await _firestore.collection('content_flags').doc(flagId).update({
        'status': 'warned',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': moderatorId,
        'moderatorNote': warningMessage,
      });

      final flagDoc = await _firestore.collection('content_flags').doc(flagId).get();
      final itemId = flagDoc.data()?['itemId'];

      if (itemId != null) {
        await _createModerationAction(
          itemId: itemId,
          action: ModerationAction.warn,
          moderatorId: moderatorId,
          reason: warningMessage,
        );

        await _notifyCreator(itemId, warningMessage, isWarning: true);
      }

      return true;
    } catch (e) {
      Logger.error('Error warning creator: $e');
      return false;
    }
  }

  /// Request changes from creator
  Future<bool> requestChanges({
    required String flagId,
    required String moderatorId,
    required String requestedChanges,
  }) async {
    try {
      await _firestore.collection('content_flags').doc(flagId).update({
        'status': 'changes_requested',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': moderatorId,
        'requestedChanges': requestedChanges,
      });

      final flagDoc = await _firestore.collection('content_flags').doc(flagId).get();
      final itemId = flagDoc.data()?['itemId'];

      if (itemId != null) {
        await _firestore.collection('marketplace_items').doc(itemId).update({
          'status': 'changes_requested',
          'requestedChanges': requestedChanges,
        });

        await _createModerationAction(
          itemId: itemId,
          action: ModerationAction.requestChanges,
          moderatorId: moderatorId,
          reason: requestedChanges,
        );
      }

      return true;
    } catch (e) {
      Logger.error('Error requesting changes: $e');
      return false;
    }
  }

  // ============================================================================
  // HISTORY & TRACKING
  // ============================================================================

  /// Create moderation action record
  Future<void> _createModerationAction({
    required String itemId,
    required ModerationAction action,
    required String moderatorId,
    required String reason,
  }) async {
    try {
      await _firestore.collection('moderation_actions').add({
        'itemId': itemId,
        'action': action.name,
        'moderatorId': moderatorId,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error creating moderation action: $e');
    }
  }

  /// Get moderation history for an item
  Future<List<ModerationHistoryEntry>> getItemHistory(String itemId) async {
    try {
      final snapshot = await _firestore
          .collection('moderation_actions')
          .where('itemId', isEqualTo: itemId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ModerationHistoryEntry(
          id: doc.id,
          action: ModerationAction.values.firstWhere(
            (a) => a.name == data['action'],
            orElse: () => ModerationAction.approve,
          ),
          moderatorId: data['moderatorId'] ?? '',
          reason: data['reason'] ?? '',
          createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      }).toList();
    } catch (e) {
      Logger.error('Error getting item history: $e');
      return [];
    }
  }

  /// Get moderator stats
  Future<ModeratorStats> getModeratorStats(String moderatorId) async {
    try {
      final snapshot = await _firestore
          .collection('moderation_actions')
          .where('moderatorId', isEqualTo: moderatorId)
          .get();

      final actions = snapshot.docs.map((d) => d.data()['action'] as String?).toList();

      return ModeratorStats(
        totalActions: actions.length,
        approvals: actions.where((a) => a == 'approve').length,
        rejections: actions.where((a) => a == 'remove' || a == 'suspend').length,
        warnings: actions.where((a) => a == 'warn').length,
      );
    } catch (e) {
      Logger.error('Error getting moderator stats: $e');
      return ModeratorStats(totalActions: 0, approvals: 0, rejections: 0, warnings: 0);
    }
  }

  /// Notify creator about moderation action
  Future<void> _notifyCreator(String itemId, String message, {bool isWarning = false}) async {
    try {
      final itemDoc = await _firestore.collection('marketplace_items').doc(itemId).get();
      final creatorId = itemDoc.data()?['creatorId'];

      if (creatorId != null) {
        await _firestore.collection('notifications').add({
          'userId': creatorId,
          'type': isWarning ? 'moderation_warning' : 'content_removed',
          'title': isWarning ? '⚠️ Content Warning' : '🚫 Content Removed',
          'body': message,
          'itemId': itemId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      Logger.error('Error notifying creator: $e');
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Flag reasons
enum FlagReason {
  spam,
  inappropriate,
  copyright,
  misleading,
  lowQuality,
  harassment,
  other,
}

/// Flag status
enum FlagStatus {
  pending,
  dismissed,
  accepted,
  warned,
  changesRequested,
}

/// Moderation actions
enum ModerationAction {
  approve,
  suspend,
  remove,
  warn,
  requestChanges,
}

/// Content flag model
class ContentFlag {
  final String id;
  final String itemId;
  final String reporterId;
  final FlagReason reason;
  final String? description;
  final FlagStatus status;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? moderatorNote;

  ContentFlag({
    required this.id,
    required this.itemId,
    required this.reporterId,
    required this.reason,
    this.description,
    required this.status,
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
    this.moderatorNote,
  });

  factory ContentFlag.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ContentFlag(
      id: doc.id,
      itemId: data['itemId'] ?? '',
      reporterId: data['reporterId'] ?? '',
      reason: FlagReason.values.firstWhere(
        (r) => r.name == data['reason'],
        orElse: () => FlagReason.other,
      ),
      description: data['description'],
      status: FlagStatus.values.firstWhere(
        (s) => s.name == data['status'],
        orElse: () => FlagStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      reviewedBy: data['reviewedBy'],
      moderatorNote: data['moderatorNote'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'reporterId': reporterId,
      'reason': reason.name,
      'description': description,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'reviewedAt': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
      'reviewedBy': reviewedBy,
      'moderatorNote': moderatorNote,
    };
  }
}

/// Item in moderation queue with full details
class ModerationQueueItem {
  final ContentFlag flag;
  final MarketplaceItem item;

  ModerationQueueItem({
    required this.flag,
    required this.item,
  });
}

/// Moderation history entry
class ModerationHistoryEntry {
  final String id;
  final ModerationAction action;
  final String moderatorId;
  final String reason;
  final DateTime createdAt;

  ModerationHistoryEntry({
    required this.id,
    required this.action,
    required this.moderatorId,
    required this.reason,
    required this.createdAt,
  });
}

/// Moderator statistics
class ModeratorStats {
  final int totalActions;
  final int approvals;
  final int rejections;
  final int warnings;

  ModeratorStats({
    required this.totalActions,
    required this.approvals,
    required this.rejections,
    required this.warnings,
  });
}

