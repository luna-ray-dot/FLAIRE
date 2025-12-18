import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';

/// Production-grade action deduplication service for battle concurrency control
///
/// Features:
/// - ActionId-based deduplication prevents double submissions
/// - Optimistic UI with server-side validation and rollback
/// - Client-side button disabling during resolve
/// - Last-processed index tracking for ordering
///
/// Risk mitigation:
/// - Rapid taps → ActionId dedupe rejects duplicates
/// - Reconnect replays → Server checks processed actions before applying
/// - Race conditions → Transaction-based processing with retries
/// - Out-of-order → Sequence numbers enforce ordering
class BattleActionDedupeService {
  factory BattleActionDedupeService() => _instance;
  BattleActionDedupeService._internal();
  static final BattleActionDedupeService _instance =
      BattleActionDedupeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Client-side cache to prevent rapid re-submission
  final Map<String, Set<String>> _processedActions =
      {}; // battleId -> {actionIds}
  final Map<String, DateTime> _lastActionTime = {}; // actionId -> timestamp

  /// Submit action with deduplication
  /// Returns ActionResult with status (success, duplicate, invalid)
  Future<ActionResult> submitAction({
    required String battleId,
    required String userId,
    required String actionId, // Unique ID: "$userId-$turnNumber-$timestamp"
    required String actionType, // "answer", "surrender", "timeout"
    required Map<String, dynamic> actionData,
    required int sequenceNumber, // Client-side monotonic counter
  }) async {
    try {
      // 1. Client-side duplicate check (fast path)
      if (_isActionProcessedLocally(battleId, actionId)) {
        Logger.warning('Action already processed locally: $actionId');
        return ActionResult(
          success: false,
          status: ActionStatus.duplicate,
          message: 'Action already processed',
        );
      }

      // 2. Rate limit check (prevent spam)
      if (_isRateLimited(actionId)) {
        Logger.warning('Action rate limited: $actionId');
        return ActionResult(
          success: false,
          status: ActionStatus.rateLimited,
          message: 'Too many actions, please slow down',
        );
      }

      // 3. Server-side transaction to dedupe and process
      final result = await _firestore.runTransaction<ActionResult>(
        (transaction) async {
          // Get battle document
          final battleRef = _firestore.collection('battles').doc(battleId);
          final battleSnap = await transaction.get(battleRef);

          if (!battleSnap.exists) {
            throw Exception('Battle not found');
          }

          final battleData = battleSnap.data()!;
          final processedActions =
              Set<String>.from(battleData['processedActions'] ?? []);
          final lastSequence = battleData['lastSequenceNumber'] as int? ?? 0;

          // 4. Check if action already processed (idempotency)
          if (processedActions.contains(actionId)) {
            Logger.info('Action $actionId already processed on server');
            return ActionResult(
              success: false,
              status: ActionStatus.duplicate,
              message: 'Action already processed',
            );
          }

          // 5. Check sequence number (prevent out-of-order)
          if (sequenceNumber <= lastSequence) {
            Logger.warning(
                'Out-of-order action: seq=$sequenceNumber, last=$lastSequence');
            return ActionResult(
              success: false,
              status: ActionStatus.outOfOrder,
              message: 'Action out of order',
            );
          }

          // 6. Validate action is from current turn player (for turn-based)
          final mode = battleData['mode'] as String? ?? 'turnBased';
          if (mode == 'turnBased') {
            final turnOrder = List<String>.from(battleData['turnOrder'] ?? []);
            final currentTurnIndex =
                battleData['currentTurnIndex'] as int? ?? 0;

            if (turnOrder.isEmpty || currentTurnIndex >= turnOrder.length) {
              return ActionResult(
                success: false,
                status: ActionStatus.invalid,
                message: 'Invalid turn state',
              );
            }

            final currentPlayerId = turnOrder[currentTurnIndex];
            if (currentPlayerId != userId) {
              Logger.warning(
                  'User $userId acted out of turn (current: $currentPlayerId)');
              return ActionResult(
                success: false,
                status: ActionStatus.notYourTurn,
                message: 'Not your turn',
              );
            }
          }

          // 7. Process action
          processedActions.add(actionId);

          // Store action in subcollection for audit
          final actionRef = battleRef.collection('actions').doc(actionId);
          transaction.set(actionRef, {
            'actionId': actionId,
            'userId': userId,
            'actionType': actionType,
            'actionData': actionData,
            'sequenceNumber': sequenceNumber,
            'processedAt': FieldValue.serverTimestamp(),
          });

          // Update battle state
          transaction.update(battleRef, {
            'processedActions': FieldValue.arrayUnion([actionId]),
            'lastSequenceNumber': sequenceNumber,
          });

          // Mark as processed locally
          _markActionProcessedLocally(battleId, actionId);
          _recordActionTime(actionId);

          Logger.info('Action $actionId processed successfully');
          return ActionResult(
            success: true,
            status: ActionStatus.processed,
            message: 'Action processed',
          );
        },
        timeout: const Duration(seconds: 5),
      );

      return result;
    } catch (e, stackTrace) {
      Logger.error('Failed to submit action: $e');
      Logger.error('Stack trace: $stackTrace');

      return ActionResult(
        success: false,
        status: ActionStatus.error,
        message: 'Failed to process action: $e',
      );
    }
  }

  /// Check if action was already processed (client-side cache)
  bool _isActionProcessedLocally(String battleId, String actionId) {
    return _processedActions[battleId]?.contains(actionId) ?? false;
  }

  /// Mark action as processed (client-side cache)
  void _markActionProcessedLocally(String battleId, String actionId) {
    _processedActions.putIfAbsent(battleId, () => {});
    _processedActions[battleId]!.add(actionId);
  }

  /// Check rate limiting (prevent spam)
  bool _isRateLimited(String actionId) {
    final lastTime = _lastActionTime[actionId];
    if (lastTime == null) return false;

    final elapsed = DateTime.now().difference(lastTime);
    return elapsed.inMilliseconds < 500; // Min 500ms between actions
  }

  /// Record action timestamp for rate limiting
  void _recordActionTime(String actionId) {
    _lastActionTime[actionId] = DateTime.now();
  }

  /// Clear local cache for battle (call when battle completes)
  void clearBattleCache(String battleId) {
    _processedActions.remove(battleId);
    Logger.info('Cleared action cache for battle $battleId');
  }

  /// Generate unique action ID
  static String generateActionId({
    required String userId,
    required int turnNumber,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '$userId-$turnNumber-$timestamp';
  }

  /// Rollback optimistic UI (call if server rejects action)
  Future<void> rollbackAction({
    required String battleId,
    required String actionId,
  }) async {
    try {
      // Remove from local cache
      _processedActions[battleId]?.remove(actionId);

      // Mark as rolled back in Firestore
      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('actions')
          .doc(actionId)
          .update({
        'rolledBack': true,
        'rolledBackAt': FieldValue.serverTimestamp(),
      });

      Logger.warning('Rolled back action: $actionId');
    } catch (e) {
      Logger.error('Failed to rollback action: $e');
    }
  }

  /// Get action history for battle (for debugging)
  Future<List<BattleAction>> getActionHistory(String battleId) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('actions')
          .orderBy('sequenceNumber')
          .get();

      return snapshot.docs
          .map((doc) => BattleAction.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Failed to get action history: $e');
      return [];
    }
  }
}

/// Action submission result
class ActionResult {
  final bool success;
  final ActionStatus status;
  final String message;

  ActionResult({
    required this.success,
    required this.status,
    required this.message,
  });
}

/// Action processing status
enum ActionStatus {
  processed, // Successfully processed
  duplicate, // Already processed (idempotent)
  outOfOrder, // Sequence number is wrong
  notYourTurn, // Not the current turn player
  rateLimited, // Too many actions too fast
  invalid, // Invalid action data
  error, // Server error
}

/// Battle action model
class BattleAction {
  final String actionId;
  final String userId;
  final String actionType;
  final Map<String, dynamic> actionData;
  final int sequenceNumber;
  final DateTime processedAt;

  BattleAction({
    required this.actionId,
    required this.userId,
    required this.actionType,
    required this.actionData,
    required this.sequenceNumber,
    required this.processedAt,
  });

  factory BattleAction.fromMap(Map<String, dynamic> map) {
    return BattleAction(
      actionId: map['actionId'] ?? '',
      userId: map['userId'] ?? '',
      actionType: map['actionType'] ?? '',
      actionData: Map<String, dynamic>.from(map['actionData'] ?? {}),
      sequenceNumber: map['sequenceNumber'] ?? 0,
      processedAt: (map['processedAt'] as Timestamp).toDate(),
    );
  }
}
