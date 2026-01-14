import 'package:flutter/material.dart';
import 'dart:async';

/// Conflict resolution strategies
enum ConflictStrategy {
  /// Local changes overwrite server
  localWins,

  /// Server changes overwrite local
  serverWins,

  /// Merge changes based on timestamps
  timestampBased,

  /// Merge changes field by field
  fieldMerge,

  /// Ask user to resolve manually
  userPrompt,

  /// Keep both versions (create duplicate)
  keepBoth,
}

/// Represents a data conflict between local and server versions
class DataConflict {
  final String id;
  final String collection;
  final String documentId;
  final Map<String, dynamic> localData;
  final Map<String, dynamic> serverData;
  final DateTime localTimestamp;
  final DateTime serverTimestamp;
  final ConflictType type;

  DataConflict({
    required this.id,
    required this.collection,
    required this.documentId,
    required this.localData,
    required this.serverData,
    required this.localTimestamp,
    required this.serverTimestamp,
    required this.type,
  });

  /// Get conflicting fields between local and server
  List<String> get conflictingFields {
    final conflicts = <String>[];
    final allKeys = {...localData.keys, ...serverData.keys};

    for (final key in allKeys) {
      if (localData[key] != serverData[key]) {
        conflicts.add(key);
      }
    }
    return conflicts;
  }

  /// Check if local is newer
  bool get isLocalNewer => localTimestamp.isAfter(serverTimestamp);
}

/// Types of conflicts that can occur
enum ConflictType {
  /// Both modified the same document
  concurrentEdit,

  /// Local edit, server deleted
  editDelete,

  /// Local delete, server edited
  deleteEdit,

  /// Both created documents with same ID
  duplicateCreate,
}

/// Resolution result
class ConflictResolution {
  final String conflictId;
  final ConflictStrategy strategyUsed;
  final Map<String, dynamic> resolvedData;
  final bool success;
  final String? error;

  ConflictResolution({
    required this.conflictId,
    required this.strategyUsed,
    required this.resolvedData,
    required this.success,
    this.error,
  });
}

/// Service for detecting and resolving offline sync conflicts
class OfflineConflictResolver extends ChangeNotifier {
  static final OfflineConflictResolver _instance =
      OfflineConflictResolver._internal();
  factory OfflineConflictResolver() => _instance;
  OfflineConflictResolver._internal();

  /// Default conflict strategy
  ConflictStrategy _defaultStrategy = ConflictStrategy.timestampBased;

  /// Per-collection strategies
  final Map<String, ConflictStrategy> _collectionStrategies = {};

  /// Pending conflicts awaiting user resolution
  final List<DataConflict> _pendingConflicts = [];

  /// Resolution history for analytics
  final List<ConflictResolution> _resolutionHistory = [];

  /// Stream controller for conflict events
  final StreamController<ConflictEvent> _eventController =
      StreamController.broadcast();

  /// Get conflict event stream
  Stream<ConflictEvent> get conflictEvents => _eventController.stream;

  /// Get pending conflicts count
  int get pendingCount => _pendingConflicts.length;

  /// Get pending conflicts
  List<DataConflict> get pendingConflicts =>
      List.unmodifiable(_pendingConflicts);

  /// Set default conflict strategy
  void setDefaultStrategy(ConflictStrategy strategy) {
    _defaultStrategy = strategy;
    notifyListeners();
  }

  /// Set strategy for specific collection
  void setCollectionStrategy(String collection, ConflictStrategy strategy) {
    _collectionStrategies[collection] = strategy;
    notifyListeners();
  }

  /// Get strategy for collection
  ConflictStrategy getStrategyFor(String collection) {
    return _collectionStrategies[collection] ?? _defaultStrategy;
  }

  /// Detect conflict between local and server data
  DataConflict? detectConflict({
    required String collection,
    required String documentId,
    required Map<String, dynamic>? localData,
    required Map<String, dynamic>? serverData,
    required DateTime localTimestamp,
    required DateTime serverTimestamp,
  }) {
    // No local data - no conflict
    if (localData == null) return null;

    // Server deleted
    if (serverData == null) {
      return DataConflict(
        id: '${collection}_${documentId}_${DateTime.now().millisecondsSinceEpoch}',
        collection: collection,
        documentId: documentId,
        localData: localData,
        serverData: {},
        localTimestamp: localTimestamp,
        serverTimestamp: serverTimestamp,
        type: ConflictType.editDelete,
      );
    }

    // Check for actual data differences
    final hasConflict = _hasDataConflict(localData, serverData);

    if (!hasConflict) return null;

    return DataConflict(
      id: '${collection}_${documentId}_${DateTime.now().millisecondsSinceEpoch}',
      collection: collection,
      documentId: documentId,
      localData: localData,
      serverData: serverData,
      localTimestamp: localTimestamp,
      serverTimestamp: serverTimestamp,
      type: ConflictType.concurrentEdit,
    );
  }

  /// Check if two data maps have conflicting values
  bool _hasDataConflict(
      Map<String, dynamic> local, Map<String, dynamic> server) {
    // Ignore metadata fields when checking for conflicts
    const ignoreFields = ['updatedAt', 'syncedAt', 'lastModified', '_version'];

    for (final key in local.keys) {
      if (ignoreFields.contains(key)) continue;

      if (server.containsKey(key)) {
        if (!_valuesEqual(local[key], server[key])) {
          return true;
        }
      }
    }

    // Check for fields only in server
    for (final key in server.keys) {
      if (ignoreFields.contains(key)) continue;

      if (!local.containsKey(key)) {
        return true;
      }
    }

    return false;
  }

  /// Deep compare two values
  bool _valuesEqual(dynamic a, dynamic b) {
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final key in a.keys) {
        if (!b.containsKey(key) || !_valuesEqual(a[key], b[key])) {
          return false;
        }
      }
      return true;
    }

    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_valuesEqual(a[i], b[i])) return false;
      }
      return true;
    }

    return a == b;
  }

  /// Resolve a conflict using the configured strategy
  Future<ConflictResolution> resolveConflict(DataConflict conflict) async {
    final strategy = getStrategyFor(conflict.collection);

    // If user prompt needed, add to pending
    if (strategy == ConflictStrategy.userPrompt) {
      _pendingConflicts.add(conflict);
      notifyListeners();

      _eventController.add(ConflictEvent(
        type: ConflictEventType.conflictDetected,
        conflict: conflict,
        message: 'Conflict requires user resolution',
      ));

      return ConflictResolution(
        conflictId: conflict.id,
        strategyUsed: strategy,
        resolvedData: {},
        success: false,
        error: 'Awaiting user resolution',
      );
    }

    return _applyStrategy(conflict, strategy);
  }

  /// Apply a resolution strategy to a conflict
  Future<ConflictResolution> _applyStrategy(
    DataConflict conflict,
    ConflictStrategy strategy,
  ) async {
    Map<String, dynamic> resolvedData;

    switch (strategy) {
      case ConflictStrategy.localWins:
        resolvedData = Map.from(conflict.localData);
        break;

      case ConflictStrategy.serverWins:
        resolvedData = Map.from(conflict.serverData);
        break;

      case ConflictStrategy.timestampBased:
        resolvedData = conflict.isLocalNewer
            ? Map.from(conflict.localData)
            : Map.from(conflict.serverData);
        break;

      case ConflictStrategy.fieldMerge:
        resolvedData = _mergeFields(conflict);
        break;

      case ConflictStrategy.keepBoth:
        // Return local data, caller should create duplicate
        resolvedData = Map.from(conflict.localData);
        resolvedData['_isDuplicate'] = true;
        resolvedData['_originalId'] = conflict.documentId;
        break;

      case ConflictStrategy.userPrompt:
        // Already handled above
        return ConflictResolution(
          conflictId: conflict.id,
          strategyUsed: strategy,
          resolvedData: {},
          success: false,
          error: 'User resolution required',
        );
    }

    // Add resolution metadata
    resolvedData['_resolvedAt'] = DateTime.now().toIso8601String();
    resolvedData['_resolutionStrategy'] = strategy.name;

    final resolution = ConflictResolution(
      conflictId: conflict.id,
      strategyUsed: strategy,
      resolvedData: resolvedData,
      success: true,
    );

    _resolutionHistory.add(resolution);

    _eventController.add(ConflictEvent(
      type: ConflictEventType.conflictResolved,
      conflict: conflict,
      resolution: resolution,
      message: 'Conflict resolved using ${strategy.name}',
    ));

    debugPrint(
        'OfflineConflictResolver: Resolved conflict ${conflict.id} using ${strategy.name}');

    return resolution;
  }

  /// Merge fields from local and server based on timestamps
  Map<String, dynamic> _mergeFields(DataConflict conflict) {
    final merged = <String, dynamic>{};

    // Start with server data as base
    merged.addAll(conflict.serverData);

    // Overlay local changes if local is newer
    if (conflict.isLocalNewer) {
      // For each field that differs, use local value
      for (final key in conflict.conflictingFields) {
        if (conflict.localData.containsKey(key)) {
          merged[key] = conflict.localData[key];
        }
      }
    }

    return merged;
  }

  /// Manually resolve a pending conflict
  Future<ConflictResolution> resolveManually(
    String conflictId,
    Map<String, dynamic> resolvedData,
  ) async {
    final conflict = _pendingConflicts.firstWhere(
      (c) => c.id == conflictId,
      orElse: () => throw Exception('Conflict not found: $conflictId'),
    );

    _pendingConflicts.remove(conflict);
    notifyListeners();

    resolvedData['_resolvedAt'] = DateTime.now().toIso8601String();
    resolvedData['_resolutionStrategy'] = 'manual';

    final resolution = ConflictResolution(
      conflictId: conflictId,
      strategyUsed: ConflictStrategy.userPrompt,
      resolvedData: resolvedData,
      success: true,
    );

    _resolutionHistory.add(resolution);

    _eventController.add(ConflictEvent(
      type: ConflictEventType.conflictResolved,
      conflict: conflict,
      resolution: resolution,
      message: 'Conflict resolved manually',
    ));

    return resolution;
  }

  /// Accept local version for a pending conflict
  Future<ConflictResolution> acceptLocal(String conflictId) async {
    final conflict = _pendingConflicts.firstWhere(
      (c) => c.id == conflictId,
      orElse: () => throw Exception('Conflict not found: $conflictId'),
    );

    _pendingConflicts.remove(conflict);
    notifyListeners();

    return _applyStrategy(conflict, ConflictStrategy.localWins);
  }

  /// Accept server version for a pending conflict
  Future<ConflictResolution> acceptServer(String conflictId) async {
    final conflict = _pendingConflicts.firstWhere(
      (c) => c.id == conflictId,
      orElse: () => throw Exception('Conflict not found: $conflictId'),
    );

    _pendingConflicts.remove(conflict);
    notifyListeners();

    return _applyStrategy(conflict, ConflictStrategy.serverWins);
  }

  /// Dismiss a pending conflict without resolving
  void dismissConflict(String conflictId) {
    _pendingConflicts.removeWhere((c) => c.id == conflictId);
    notifyListeners();

    _eventController.add(ConflictEvent(
      type: ConflictEventType.conflictDismissed,
      message: 'Conflict dismissed: $conflictId',
    ));
  }

  /// Get resolution history
  List<ConflictResolution> get resolutionHistory =>
      List.unmodifiable(_resolutionHistory);

  /// Clear resolution history
  void clearHistory() {
    _resolutionHistory.clear();
    notifyListeners();
  }

  /// Dispose resources
  @override
  void dispose() {
    _eventController.close();
    super.dispose();
  }
}

/// Conflict event for UI notifications
class ConflictEvent {
  final ConflictEventType type;
  final DataConflict? conflict;
  final ConflictResolution? resolution;
  final String message;

  ConflictEvent({
    required this.type,
    this.conflict,
    this.resolution,
    required this.message,
  });
}

/// Types of conflict events
enum ConflictEventType {
  conflictDetected,
  conflictResolved,
  conflictDismissed,
}

/// UI Widget for displaying conflict resolution dialog
class ConflictResolutionDialog extends StatelessWidget {
  final DataConflict conflict;
  final Function(Map<String, dynamic>) onResolved;
  final VoidCallback onDismiss;

  const ConflictResolutionDialog({
    super.key,
    required this.conflict,
    required this.onResolved,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.orange),
          SizedBox(width: 8),
          Text('Sync Conflict'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A conflict was detected in ${conflict.collection}.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            _buildVersionCard(
              context,
              'Your Version',
              conflict.localData,
              conflict.localTimestamp,
              Icons.phone_android,
              Colors.blue,
            ),
            const SizedBox(height: 12),
            _buildVersionCard(
              context,
              'Server Version',
              conflict.serverData,
              conflict.serverTimestamp,
              Icons.cloud,
              Colors.green,
            ),
            const SizedBox(height: 16),
            Text(
              'Conflicting fields: ${conflict.conflictingFields.join(", ")}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: onDismiss,
          child: const Text('Dismiss'),
        ),
        OutlinedButton(
          onPressed: () => onResolved(conflict.serverData),
          child: const Text('Use Server'),
        ),
        FilledButton(
          onPressed: () => onResolved(conflict.localData),
          child: const Text('Use Local'),
        ),
      ],
    );
  }

  Widget _buildVersionCard(
    BuildContext context,
    String title,
    Map<String, dynamic> data,
    DateTime timestamp,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(8),
        color: color.withValues(alpha: 0.05),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const Spacer(),
              Text(
                _formatTimestamp(timestamp),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...data.entries.take(5).map(
                (e) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${e.key}: ${_formatValue(e.value)}',
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          if (data.length > 5)
            Text(
              '... and ${data.length - 5} more fields',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
            ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  String _formatValue(dynamic value) {
    if (value is Map) return '{...}';
    if (value is List) return '[${value.length} items]';
    return value.toString();
  }
}
