import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/group_poll.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';

/// Service for managing group polls
class GroupPollService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================================
  // POLL CREATION
  // ============================================================================

  /// Create a new poll in a group
  Future<GroupPoll> createPoll({
    required String groupId,
    required String question,
    required List<String> optionTexts,
    required String createdBy,
    required String createdByName,
    DateTime? expiresAt,
    bool allowMultipleVotes = false,
    bool isAnonymous = false,
  }) async {
    try {
      if (question.trim().isEmpty) {
        throw Exception('Question cannot be empty');
      }

      if (optionTexts.length < 2) {
        throw Exception('Poll must have at least 2 options');
      }

      if (optionTexts.length > 10) {
        throw Exception('Poll cannot have more than 10 options');
      }

      // Create poll options
      final options = optionTexts
          .asMap()
          .entries
          .map((entry) => PollOption(
                id: 'option_${entry.key}',
                text: entry.value.trim(),
                votes: 0,
                voterIds: [],
              ))
          .toList();

      // Create poll document
      final pollRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc();

      final poll = GroupPoll(
        id: pollRef.id,
        groupId: groupId,
        question: question.trim(),
        options: options,
        createdBy: createdBy,
        createdByName: createdByName,
        createdAt: DateTime.now(),
        expiresAt: expiresAt,
        allowMultipleVotes: allowMultipleVotes,
        isAnonymous: isAnonymous,
        totalVotes: 0,
      );

      await pollRef.set(poll.toFirestore());

      // Notify group members about new poll
      await _notifyPollCreated(
        groupId: groupId,
        pollId: poll.id,
        question: question,
        createdByName: createdByName,
      );

      Logger.info('Poll created: ${poll.id} in group $groupId');
      return poll;
    } catch (e) {
      Logger.error('Error creating poll: $e');
      rethrow;
    }
  }

  // ============================================================================
  // VOTING
  // ============================================================================

  /// Vote on a poll
  Future<void> vote({
    required String groupId,
    required String pollId,
    required String userId,
    required String userName,
    required List<String> optionIds,
  }) async {
    try {
      final pollRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId);

      await _firestore.runTransaction((transaction) async {
        final pollDoc = await transaction.get(pollRef);

        if (!pollDoc.exists) {
          throw Exception('Poll not found');
        }

        final poll = GroupPoll.fromFirestore(pollDoc);

        // Check if poll is active
        if (!poll.isActive) {
          throw Exception('Poll is closed or expired');
        }

        // Check if user already voted
        final voteRef = _firestore
            .collection('groups')
            .doc(groupId)
            .collection('polls')
            .doc(pollId)
            .collection('votes')
            .doc(userId);

        final existingVote = await transaction.get(voteRef);

        if (existingVote.exists) {
          // Remove old votes
          final oldVote = PollVote.fromFirestore(existingVote);
          for (final oldOptionId in oldVote.optionIds) {
            final optionIndex =
                poll.options.indexWhere((opt) => opt.id == oldOptionId);
            if (optionIndex != -1) {
              final option = poll.options[optionIndex];
              poll.options[optionIndex] = option.copyWith(
                votes: option.votes - 1,
                voterIds: poll.isAnonymous
                    ? option.voterIds
                    : option.voterIds.where((id) => id != userId).toList(),
              );
            }
          }
        }

        // Validate multiple votes
        if (!poll.allowMultipleVotes && optionIds.length > 1) {
          throw Exception('Multiple votes not allowed on this poll');
        }

        // Add new votes
        int totalVotes = poll.totalVotes;
        for (final optionId in optionIds) {
          final optionIndex =
              poll.options.indexWhere((opt) => opt.id == optionId);
          if (optionIndex == -1) {
            throw Exception('Invalid option ID: $optionId');
          }

          final option = poll.options[optionIndex];

          // Only increment if this is a new vote (not changing vote)
          if (!existingVote.exists) {
            totalVotes++;
          }

          poll.options[optionIndex] = option.copyWith(
            votes: option.votes + 1,
            voterIds: poll.isAnonymous
                ? option.voterIds
                : [...option.voterIds, userId],
          );
        }

        // Update poll
        transaction.update(pollRef, {
          'options': poll.options.map((opt) => opt.toMap()).toList(),
          'totalVotes': totalVotes,
        });

        // Update user's vote
        final vote = PollVote(
          pollId: pollId,
          userId: userId,
          optionIds: optionIds,
          votedAt: DateTime.now(),
        );

        transaction.set(voteRef, vote.toFirestore());
      });

      Logger.info('User $userId voted on poll $pollId');
    } catch (e) {
      Logger.error('Error voting on poll: $e');
      rethrow;
    }
  }

  /// Remove vote from a poll
  Future<void> removeVote({
    required String groupId,
    required String pollId,
    required String userId,
  }) async {
    try {
      final pollRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId);

      await _firestore.runTransaction((transaction) async {
        final pollDoc = await transaction.get(pollRef);

        if (!pollDoc.exists) {
          throw Exception('Poll not found');
        }

        final poll = GroupPoll.fromFirestore(pollDoc);

        // Get user's vote
        final voteRef = _firestore
            .collection('groups')
            .doc(groupId)
            .collection('polls')
            .doc(pollId)
            .collection('votes')
            .doc(userId);

        final voteDoc = await transaction.get(voteRef);

        if (!voteDoc.exists) {
          throw Exception('Vote not found');
        }

        final vote = PollVote.fromFirestore(voteDoc);

        // Remove votes from options
        for (final optionId in vote.optionIds) {
          final optionIndex =
              poll.options.indexWhere((opt) => opt.id == optionId);
          if (optionIndex != -1) {
            final option = poll.options[optionIndex];
            poll.options[optionIndex] = option.copyWith(
              votes: option.votes - 1,
              voterIds: poll.isAnonymous
                  ? option.voterIds
                  : option.voterIds.where((id) => id != userId).toList(),
            );
          }
        }

        // Update poll
        transaction.update(pollRef, {
          'options': poll.options.map((opt) => opt.toMap()).toList(),
          'totalVotes': poll.totalVotes - 1,
        });

        // Delete vote
        transaction.delete(voteRef);
      });

      Logger.info('User $userId removed vote from poll $pollId');
    } catch (e) {
      Logger.error('Error removing vote: $e');
      rethrow;
    }
  }

  // ============================================================================
  // POLL MANAGEMENT
  // ============================================================================

  /// Close a poll (prevent further voting)
  Future<void> closePoll({
    required String groupId,
    required String pollId,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId)
          .update({'isClosed': true});

      Logger.info('Poll $pollId closed');
    } catch (e) {
      Logger.error('Error closing poll: $e');
      rethrow;
    }
  }

  /// Delete a poll
  Future<void> deletePoll({
    required String groupId,
    required String pollId,
  }) async {
    try {
      // Delete all votes
      final votesSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId)
          .collection('votes')
          .get();

      final batch = _firestore.batch();
      for (final doc in votesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete poll
      batch.delete(
        _firestore
            .collection('groups')
            .doc(groupId)
            .collection('polls')
            .doc(pollId),
      );

      await batch.commit();

      Logger.info('Poll $pollId deleted');
    } catch (e) {
      Logger.error('Error deleting poll: $e');
      rethrow;
    }
  }

  // ============================================================================
  // QUERIES
  // ============================================================================

  /// Get a single poll
  Future<GroupPoll?> getPoll({
    required String groupId,
    required String pollId,
  }) async {
    try {
      final doc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId)
          .get();

      if (!doc.exists) return null;
      return GroupPoll.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting poll: $e');
      return null;
    }
  }

  /// Stream all polls in a group
  Stream<List<GroupPoll>> streamGroupPolls({
    required String groupId,
    bool activeOnly = false,
  }) {
    try {
      Query query = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .orderBy('createdAt', descending: true);

      if (activeOnly) {
        query = query.where('isClosed', isEqualTo: false);
      }

      return query.snapshots().map((snapshot) {
        return snapshot.docs
            .map((doc) => GroupPoll.fromFirestore(doc))
            .where((poll) => !activeOnly || !poll.isExpired)
            .toList();
      });
    } catch (e) {
      Logger.error('Error streaming polls: $e');
      return Stream.value([]);
    }
  }

  /// Get user's vote on a poll
  Future<PollVote?> getUserVote({
    required String groupId,
    required String pollId,
    required String userId,
  }) async {
    try {
      final doc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId)
          .collection('votes')
          .doc(userId)
          .get();

      if (!doc.exists) return null;
      return PollVote.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting user vote: $e');
      return null;
    }
  }

  /// Stream user's vote on a poll
  Stream<PollVote?> streamUserVote({
    required String groupId,
    required String pollId,
    required String userId,
  }) {
    try {
      return _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId)
          .collection('votes')
          .doc(userId)
          .snapshots()
          .map((doc) => doc.exists ? PollVote.fromFirestore(doc) : null);
    } catch (e) {
      Logger.error('Error streaming user vote: $e');
      return Stream.value(null);
    }
  }

  /// Get poll statistics
  Future<Map<String, dynamic>> getPollStats({
    required String groupId,
    required String pollId,
  }) async {
    try {
      final poll = await getPoll(groupId: groupId, pollId: pollId);
      if (poll == null) return {};

      final votesSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('polls')
          .doc(pollId)
          .collection('votes')
          .get();

      return {
        'totalVotes': poll.totalVotes,
        'totalVoters': votesSnapshot.docs.length,
        'results': poll.results,
        'winners': poll.winners,
        'isActive': poll.isActive,
        'isExpired': poll.isExpired,
        'isClosed': poll.isClosed,
      };
    } catch (e) {
      Logger.error('Error getting poll stats: $e');
      return {};
    }
  }

  // ============================================================================
  // NOTIFICATIONS
  // ============================================================================

  /// Notify group members about a new poll
  Future<void> _notifyPollCreated({
    required String groupId,
    required String pollId,
    required String question,
    required String createdByName,
  }) async {
    try {
      // Get group members
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) return;

      final groupData = groupDoc.data();
      final members = List<String>.from(groupData?['members'] ?? []);

      // Notify all members about the new poll
      for (final memberId in members) {
        await NotificationIntegration.pollCreated(
          userId: memberId,
          pollId: pollId,
          groupId: groupId,
          pollQuestion: question.length > 50
              ? '${question.substring(0, 50)}...'
              : question,
        );
      }
      Logger.info('Poll creation notifications sent for poll $pollId');
    } catch (e) {
      Logger.error('Error sending poll notifications: $e');
      // Don't rethrow - notifications are non-critical
    }
  }
}
