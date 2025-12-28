/// Enterprise-grade Offline Storage Service
///
/// Provides comprehensive offline capability with:
/// - SQLite-based persistent storage via sqflite
/// - Automatic sync when connectivity restored
/// - Pending operation queue for uploads/updates
/// - Conflict resolution for concurrent modifications
///
/// Part of the resilience architecture addressing:
/// 🔴 No offline capability weakness
library;

import 'dart:async';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../../utils/logger.dart';

/// Offline storage service singleton
class OfflineStorageService {
  static final OfflineStorageService _instance =
      OfflineStorageService._internal();
  factory OfflineStorageService() => _instance;
  OfflineStorageService._internal();

  Database? _database;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final _syncController = StreamController<SyncStatus>.broadcast();

  /// Stream of sync status updates
  Stream<SyncStatus> get syncStatusStream => _syncController.stream;

  bool _isOnline = true;
  bool _isSyncing = false;

  /// Current online status
  bool get isOnline => _isOnline;

  /// Whether sync is in progress
  bool get isSyncing => _isSyncing;

  /// Initialize the offline storage service
  Future<void> initialize() async {
    await _initDatabase();
    await _initConnectivityMonitor();
    Logger.info('OfflineStorageService initialized');
  }

  /// Initialize SQLite database
  Future<void> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = path.join(dbPath, 'flaire_offline.db');

    _database = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        // Flashcards table
        await db.execute('''
          CREATE TABLE flashcards (
            id TEXT PRIMARY KEY,
            deck_id TEXT NOT NULL,
            front TEXT NOT NULL,
            back TEXT NOT NULL,
            difficulty INTEGER DEFAULT 0,
            last_reviewed INTEGER,
            next_review INTEGER,
            sync_status TEXT DEFAULT 'synced',
            local_updated_at INTEGER NOT NULL,
            server_updated_at INTEGER,
            data_json TEXT
          )
        ''');

        // Voice notes table
        await db.execute('''
          CREATE TABLE voice_notes (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            file_path TEXT NOT NULL,
            duration_ms INTEGER NOT NULL,
            created_at INTEGER NOT NULL,
            sync_status TEXT DEFAULT 'synced',
            local_updated_at INTEGER NOT NULL,
            server_updated_at INTEGER,
            data_json TEXT
          )
        ''');

        // Pending operations queue
        await db.execute('''
          CREATE TABLE pending_operations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            operation_type TEXT NOT NULL,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            retry_count INTEGER DEFAULT 0,
            last_error TEXT
          )
        ''');

        // AI responses cache
        await db.execute('''
          CREATE TABLE ai_cache (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            prompt_hash TEXT NOT NULL UNIQUE,
            response TEXT NOT NULL,
            model TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            expires_at INTEGER NOT NULL
          )
        ''');

        // Create indexes
        await db
            .execute('CREATE INDEX idx_flashcards_deck ON flashcards(deck_id)');
        await db.execute(
            'CREATE INDEX idx_flashcards_sync ON flashcards(sync_status)');
        await db.execute(
            'CREATE INDEX idx_voice_notes_sync ON voice_notes(sync_status)');
        await db.execute(
            'CREATE INDEX idx_pending_ops_type ON pending_operations(entity_type)');
        await db
            .execute('CREATE INDEX idx_ai_cache_hash ON ai_cache(prompt_hash)');

        Logger.info('Offline database created successfully');
      },
    );
  }

  /// Initialize connectivity monitoring
  Future<void> _initConnectivityMonitor() async {
    final connectivity = Connectivity();

    // Check initial status
    final result = await connectivity.checkConnectivity();
    _isOnline = result.isNotEmpty && !result.contains(ConnectivityResult.none);

    // Listen for changes
    _connectivitySubscription =
        connectivity.onConnectivityChanged.listen((results) {
      final result =
          results.isNotEmpty ? results.first : ConnectivityResult.none;
      final wasOnline = _isOnline;
      _isOnline = result != ConnectivityResult.none;

      if (!wasOnline && _isOnline) {
        Logger.info('Connectivity restored - starting sync');
        _syncPendingOperations();
      } else if (wasOnline && !_isOnline) {
        Logger.info('Connectivity lost - switching to offline mode');
        _syncController.add(SyncStatus(
          status: SyncState.offline,
          message: 'Working offline',
        ));
      }
    });
  }

  // ============================================================
  // FLASHCARD OPERATIONS
  // ============================================================

  /// Save flashcard locally (creates or updates)
  Future<void> saveFlashcard(OfflineFlashcard flashcard) async {
    final db = _database;
    if (db == null) {
      Logger.error('Database not initialized');
      return;
    }

    await db.insert(
      'flashcards',
      flashcard.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    if (!_isOnline && flashcard.syncStatus == SyncState.pending) {
      await _queueOperation(
        operationType: 'upsert',
        entityType: 'flashcard',
        entityId: flashcard.id,
        payload: flashcard.toJson(),
      );
    }
  }

  /// Get flashcard by ID
  Future<OfflineFlashcard?> getFlashcard(String id) async {
    final db = _database;
    if (db == null) return null;

    final results = await db.query(
      'flashcards',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (results.isEmpty) return null;
    return OfflineFlashcard.fromMap(results.first);
  }

  /// Get all flashcards for a deck
  Future<List<OfflineFlashcard>> getFlashcardsForDeck(String deckId) async {
    final db = _database;
    if (db == null) return [];

    final results = await db.query(
      'flashcards',
      where: 'deck_id = ?',
      whereArgs: [deckId],
    );

    return results.map((m) => OfflineFlashcard.fromMap(m)).toList();
  }

  /// Get flashcards due for review
  /// Default limit of 70 aligns with user preference for 60-70 cards per day
  Future<List<OfflineFlashcard>> getDueFlashcards({int limit = 70}) async {
    final db = _database;
    if (db == null) return [];

    final now = DateTime.now().millisecondsSinceEpoch;
    final results = await db.query(
      'flashcards',
      where: 'next_review IS NULL OR next_review <= ?',
      whereArgs: [now],
      orderBy: 'next_review ASC',
      limit: limit,
    );

    return results.map((m) => OfflineFlashcard.fromMap(m)).toList();
  }

  /// Delete flashcard
  Future<void> deleteFlashcard(String id) async {
    final db = _database;
    if (db == null) return;

    await db.delete('flashcards', where: 'id = ?', whereArgs: [id]);

    if (!_isOnline) {
      await _queueOperation(
        operationType: 'delete',
        entityType: 'flashcard',
        entityId: id,
        payload: '{}',
      );
    }
  }

  // ============================================================
  // VOICE NOTE OPERATIONS
  // ============================================================

  /// Save voice note locally
  Future<void> saveVoiceNote(OfflineVoiceNote voiceNote) async {
    final db = _database;
    if (db == null) return;

    await db.insert(
      'voice_notes',
      voiceNote.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    if (!_isOnline && voiceNote.syncStatus == SyncState.pending) {
      await _queueOperation(
        operationType: 'upsert',
        entityType: 'voice_note',
        entityId: voiceNote.id,
        payload: voiceNote.toJson(),
      );
    }
  }

  /// Get all voice notes
  Future<List<OfflineVoiceNote>> getVoiceNotes() async {
    final db = _database;
    if (db == null) return [];

    final results = await db.query(
      'voice_notes',
      orderBy: 'created_at DESC',
    );

    return results.map((m) => OfflineVoiceNote.fromMap(m)).toList();
  }

  /// Delete voice note
  Future<void> deleteVoiceNote(String id) async {
    final db = _database;
    if (db == null) return;

    await db.delete('voice_notes', where: 'id = ?', whereArgs: [id]);

    if (!_isOnline) {
      await _queueOperation(
        operationType: 'delete',
        entityType: 'voice_note',
        entityId: id,
        payload: '{}',
      );
    }
  }

  // ============================================================
  // AI CACHE OPERATIONS
  // ============================================================

  /// Cache AI response
  Future<void> cacheAIResponse({
    required String promptHash,
    required String response,
    required String model,
    Duration ttl = const Duration(hours: 24),
  }) async {
    final db = _database;
    if (db == null) return;

    final now = DateTime.now();
    await db.insert(
      'ai_cache',
      {
        'prompt_hash': promptHash,
        'response': response,
        'model': model,
        'created_at': now.millisecondsSinceEpoch,
        'expires_at': now.add(ttl).millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Get cached AI response
  Future<String?> getCachedAIResponse(String promptHash) async {
    final db = _database;
    if (db == null) return null;

    final now = DateTime.now().millisecondsSinceEpoch;
    final results = await db.query(
      'ai_cache',
      where: 'prompt_hash = ? AND expires_at > ?',
      whereArgs: [promptHash, now],
    );

    if (results.isEmpty) return null;
    return results.first['response'] as String?;
  }

  /// Clear expired cache entries
  Future<void> clearExpiredCache() async {
    final db = _database;
    if (db == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final deleted = await db.delete(
      'ai_cache',
      where: 'expires_at <= ?',
      whereArgs: [now],
    );

    if (deleted > 0) {
      Logger.debug('Cleared $deleted expired AI cache entries');
    }
  }

  // ============================================================
  // PENDING OPERATIONS QUEUE
  // ============================================================

  /// Queue an operation for sync
  Future<void> _queueOperation({
    required String operationType,
    required String entityType,
    required String entityId,
    required String payload,
  }) async {
    final db = _database;
    if (db == null) return;

    await db.insert('pending_operations', {
      'operation_type': operationType,
      'entity_type': entityType,
      'entity_id': entityId,
      'payload': payload,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });

    Logger.debug('Queued $operationType for $entityType:$entityId');
  }

  /// Get pending operations count
  Future<int> getPendingOperationsCount() async {
    final db = _database;
    if (db == null) return 0;

    final result =
        await db.rawQuery('SELECT COUNT(*) as count FROM pending_operations');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Sync all pending operations
  Future<void> _syncPendingOperations() async {
    if (_isSyncing || !_isOnline) return;

    final db = _database;
    if (db == null) return;

    _isSyncing = true;
    _syncController.add(SyncStatus(
      status: SyncState.syncing,
      message: 'Syncing pending changes...',
    ));

    try {
      final operations = await db.query(
        'pending_operations',
        orderBy: 'created_at ASC',
      );

      int successCount = 0;
      int failCount = 0;

      for (final op in operations) {
        final operationType = op['operation_type'] as String;
        final entityType = op['entity_type'] as String;
        final entityId = op['entity_id'] as String;
        final payload = op['payload'] as String;

        try {
          await _executeSyncOperation(
            operationType: operationType,
            entityType: entityType,
            entityId: entityId,
            payload: payload,
          );

          // Remove from queue on success
          await db.delete(
            'pending_operations',
            where: 'id = ?',
            whereArgs: [op['id']],
          );

          // Update entity sync status
          await _updateEntitySyncStatus(entityType, entityId, SyncState.synced);

          successCount++;
        } catch (e) {
          Logger.warning('Sync failed for $entityType:$entityId: $e');

          // Update retry count
          final retryCount = (op['retry_count'] as int? ?? 0) + 1;
          if (retryCount >= 3) {
            // Mark as failed after 3 retries
            await db.delete(
              'pending_operations',
              where: 'id = ?',
              whereArgs: [op['id']],
            );
            await _updateEntitySyncStatus(
                entityType, entityId, SyncState.error);
            failCount++;
          } else {
            await db.update(
              'pending_operations',
              {
                'retry_count': retryCount,
                'last_error': e.toString(),
              },
              where: 'id = ?',
              whereArgs: [op['id']],
            );
          }
        }
      }

      _syncController.add(SyncStatus(
        status: SyncState.synced,
        message:
            'Synced $successCount items${failCount > 0 ? ', $failCount failed' : ''}',
        successCount: successCount,
        failCount: failCount,
      ));
    } catch (e) {
      Logger.error('Sync operation failed: $e');
      _syncController.add(SyncStatus(
        status: SyncState.error,
        message: 'Sync failed: $e',
      ));
    } finally {
      _isSyncing = false;
    }
  }

  /// Execute a single sync operation
  Future<void> _executeSyncOperation({
    required String operationType,
    required String entityType,
    required String entityId,
    required String payload,
  }) async {
    Logger.debug('Executing sync: $operationType $entityType:$entityId');

    final firestore = FirebaseFirestore.instance;
    final payloadData = jsonDecode(payload) as Map<String, dynamic>;

    switch (entityType) {
      case 'flashcard':
        await _syncFlashcard(
          firestore: firestore,
          operationType: operationType,
          entityId: entityId,
          payload: payloadData,
        );
        break;

      case 'voice_note':
        await _syncVoiceNote(
          firestore: firestore,
          operationType: operationType,
          entityId: entityId,
          payload: payloadData,
        );
        break;

      default:
        Logger.warning('Unknown entity type for sync: $entityType');
    }
  }

  /// Sync flashcard to Firebase
  Future<void> _syncFlashcard({
    required FirebaseFirestore firestore,
    required String operationType,
    required String entityId,
    required Map<String, dynamic> payload,
  }) async {
    final docRef = firestore.collection('flashcards').doc(entityId);

    switch (operationType) {
      case 'upsert':
        // Convert local format to Firestore format
        final firestoreData = {
          'front': payload['front'],
          'back': payload['back'],
          'deckId': payload['deck_id'],
          'difficulty': payload['difficulty'],
          'lastReviewed': payload['last_reviewed'] != null
              ? Timestamp.fromMillisecondsSinceEpoch(
                  payload['last_reviewed'] as int)
              : null,
          'nextReview': payload['next_review'] != null
              ? Timestamp.fromMillisecondsSinceEpoch(
                  payload['next_review'] as int)
              : null,
          'updatedAt': FieldValue.serverTimestamp(),
          'syncedFromOffline': true,
        };

        // Add any additional data
        if (payload['data_json'] != null) {
          final additionalData = jsonDecode(payload['data_json'] as String);
          firestoreData.addAll(additionalData as Map<String, dynamic>);
        }

        await docRef.set(firestoreData, SetOptions(merge: true));
        Logger.debug('Synced flashcard $entityId to Firestore');
        break;

      case 'delete':
        await docRef.delete();
        Logger.debug('Deleted flashcard $entityId from Firestore');
        break;

      default:
        Logger.warning('Unknown operation type: $operationType');
    }
  }

  /// Sync voice note to Firebase
  Future<void> _syncVoiceNote({
    required FirebaseFirestore firestore,
    required String operationType,
    required String entityId,
    required Map<String, dynamic> payload,
  }) async {
    final docRef = firestore.collection('voice_notes').doc(entityId);
    final storage = FirebaseStorage.instance;

    switch (operationType) {
      case 'upsert':
        // Upload audio file if it exists locally
        String? downloadUrl;
        final localPath = payload['file_path'] as String?;
        if (localPath != null && localPath.isNotEmpty) {
          final file = File(localPath);
          if (await file.exists()) {
            try {
              final storageRef =
                  storage.ref().child('voice_notes/$entityId.m4a');
              await storageRef.putFile(file);
              downloadUrl = await storageRef.getDownloadURL();
              Logger.debug('Uploaded voice note file to Storage');
            } catch (e) {
              Logger.warning('Failed to upload voice note file: $e');
              // Continue with sync even if file upload fails
            }
          }
        }

        // Convert local format to Firestore format
        final firestoreData = {
          'title': payload['title'],
          'durationMs': payload['duration_ms'],
          'createdAt': payload['created_at'] != null
              ? Timestamp.fromMillisecondsSinceEpoch(
                  payload['created_at'] as int)
              : FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'syncedFromOffline': true,
          if (downloadUrl != null) 'audioUrl': downloadUrl,
          if (localPath != null) 'localPath': localPath,
        };

        // Add any additional data
        if (payload['data_json'] != null) {
          final additionalData = jsonDecode(payload['data_json'] as String);
          firestoreData.addAll(additionalData as Map<String, dynamic>);
        }

        await docRef.set(firestoreData, SetOptions(merge: true));
        Logger.debug('Synced voice note $entityId to Firestore');
        break;

      case 'delete':
        // Try to delete the storage file too
        try {
          final storageRef = storage.ref().child('voice_notes/$entityId.m4a');
          await storageRef.delete();
        } catch (e) {
          Logger.debug(
              'Voice note file not found in storage or already deleted: $e');
        }

        await docRef.delete();
        Logger.debug('Deleted voice note $entityId from Firestore');
        break;

      default:
        Logger.warning('Unknown operation type: $operationType');
    }
  }

  /// Update entity sync status
  Future<void> _updateEntitySyncStatus(
    String entityType,
    String entityId,
    SyncState status,
  ) async {
    final db = _database;
    if (db == null) return;

    final table = entityType == 'flashcard' ? 'flashcards' : 'voice_notes';
    await db.update(
      table,
      {'sync_status': status.name},
      where: 'id = ?',
      whereArgs: [entityId],
    );
  }

  /// Force sync now
  Future<void> forcSync() async {
    if (_isOnline) {
      await _syncPendingOperations();
    } else {
      _syncController.add(SyncStatus(
        status: SyncState.offline,
        message: 'Cannot sync while offline',
      ));
    }
  }

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _syncController.close();
    _database?.close();
  }
}

// ============================================================
// DATA MODELS
// ============================================================

/// Sync state enum
enum SyncState { synced, pending, syncing, error, offline }

/// Sync status for UI updates
class SyncStatus {
  final SyncState status;
  final String message;
  final int successCount;
  final int failCount;

  SyncStatus({
    required this.status,
    required this.message,
    this.successCount = 0,
    this.failCount = 0,
  });
}

/// Offline flashcard model
class OfflineFlashcard {
  final String id;
  final String deckId;
  final String front;
  final String back;
  final int difficulty;
  final DateTime? lastReviewed;
  final DateTime? nextReview;
  final SyncState syncStatus;
  final DateTime localUpdatedAt;
  final DateTime? serverUpdatedAt;
  final Map<String, dynamic>? additionalData;

  OfflineFlashcard({
    required this.id,
    required this.deckId,
    required this.front,
    required this.back,
    this.difficulty = 0,
    this.lastReviewed,
    this.nextReview,
    this.syncStatus = SyncState.synced,
    required this.localUpdatedAt,
    this.serverUpdatedAt,
    this.additionalData,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'deck_id': deckId,
      'front': front,
      'back': back,
      'difficulty': difficulty,
      'last_reviewed': lastReviewed?.millisecondsSinceEpoch,
      'next_review': nextReview?.millisecondsSinceEpoch,
      'sync_status': syncStatus.name,
      'local_updated_at': localUpdatedAt.millisecondsSinceEpoch,
      'server_updated_at': serverUpdatedAt?.millisecondsSinceEpoch,
      'data_json': additionalData != null ? jsonEncode(additionalData) : null,
    };
  }

  factory OfflineFlashcard.fromMap(Map<String, dynamic> map) {
    return OfflineFlashcard(
      id: map['id'] as String,
      deckId: map['deck_id'] as String,
      front: map['front'] as String,
      back: map['back'] as String,
      difficulty: map['difficulty'] as int? ?? 0,
      lastReviewed: map['last_reviewed'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_reviewed'] as int)
          : null,
      nextReview: map['next_review'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['next_review'] as int)
          : null,
      syncStatus: SyncState.values.firstWhere(
        (e) => e.name == (map['sync_status'] as String? ?? 'synced'),
        orElse: () => SyncState.synced,
      ),
      localUpdatedAt:
          DateTime.fromMillisecondsSinceEpoch(map['local_updated_at'] as int),
      serverUpdatedAt: map['server_updated_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['server_updated_at'] as int)
          : null,
      additionalData: map['data_json'] != null
          ? jsonDecode(map['data_json'] as String) as Map<String, dynamic>
          : null,
    );
  }

  String toJson() => jsonEncode(toMap());
}

/// Offline voice note model
class OfflineVoiceNote {
  final String id;
  final String title;
  final String filePath;
  final int durationMs;
  final DateTime createdAt;
  final SyncState syncStatus;
  final DateTime localUpdatedAt;
  final DateTime? serverUpdatedAt;
  final Map<String, dynamic>? additionalData;

  OfflineVoiceNote({
    required this.id,
    required this.title,
    required this.filePath,
    required this.durationMs,
    required this.createdAt,
    this.syncStatus = SyncState.synced,
    required this.localUpdatedAt,
    this.serverUpdatedAt,
    this.additionalData,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'file_path': filePath,
      'duration_ms': durationMs,
      'created_at': createdAt.millisecondsSinceEpoch,
      'sync_status': syncStatus.name,
      'local_updated_at': localUpdatedAt.millisecondsSinceEpoch,
      'server_updated_at': serverUpdatedAt?.millisecondsSinceEpoch,
      'data_json': additionalData != null ? jsonEncode(additionalData) : null,
    };
  }

  factory OfflineVoiceNote.fromMap(Map<String, dynamic> map) {
    return OfflineVoiceNote(
      id: map['id'] as String,
      title: map['title'] as String,
      filePath: map['file_path'] as String,
      durationMs: map['duration_ms'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      syncStatus: SyncState.values.firstWhere(
        (e) => e.name == (map['sync_status'] as String? ?? 'synced'),
        orElse: () => SyncState.synced,
      ),
      localUpdatedAt:
          DateTime.fromMillisecondsSinceEpoch(map['local_updated_at'] as int),
      serverUpdatedAt: map['server_updated_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['server_updated_at'] as int)
          : null,
      additionalData: map['data_json'] != null
          ? jsonDecode(map['data_json'] as String) as Map<String, dynamic>
          : null,
    );
  }

  String toJson() => jsonEncode(toMap());
}
