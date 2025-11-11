import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/group_media.dart';

/// Service for managing group media (images, videos, files)
class GroupMediaService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Stream all media from a group
  Stream<List<GroupMedia>> streamGroupMedia({
    required String groupId,
    MediaType? filterByType,
    int? limit,
  }) {
    Query query = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .where('attachments', isNull: false)
        .orderBy('timestamp', descending: true);

    if (limit != null) {
      query = query.limit(limit);
    }

    return query.snapshots().map((snapshot) {
      final mediaList = <GroupMedia>[];

      for (final doc in snapshot.docs) {
        try {
          final media = GroupMedia.fromMessage(doc, groupId);

          // Apply type filter if specified
          if (filterByType == null || media.type == filterByType) {
            mediaList.add(media);
          }
        } catch (e) {
          // Skip messages that can't be parsed as media
          continue;
        }
      }

      return mediaList;
    });
  }

  /// Get all media from a group (one-time fetch)
  Future<List<GroupMedia>> getGroupMedia({
    required String groupId,
    MediaType? filterByType,
    int? limit,
  }) async {
    Query query = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .where('attachments', isNull: false)
        .orderBy('timestamp', descending: true);

    if (limit != null) {
      query = query.limit(limit);
    }

    final snapshot = await query.get();
    final mediaList = <GroupMedia>[];

    for (final doc in snapshot.docs) {
      try {
        final media = GroupMedia.fromMessage(doc, groupId);

        // Apply type filter if specified
        if (filterByType == null || media.type == filterByType) {
          mediaList.add(media);
        }
      } catch (e) {
        // Skip messages that can't be parsed as media
        continue;
      }
    }

    return mediaList;
  }

  /// Get media by specific type (images, videos, or files)
  Stream<List<GroupMedia>> streamMediaByType({
    required String groupId,
    required MediaType type,
    int? limit,
  }) {
    return streamGroupMedia(
      groupId: groupId,
      filterByType: type,
      limit: limit,
    );
  }

  /// Get images only
  Stream<List<GroupMedia>> streamGroupImages({
    required String groupId,
    int? limit,
  }) {
    return streamMediaByType(
      groupId: groupId,
      type: MediaType.image,
      limit: limit,
    );
  }

  /// Get videos only
  Stream<List<GroupMedia>> streamGroupVideos({
    required String groupId,
    int? limit,
  }) {
    return streamMediaByType(
      groupId: groupId,
      type: MediaType.video,
      limit: limit,
    );
  }

  /// Get files only
  Stream<List<GroupMedia>> streamGroupFiles({
    required String groupId,
    int? limit,
  }) {
    return streamMediaByType(
      groupId: groupId,
      type: MediaType.file,
      limit: limit,
    );
  }

  /// Get media count by type
  Future<Map<MediaType, int>> getMediaCounts({
    required String groupId,
  }) async {
    final allMedia = await getGroupMedia(groupId: groupId);

    final counts = {
      MediaType.image: 0,
      MediaType.video: 0,
      MediaType.file: 0,
    };

    for (final media in allMedia) {
      counts[media.type] = (counts[media.type] ?? 0) + 1;
    }

    return counts;
  }

  /// Get total media count
  Future<int> getTotalMediaCount({required String groupId}) async {
    final snapshot = await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .where('attachments', isNull: false)
        .count()
        .get();

    return snapshot.count ?? 0;
  }

  /// Delete media (deletes the message containing the media)
  Future<void> deleteMedia({
    required String groupId,
    required String messageId,
  }) async {
    await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  /// Search media by sender name or file name
  Future<List<GroupMedia>> searchMedia({
    required String groupId,
    required String query,
    MediaType? filterByType,
  }) async {
    final allMedia = await getGroupMedia(
      groupId: groupId,
      filterByType: filterByType,
    );

    final lowerQuery = query.toLowerCase();

    return allMedia.where((media) {
      final senderNameMatch =
          media.senderName.toLowerCase().contains(lowerQuery);
      final fileNameMatch =
          media.fileName?.toLowerCase().contains(lowerQuery) ?? false;

      return senderNameMatch || fileNameMatch;
    }).toList();
  }

  /// Get media from a specific sender
  Future<List<GroupMedia>> getMediaBySender({
    required String groupId,
    required String senderId,
    MediaType? filterByType,
  }) async {
    final allMedia = await getGroupMedia(
      groupId: groupId,
      filterByType: filterByType,
    );

    return allMedia.where((media) => media.senderId == senderId).toList();
  }

  /// Get media within a date range
  Future<List<GroupMedia>> getMediaByDateRange({
    required String groupId,
    required DateTime startDate,
    required DateTime endDate,
    MediaType? filterByType,
  }) async {
    Query query = _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .where('attachments', isNull: false)
        .where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('timestamp', descending: true);

    final snapshot = await query.get();
    final mediaList = <GroupMedia>[];

    for (final doc in snapshot.docs) {
      try {
        final media = GroupMedia.fromMessage(doc, groupId);

        // Apply type filter if specified
        if (filterByType == null || media.type == filterByType) {
          mediaList.add(media);
        }
      } catch (e) {
        // Skip messages that can't be parsed as media
        continue;
      }
    }

    return mediaList;
  }

  /// Get statistics about group media
  Future<Map<String, dynamic>> getMediaStats({
    required String groupId,
  }) async {
    final allMedia = await getGroupMedia(groupId: groupId);
    final counts = await getMediaCounts(groupId: groupId);

    // Calculate total size
    int totalSize = 0;
    for (final media in allMedia) {
      totalSize += media.fileSize ?? 0;
    }

    // Find most active sender
    final senderCounts = <String, int>{};
    for (final media in allMedia) {
      senderCounts[media.senderId] = (senderCounts[media.senderId] ?? 0) + 1;
    }

    String? mostActiveSenderId;
    int maxCount = 0;
    senderCounts.forEach((senderId, mediaCount) {
      if (mediaCount > maxCount) {
        maxCount = mediaCount;
        mostActiveSenderId = senderId;
      }
    });

    return {
      'totalCount': allMedia.length,
      'imageCount': counts[MediaType.image] ?? 0,
      'videoCount': counts[MediaType.video] ?? 0,
      'fileCount': counts[MediaType.file] ?? 0,
      'totalSize': totalSize,
      'mostActiveSenderId': mostActiveSenderId,
      'mostActiveSenderCount': maxCount,
    };
  }

  /// Clear all media from a group (admin only - use with caution)
  Future<void> clearAllMedia({required String groupId}) async {
    final messages = await _firestore
        .collection('groups')
        .doc(groupId)
        .collection('messages')
        .where('attachments', isNull: false)
        .get();

    final batch = _firestore.batch();

    for (final doc in messages.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }
}
